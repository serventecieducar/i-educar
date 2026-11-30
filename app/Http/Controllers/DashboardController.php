<?php

namespace App\Http\Controllers;

use App\Services\UserDashboardService;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController extends Controller
{
    public function __invoke(Request $request, UserDashboardService $dashboard): View
    {
        $user = $request->user();
        $dados = $dashboard->montar($user);

        return view('dashboard.index', [
            'title' => 'Meu painel',
            'dados' => $dados,
            'municipio' => $this->municipio(),
            'ieducarUrl' => url('/intranet/educar_index.php'),
            'logoIeducar' => '/svg/i-educar-fav.svg',
        ]);
    }

    public function perfil(Request $request, UserDashboardService $dashboard): View
    {
        $user = $request->user();

        return view('dashboard.perfil', [
            'title' => 'Meu perfil',
            'dados' => $dashboard->montar($user),
            'perfil' => $dashboard->perfil($user),
            'municipio' => $this->municipio(),
            'ieducarUrl' => url('/intranet/educar_index.php'),
            'logoIeducar' => '/svg/i-educar-fav.svg',
        ]);
    }

    private function municipio(): string
    {
        return (string) (
            config('legacy.config.ieducar_entity_name')
            ?? config('legacy.app.entity.name')
            ?? 'i-Educar'
        );
    }
}
