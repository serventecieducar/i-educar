<?php

namespace App\Support;

/**
 * Catálogo de módulos com entrada para público externo (login / home guest).
 *
 * Pacotes registram em boot() via PublicModuleRegistry::register().
 * A flag aparecer_na_home controla se o botão sai na tela de login.
 */
final class PublicModuleRegistry
{
    /** @var array<string, array<string, mixed>> */
    private static array $modules = [];

    /**
     * @param  array{
     *   titulo:string,
     *   descricao?:?string,
     *   url:string|callable|null,
     *   icone?:string,
     *   css_class?:string,
     *   aparecer_na_home?:bool|callable,
     *   ordem?:int,
     *   ativo?:bool,
     *   package?:?string,
     *   cor?:?string,
     *   periodo?:?string,
     *   regra?:?string,
     *   destaque_home?:bool,
     *   contador?:null|callable|array{valor:int, rotulo?:string}
     * }  $module
     */
    public static function register(string $key, array $module): void
    {
        self::$modules[$key] = array_merge([
            'titulo' => $key,
            'descricao' => null,
            'url' => null,
            'icone' => 'fa-external-link',
            'css_class' => 'public-module',
            'aparecer_na_home' => false,
            'ordem' => 100,
            'ativo' => true,
            'package' => null,
            'cor' => null,
            'periodo' => null,
            'regra' => null,
            'destaque_home' => false,
            'contador' => null,
        ], $module);
    }

    /**
     * Entradas prontas para a home/login de usuários externos.
     *
     * @return list<array<string, mixed>>
     */
    public static function forExternalHome(): array
    {
        $items = [];

        foreach (self::$modules as $key => $module) {
            if (! ($module['ativo'] ?? true)) {
                continue;
            }

            $aparecer = $module['aparecer_na_home'] ?? false;
            if (is_callable($aparecer)) {
                $aparecer = (bool) $aparecer();
            }
            if (! $aparecer) {
                continue;
            }

            $package = $module['package'] ?? null;
            if (is_string($package) && $package !== '' && class_exists(\App\Support\Tenancy\PackageTenant::class)) {
                if (! \App\Support\Tenancy\PackageTenant::allows($package)) {
                    continue;
                }
            }

            $url = $module['url'] ?? null;
            if (is_callable($url)) {
                $url = $url();
            }

            if (! is_string($url) || $url === '') {
                continue;
            }

            $contador = self::resolverContador($module['contador'] ?? null);

            $items[] = array_merge($module, [
                'key' => $key,
                'url' => $url,
                'contador' => $contador,
            ]);
        }

        usort($items, static fn (array $a, array $b): int => ((int) $a['ordem']) <=> ((int) $b['ordem']));

        return $items;
    }

    /**
     * @return array<string, array<string, mixed>>
     */
    public static function all(): array
    {
        return self::$modules;
    }

    public static function flush(): void
    {
        self::$modules = [];
    }

    /**
     * @param  null|callable|array{valor?:mixed, rotulo?:string}  $contador
     * @return array{valor:int, rotulo:string}|null
     */
    private static function resolverContador(mixed $contador): ?array
    {
        try {
            if (is_callable($contador)) {
                $contador = $contador();
            }
        } catch (\Throwable) {
            return null;
        }

        if (! is_array($contador) || ! array_key_exists('valor', $contador)) {
            return null;
        }

        $valor = (int) $contador['valor'];
        if ($valor < 0) {
            return null;
        }

        $rotulo = trim((string) ($contador['rotulo'] ?? ''));
        if ($rotulo === '') {
            $rotulo = $valor === 1 ? 'em aberto' : 'em aberto';
        }

        return [
            'valor' => $valor,
            'rotulo' => $rotulo,
        ];
    }
}
