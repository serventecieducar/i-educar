@extends('layout.public')

@section('content')
    <header class="login-form-head">
        <span class="login-form-kicker">{{ session('login.destino') === 'idiario' ? 'i-Diário' : 'Credenciais' }}</span>
        <h2>{{ session('login.destino') === 'idiario' ? 'Entre para abrir o diário' : 'Acesse sua conta' }}</h2>
        <p class="login-form-lead">
            @if(session('login.destino') === 'idiario')
                Depois da matrícula e da senha, o acesso segue direto para o i-Diário, sem passar pelo painel.
                <a href="{{ route('idiario.pretender', ['cancelar' => 1]) }}">Entrar no painel</a>
            @else
                Matrícula e senha dos servidores da rede municipal.
            @endif
        </p>
    </header>

    @if(config('legacy.config.url_cadastro_usuario'))
        <div class="login-cadastro">Não possui uma conta? <a target="_blank" href="{{ config('legacy.config.url_cadastro_usuario') }}" rel="noopener">Crie sua conta agora</a>.</div>
    @endif

    <form action="{{ Asset::get('login') }}" method="post" id="form-login">

        <label for="login">Matrícula</label>
        <input type="text" name="login" id="login" value="{{ old('login') }}" autocomplete="username" autofocus>

        <label for="password">Senha</label>
        <div class="password-field">
            <input type="password" name="password" id="password" autocomplete="current-password">
            <i class="fa fa-eye-slash" id="eye" onclick="showPassword()" onkeyup="showPassword()" role="button" tabindex="0" aria-label="Mostrar ou ocultar senha"></i>
        </div>

        <div class="login-form-foot">
            <p class="login-form-hint"><i class="fa fa-lock" aria-hidden="true"></i> Acesso interno da SME — use a matrícula institucional.</p>

            <div class="login-actions">
                <button id="form-login-submit" type="submit" class="submit">{{ session('login.destino') === 'idiario' ? 'Entrar no diário' : 'Entrar' }}</button>
                @if(View::exists('seguranca::partials.login-passkey'))
                    @include('seguranca::partials.login-passkey')
                @endif
            </div>

            <div class="remember">
                <a href="{{ route('password.request') }}">Esqueceu sua senha?</a>
            </div>
        </div>

        @if(config('services.passport.enabled'))
        <div id="sso" style="display: block;">
            <div style="border-top: 1px solid #e2e8f0; margin-top: 1.25rem; padding: 1.25rem 0 0; position: relative">
                <span style="position: absolute; top: -.7rem; width: 50px; background: white; left: calc(50% - 25px); text-align: center; color: #94a3b8; font-size: 12px; font-weight: 700">OU</span>
                <a href="{{ route('socialite.redirect') }}?intended={{ session()->get('url.intended') }}" style="padding: .8rem 1.25rem; background: #0052f5; text-align: center; color: white; display: block; border-radius: 10px; font-weight: 700">
                    {{ config('services.passport.label') }}
                </a>
            </div>
        </div>
        @endif

    </form>

    <script>
        function showPassword() {
            var input = document.getElementById("password");
            var eye = document.getElementById("eye");

            if (input.type === "password") {
                input.type = "text";
                eye.classList.remove("fa-eye-slash");
                eye.classList.add("fa-eye");
            } else {
                input.type = "password";
                eye.classList.remove("fa-eye");
                eye.classList.add("fa-eye-slash");
            }
        }
    </script>

    @if (config('legacy.app.recaptcha_v3.public_key') && config('legacy.app.recaptcha_v3.private_key'))
        <script src="https://www.google.com/recaptcha/api.js?render={{config('legacy.app.recaptcha_v3.public_key')}}"></script>
        <script src="{{ Asset::get("/intranet/scripts/jquery/jquery-1.8.3.min.js") }} "></script>

        <script>
            let grecaptchaKey = "{{config('legacy.app.recaptcha_v3.public_key')}}";
            let form = $('#form-login');

            grecaptcha.ready(function() {
                form.submit(function(e) {
                    e.preventDefault();
                    grecaptcha.execute(grecaptchaKey, {action: 'submit'})
                        .then((token) => {
                            input = document.createElement('input');
                            input.type = 'hidden';
                            input.name = 'grecaptcha';
                            input.value = token;

                            form.append(input);

                            $(this).unbind('submit').submit();
                        });
                });
            });
        </script>
    @endif
@endsection

@section('aside')
    @include('auth.partials.public-modules')
@endsection
