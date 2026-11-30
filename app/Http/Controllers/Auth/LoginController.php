<?php

namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use App\Models\Announcement;
use App\Rules\ReCaptchaV3;
use Illuminate\Foundation\Auth\AuthenticatesUsers;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class LoginController extends Controller
{
    /*
    |--------------------------------------------------------------------------
    | Login Controller
    |--------------------------------------------------------------------------
    |
    | This controller handles authenticating users for the application and
    | redirecting them to your home screen. The controller uses a trait
    | to conveniently provide its functionality to your applications.
    |
    */

    use AuthenticatesUsers;

    protected int $maxAttempts = 2;

    protected int $decayMinutes = 1;

    /**
     * Where to redirect users after login.
     *
     * @var string
     */
    protected $redirectTo = '/painel';

    /**
     * Sempre a nova home pós-login (ignora URL "intended" da intranet legada).
     */
    protected function redirectTo()
    {
        return '/painel';
    }

    /**
     * Create a new controller instance.
     *
     *
     * @return void
     */
    public function __construct(Request $request)
    {
        $this->middleware('guest')->except('logout', 'sair');

        if (empty($request->query('force'))) {
            $this->middleware('ieducar.suspended')->except('login', 'sair');
        }
    }

    /**
     * {@inheritdoc}
     */
    public function username()
    {
        return 'login';
    }

    /**
     * Validate the user login request.
     *
     *
     * @return void
     *
     * @throws ValidationException
     */
    public function validateLogin(Request $request)
    {
        $request->validate([
            $this->username() => 'required|string',
            'password' => 'required|string',
            'grecaptcha' => [new ReCaptchaV3],
        ], [
            $this->username() . '.required' => 'O campo matrícula é obrigatório.',
            $this->username() . '.string' => 'O campo matrícula é obrigatório.',
            'password.required' => 'O campo senha é obrigatório.',
            'password.string' => 'O campo senha é obrigatório.',
        ]);
    }

    /**
     * Encerra a sessão do i-Educar por completo (cookie Laravel e chaves legadas).
     * O i-Diário redireciona para cá ao sair de um acesso feito por SSO.
     */
    public function sair(Request $request)
    {
        $this->guard()->logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect('/login');
    }

    protected function authenticated(Request $request, $user)
    {
        $destinoIdiario = $request->session()->get('login.destino') === 'idiario';

        // Descarta destino legado (ex.: /intranet/educar_index.php) salvo na sessão.
        $request->session()->forget('url.intended');
        if ($destinoIdiario) {
            $request->session()->put('url.intended', url('/idiario/entrar'));
        }

        // Avalia senha × política (com plaintext) e MFA ausente — notifica antes do eventual challenge MFA.
        $this->emitirAvisosSegurancaPosLogin($request, $user);

        // Módulo Segurança: challenge MFA após senha válida.
        if ($this->deveExigirMfa($user)) {
            \Illuminate\Support\Facades\Auth::logout();
            $request->session()->put('mfa.pending_user_id', $user->getKey());
            $request->session()->save();

            return redirect()->route('seguranca.mfa.challenge');
        }

        if ($destinoIdiario) {
            $request->session()->forget('login.destino');
            $request->session()->forget('url.intended');

            return redirect()->route('idiario.entrar');
        }

        $announcement = Announcement::query()
            ->whereHas('userTypes', fn ($q) => $q->whereKey($user->ref_cod_tipo_usuario))
            ->latest()->first();

        if ($announcement) {
            if ($announcement->repeat_on_login) {
                $this->resetAnnouncementConfirmation($announcement, $user);

                return redirect()->route('announcement.user.show');
            }

            if (!$this->userReadAnnouncement($announcement, $user)) {
                return redirect()->route('announcement.user.show');
            }
        }

        return redirect('/painel');
    }

    /**
     * Aviso + notificação quando a senha foge da política ou o MFA está ausente.
     */
    private function emitirAvisosSegurancaPosLogin(Request $request, $user): void
    {
        if (! class_exists(\iEducar\Packages\BuritiSeguranca\Services\AvisoSegurancaContaService::class)) {
            return;
        }

        try {
            $svc = app(\iEducar\Packages\BuritiSeguranca\Services\AvisoSegurancaContaService::class);
            $senha = (string) $request->input($this->username() === 'password' ? 'password' : 'password', '');
            if ($senha === '') {
                $senha = (string) $request->input('password', '');
            }
            $avaliacao = $svc->avaliar($user, $senha !== '' ? $senha : null);
            $svc->notificarSeNecessario($user, $avaliacao);
            if (($avaliacao['avisos'] ?? []) !== []) {
                $request->session()->flash('seguranca.aviso_login', true);
            }
        } catch (\Throwable) {
            //
        }
    }

    private function deveExigirMfa($user): bool
    {
        if (! class_exists(\iEducar\Packages\BuritiSeguranca\Services\TotpService::class)) {
            return false;
        }
        if (class_exists(\iEducar\Packages\BuritiSeguranca\Support\MfaAmbiente::class)
            && \iEducar\Packages\BuritiSeguranca\Support\MfaAmbiente::desativadoAqui(request())) {
            return false;
        }
        if (class_exists(\iEducar\Packages\BuritiLagunaAmbiente\Support\ModuloConfiguracao::class)
            && ! \iEducar\Packages\BuritiLagunaAmbiente\Support\ModuloConfiguracao::ativo('seguranca')) {
            return false;
        }

        try {
            return app(\iEducar\Packages\BuritiSeguranca\Services\TotpService::class)
                ->mfaAtivo((int) $user->getKey());
        } catch (\Throwable) {
            return false;
        }
    }

    private function resetAnnouncementConfirmation(Announcement $announcement, $user): void
    {
        if ($announcement->show_confirmation) {
            $announcement->users()->updateExistingPivot($user->getKey(), ['confirmed_at' => null]);
        }
    }

    private function userReadAnnouncement(Announcement $announcement, $user): bool
    {
        return $announcement->users()
            ->whereKey($user->getKey())
            ->wherePivotNotNull('read_at')
            ->exists();
    }
}
