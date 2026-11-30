<?php

namespace App\Services;

use App\Support\IdiarioPortal;
use App\User;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Str;

/**
 * SSO leve Laguna: token HMAC compartilhado entre i-Educar e i-Diário.
 * Evita redigitar login quando o usuário já está autenticado no i-Educar.
 */
final class IdiarioSsoService
{
    public static function sharedSecret(): string
    {
        $fromEnv = trim((string) config('services.idiario.sso_secret', ''));
        if ($fromEnv !== '') {
            return $fromEnv;
        }

        $tokenFile = base_path('packages/portabilis/i-diario/.laguna-shared-token');
        if (is_readable($tokenFile)) {
            return trim((string) file_get_contents($tokenFile));
        }

        return trim((string) (config('legacy.config.token_novo_educacao') ?? ''));
    }

    public static function ssoHabilitado(): bool
    {
        return IdiarioPortal::url() !== null && self::sharedSecret() !== '';
    }

    /**
     * URL do i-Diário com token SSO (ou URL crua se não houver sessão/secret).
     */
    public static function urlEntrada(?User $user = null): ?string
    {
        $base = IdiarioPortal::url();
        if ($base === null) {
            return null;
        }

        $user ??= Auth::user();
        if ($user === null || ! self::ssoHabilitado()) {
            return $base;
        }

        $token = self::emitirToken($user);

        return rtrim($base, '/').'/laguna/sso?token='.urlencode($token);
    }

    public static function emitirToken(User $user): string
    {
        $login = (string) ($user->login ?? '');
        $email = (string) ($user->email ?? '');
        if ($email === '' && $login !== '') {
            $email = $login.'@sme.laguna.local';
        }

        $payload = [
            'v' => 1,
            'login' => $login !== '' ? $login : 'admin',
            'email' => $email,
            'name' => (string) ($user->name ?? $login),
            'admin' => (int) ($user->type?->level ?? 9) <= 1,
            'exp' => time() + 120,
            'nonce' => Str::random(12),
            'origin' => rtrim((string) url('/'), '/'),
        ];

        $body = rtrim(strtr(base64_encode(json_encode($payload, JSON_UNESCAPED_UNICODE)), '+/', '-_'), '=');
        $sig = hash_hmac('sha256', $body, self::sharedSecret());

        return $body.'.'.$sig;
    }
}
