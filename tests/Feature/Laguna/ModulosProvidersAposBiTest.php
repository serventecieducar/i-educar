<?php

namespace Tests\Feature\Laguna;

use iEducar\Packages\BuritiLagunaAmbiente\Support\CatalogoModulos;
use Illuminate\Support\Facades\Route;
use Tests\TestCase;

/**
 * Cenário: após reinstalação do BI (ou package:discover), providers Buriti
 * sumiram de config/app.php → módulos com menu ativo respondiam 404.
 *
 * Garante que o catálogo Laguna continua com provider carregado e rota raiz.
 */
class ModulosProvidersAposBiTest extends TestCase
{
    public function test_config_app_lista_todos_providers_do_catalogo_com_rota(): void
    {
        $providers = config('app.providers', []);
        $this->assertIsArray($providers);
        $this->assertNotEmpty($providers);

        foreach (CatalogoModulos::todos() as $mod) {
            $admin = trim((string) ($mod['admin_url'] ?? ''), '/');
            $provider = $mod['provider'] ?? null;
            if ($admin === '' || ! is_string($provider) || $provider === '') {
                continue;
            }

            $this->assertContains(
                $provider,
                $providers,
                "Provider «{$mod['id']}» ({$provider}) ausente em config/app.php — típico após reinstalação do BI."
            );
        }
    }

    public function test_providers_do_catalogo_estao_carregados_e_rotas_existem(): void
    {
        $loaded = app()->getLoadedProviders();
        $faltandoProvider = [];
        $faltandoRota = [];

        foreach (CatalogoModulos::todos() as $mod) {
            $id = (string) ($mod['id'] ?? '');
            $provider = $mod['provider'] ?? null;
            $admin = trim((string) ($mod['admin_url'] ?? ''), '/');
            if ($admin === '' || ! is_string($provider) || $provider === '') {
                continue;
            }

            if (! class_exists($provider)) {
                // Pacote não instalado neste ambiente — não falha o cenário BI.
                continue;
            }

            if (! isset($loaded[$provider])) {
                $faltandoProvider[] = "{$id} → {$provider}";
            }

            $temRota = Route::has($admin) || $this->rotaExistePorUri('/'.$admin);
            if (! $temRota) {
                // Algumas UIs usam querystring (ex.: apps-api admin_url).
                $path = parse_url('/'.$admin, PHP_URL_PATH) ?: '/'.$admin;
                $path = trim((string) $path, '/');
                $temRota = $path !== '' && $this->rotaExistePorUri('/'.$path);
            }

            if (! $temRota) {
                $faltandoRota[] = "{$id} → /{$admin}";
            }
        }

        $this->assertSame(
            [],
            $faltandoProvider,
            "Providers não carregados após boot (reinstale/registre no app.php):\n- ".implode("\n- ", $faltandoProvider)
        );
        $this->assertSame(
            [],
            $faltandoRota,
            "Rotas ausentes (404) para módulos do catálogo:\n- ".implode("\n- ", $faltandoRota)
        );
    }

    public function test_bis_continua_registrado_apos_cenario(): void
    {
        $provider = \iEducar\Packages\Bis\Providers\BisProvider::class;
        if (! class_exists($provider)) {
            $this->markTestSkipped('Pacote BI ausente neste ambiente.');
        }

        $this->assertArrayHasKey($provider, app()->getLoadedProviders(), 'BisProvider precisa permanecer carregado');
        $this->assertTrue(
            $this->rotaExistePorUri('/bis'),
            'Rota /bis deve existir após reinstalação do BI'
        );
    }

    private function rotaExistePorUri(string $uri): bool
    {
        $uri = '/'.trim($uri, '/');
        foreach (Route::getRoutes() as $route) {
            $path = '/'.trim($route->uri(), '/');
            if ($path === $uri || $path === $uri.'/' || str_starts_with($path, $uri.'/')) {
                return true;
            }
            // rota exata sem wildcard
            if ($route->uri() === trim($uri, '/')) {
                return true;
            }
        }

        return false;
    }
}
