<?php

namespace App\Console\Commands;

use App\Menu;
use App\Services\MenuCacheService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Throwable;

class PreMatriculaMenuCommand extends Command
{
    protected $signature = 'pmd:menu';

    protected $description = 'Mostra Vagas (pré-matrícula) no menu lateral e libera para os tipos de usuário ativos';

    public function handle(): int
    {
        $raiz = Menu::query()->updateOrCreate(
            ['process' => 56],
            [
                'parent_id' => null,
                'title' => 'Vagas',
                'description' => 'Pré-matrícula digital e oferta de vagas',
                'link' => '/pre-matricula',
                'icon' => 'fa-share-square-o',
                'order' => 5,
                'type' => 1,
                'active' => true,
            ]
        );

        Menu::query()->updateOrCreate(
            ['process' => 5655],
            [
                'parent_id' => $raiz->getKey(),
                'title' => 'Hub pré-matrícula',
                'description' => 'Vagas > Hub Laguna (fila, SPA e portal)',
                'link' => '/pre-matricula',
                'type' => 2,
                'active' => true,
            ]
        );

        Menu::query()->updateOrCreate(
            ['process' => 5656],
            [
                'parent_id' => $raiz->getKey(),
                'title' => 'Inscrições',
                'description' => 'Vagas > Inscrições',
                'link' => '/pre-matricula-digital/inscricoes',
                'type' => 2,
                'active' => true,
            ]
        );

        $ids = Menu::query()->whereIn('process', [56, 5655, 5656])->pluck('id');
        $tipos = DB::table('pmieducar.tipo_usuario')->where('ativo', 1)->pluck('cod_tipo_usuario');

        foreach ($ids as $menuId) {
            foreach ($tipos as $tipo) {
                DB::table('pmieducar.menu_tipo_usuario')->updateOrInsert(
                    [
                        'ref_cod_tipo_usuario' => $tipo,
                        'menu_id' => $menuId,
                    ],
                    [
                        'visualiza' => 1,
                        'cadastra' => 1,
                        'exclui' => 0,
                    ]
                );
            }
        }

        try {
            app(MenuCacheService::class)->flushAll();
        } catch (Throwable $e) {
            report($e);
        }

        $this->callSilent('cache:clear');
        $this->info('Menu Vagas liberado para ' . $tipos->count() . ' tipo(s) de usuário.');

        return self::SUCCESS;
    }
}
