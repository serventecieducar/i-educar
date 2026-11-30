<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link rel="shortcut icon" href="{{ url('favicon.ico') }}" />
    <title>@if(isset($title)) {!! html_entity_decode($title) !!} - @endif {{ html_entity_decode(config('legacy.app.entity.name')) }} - i-Educar</title>

    <link rel="stylesheet" href="https://fonts.googleapis.com/css?family=Open+Sans">
    <link rel="stylesheet" href="{{ Asset::get('css/vue-multiselect.min.css') }}">
    <link rel="stylesheet" href="{{ Asset::get('intranet/styles/font-awesome.css') }}">
    <link rel="stylesheet" href="{{ Asset::get('css/base.css') }}">
    @if(View::exists('laguna-ambiente::ui.tema-assets'))
        @include('laguna-ambiente::ui.tema-assets')
    @endif
    @stack('styles')
    @stack('scripts')
    @stack('head')
</head>
<body class="{{ $temaBuritiBodyClass ?? '' }}">
<div class="ieducar-container">
    <header class="ieducar-header">
        <div class="ieducar-header-logo">
            <a href="{{ Asset::get('/') }}" class="ieducar-sistema-icone" title="i-Educar" aria-label="Abrir i-Educar">
                <img src="/svg/i-educar-fav.svg" width="36" height="36" alt="i-Educar">
            </a>
        </div>
        <div class="ieducar-header-links">
            <button type="button" class="buriti-modo-toggle-core" data-buriti-modo-toggle
                    title="Alternar modo claro ou escuro" aria-label="Alternar modo claro ou escuro" aria-pressed="false">
                <i class="fa fa-moon-o" data-buriti-modo-icone aria-hidden="true"></i>
            </button>
            <a href="#" class="notifications" title="Notificações" aria-label="Notificações">
                <img alt="Notificação" id="notificacao" src="{{ Asset::get('intranet/imagens/icon-nav-notifications.png') }}">
            </a>
            <a href="{{ Asset::get('intranet/logof.php') }}" class="header-sair" id="logout" title="Sair" aria-label="Sair">
                <i class="fa fa-sign-out" aria-hidden="true"></i>
            </a>
            <div class="dropdown user-account">
                <div class="dropbtn user-dropbtn" title="Conta">
                    <img class="avatar-35" height="35" src="{{ session('logged_user_picture') ?: Asset::get('intranet/imagens/user-perfil.png') }}" alt="Perfil">
                    <span class="user-drop-name">{{ $loggedUser->name }}</span>
                </div>
                <div class="dropdown-content">
                    <a href="{{ Asset::get('intranet/agenda.php') }}">Agenda</a>
                    <a href="{{ Asset::get('intranet/meusdados.php') }}">Meus dados</a>
                    <a href="{{ Asset::get('intranet/logof.php') }}">Sair</a>
                </div>
            </div>
        </div>
    </header>
    <div class="ieducar-content">
        <div class="ieducar-sidebar">
            @include('layout.menu')
        </div>
        <div class="ieducar-main">
            @include('layout.topmenu')
            <div class="ieducar-main-content">
                @include('layout.breadcrumb')
                @yield('content')
            </div>
        </div>
    </div>
    <footer class="ieducar-footer">
        @include('layout.footer')
    </footer>
</div>
@include('layout.vue')
@stack('end')
</body>
</html>
