<?php

namespace App\Support;

use App\Services\IdiarioSsoService;
use App\Services\iDiarioService;
use Illuminate\Support\Facades\Auth;

/**
 * URL pública do i-Diário (botão na home/login e atalho no painel).
 */
final class IdiarioPortal
{
    public static function url(): ?string
    {
        $configured = trim((string) (
            config('services.idiario.url')
            ?: config('legacy.config.url_novo_educacao')
            ?: ''
        ));

        if ($configured === '') {
            return null;
        }

        $configured = rtrim($configured, '/');

        // Alinha localhost ↔ 127.0.0.1 com o host da requisição atual.
        // Cookie de sessão do i-Diário não cruza esses hosts — SSO “só na 2ª vez”.
        try {
            if (! app()->runningInConsole() && request()) {
                $reqHost = (string) request()->getHost();
                $parts = parse_url($configured);
                $confHost = (string) ($parts['host'] ?? '');
                $locais = ['localhost', '127.0.0.1'];
                if (in_array($reqHost, $locais, true) && in_array($confHost, $locais, true) && $reqHost !== $confHost) {
                    $scheme = $parts['scheme'] ?? 'http';
                    $port = isset($parts['port']) ? ':'.$parts['port'] : '';
                    $path = $parts['path'] ?? '';
                    $configured = rtrim("{$scheme}://{$reqHost}{$port}{$path}", '/');
                }
            }
        } catch (\Throwable) {
            //
        }

        return $configured;
    }

    /**
     * Preferencialmente entra via SSO se o usuário já está logado no i-Educar.
     */
    public static function urlEntrada(): ?string
    {
        if (Auth::check() && IdiarioSsoService::ssoHabilitado()) {
            return url('/idiario/entrar');
        }

        // Visitante: volta ao login do i-Educar. Depois da senha, o SSO abre o diário.
        if (! Auth::check() && self::url() !== null) {
            return url('/idiario/pretender');
        }

        return self::url();
    }

    public static function disponivel(): bool
    {
        return self::url() !== null;
    }

    public static function integrado(): bool
    {
        return iDiarioService::hasIdiarioConfigurations();
    }
}
