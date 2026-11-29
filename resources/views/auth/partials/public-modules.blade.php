@php
    $modulosPublicos = \App\Support\PublicModuleRegistry::forExternalHome();

    $validador = null;
    $modulos = [];
    foreach ($modulosPublicos as $modulo) {
        $ehValidador = ($modulo['key'] ?? '') === 'advanced-reports-validar'
            || str_contains((string) ($modulo['css_class'] ?? ''), 'document-validate')
            || ! empty($modulo['destaque_home']);
        if ($ehValidador && $validador === null) {
            $validador = $modulo;
            continue;
        }
        $modulos[] = $modulo;
    }
@endphp
@if($modulosPublicos !== [])
    <div class="public-modules" data-pm-concept="canais">
        <header class="public-modules-head">
            <span class="public-modules-kicker">Canais da SME</span>
            <h2 class="public-modules-title">Atendimento público</h2>
            <p class="public-modules-lead">Cada serviço usa a identidade do próprio módulo — acesso sem login interno.</p>
        </header>

        @if($validador)
            <a class="{{ $validador['css_class'] }} public-module-card public-module-featured"
               href="{{ $validador['url'] }}"
               style="--pm-cor: {{ $validador['cor'] ?? '#0e7f6c' }}"
               title="{{ $validador['descricao'] ?? $validador['titulo'] }}">
                <span class="public-module-ico" aria-hidden="true"><i class="fa {{ $validador['icone'] }}"></i></span>
                <span class="public-module-copy">
                    <span class="public-module-tag">Autenticidade</span>
                    <strong>{{ $validador['titulo'] }}</strong>
                    <small>{{ $validador['descricao'] ?? 'Confira se um documento emitido pela SME é autêntico.' }}</small>
                </span>
                <span class="public-module-go" aria-hidden="true"><i class="fa fa-arrow-right"></i></span>
            </a>
        @endif

        @if($modulos !== [])
            <nav class="public-modules-rail" aria-label="Serviços públicos">
                @foreach($modulos as $modulo)
                    @php
                        $badge = is_array($modulo['contador'] ?? null) ? $modulo['contador'] : null;
                        $titulo = (string) ($modulo['titulo'] ?? '');
                        $desc = trim((string) ($modulo['descricao'] ?? ''));
                        $temProcesso = $badge !== null && (int) ($badge['valor'] ?? 0) > 0;
                        $valorBadge = $badge !== null ? (int) ($badge['valor'] ?? 0) : null;
                        $rotuloBadge = $badge['rotulo'] ?? ($temProcesso ? 'em aberto' : 'sem processos');
                    @endphp
                    <a class="{{ $modulo['css_class'] }} public-module-card public-module-channel{{ $temProcesso ? ' has-processo' : '' }}"
                       href="{{ $modulo['url'] }}"
                       style="--pm-cor: {{ $modulo['cor'] ?? '#475569' }}"
                       title="{{ $desc !== '' ? $desc : $titulo }}">
                        <span class="public-module-accent" aria-hidden="true"></span>
                        <span class="public-module-ico" aria-hidden="true"><i class="fa {{ $modulo['icone'] }}"></i></span>
                        <span class="public-module-copy">
                            <strong>{{ $titulo }}</strong>
                            @if($desc !== '')
                                <small>{{ $desc }}</small>
                            @endif
                        </span>
                        <span class="public-module-meta">
                            @if($badge !== null)
                                <span class="public-module-count{{ $temProcesso ? ' is-aberto' : '' }}" title="{{ $rotuloBadge }}">
                                    <em>{{ $valorBadge }}</em>
                                    <span>{{ $rotuloBadge }}</span>
                                </span>
                            @elseif(!empty($modulo['periodo']))
                                <span class="public-module-period">
                                    <i class="fa fa-calendar-o" aria-hidden="true"></i>
                                    {{ $modulo['periodo'] }}
                                </span>
                            @else
                                <span class="public-module-period">
                                    <i class="fa fa-external-link" aria-hidden="true"></i>
                                    Público
                                </span>
                            @endif
                        </span>
                    </a>
                @endforeach
            </nav>
        @endif
    </div>
@endif
