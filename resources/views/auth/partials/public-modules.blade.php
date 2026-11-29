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
    $qTiles = count($modulos);
@endphp
@if($modulosPublicos !== [])
    <div class="public-modules" data-pm-tiles="{{ $qTiles }}">
        <header class="public-modules-head">
            <span class="public-modules-kicker">Serviços abertos</span>
            <h2 class="public-modules-title">ATENDIMENTO PÚBLICO</h2>
            <p class="public-modules-lead">Canais da SME para família e cidadão — sem login interno.</p>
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
                    <small>{{ $validador['descricao'] ?? 'Confira se um documento emitido pela SME é autêntico, pelo QR Code ou pelo código impresso.' }}</small>
                    @if(!empty($validador['regra']) || !empty($validador['periodo']))
                        <span class="public-module-meta">
                            @if(!empty($validador['periodo']))
                                <span><i class="fa fa-calendar-o" aria-hidden="true"></i> {{ $validador['periodo'] }}</span>
                            @endif
                            @if(!empty($validador['regra']))
                                <span><i class="fa fa-shield" aria-hidden="true"></i> {{ $validador['regra'] }}</span>
                            @endif
                        </span>
                    @endif
                </span>
                <span class="public-module-go" aria-hidden="true"><i class="fa fa-angle-right"></i></span>
            </a>
        @endif

        @if($modulos !== [])
            <div class="public-modules-grid" role="list" data-pm-fit>
                @foreach($modulos as $modulo)
                    @php
                        $badge = is_array($modulo['contador'] ?? null) ? $modulo['contador'] : null;
                        $titulo = (string) ($modulo['titulo'] ?? '');
                        $desc = trim((string) ($modulo['descricao'] ?? ''));
                    @endphp
                    <a class="{{ $modulo['css_class'] }} public-module-card public-module-tile"
                       href="{{ $modulo['url'] }}"
                       style="--pm-cor: {{ $modulo['cor'] ?? '#475569' }}"
                       title="{{ $desc !== '' ? $desc : $titulo }}"
                       role="listitem">
                        <span class="public-module-ico" aria-hidden="true"><i class="fa {{ $modulo['icone'] }}"></i></span>
                        <span class="public-module-copy">
                            <strong>{{ $titulo }}</strong>
                            @if($desc !== '')
                                <small>{{ $desc }}</small>
                            @endif
                        </span>
                        @if($badge !== null)
                            <span class="public-module-badge" title="{{ $badge['rotulo'] }}">
                                <em>{{ $badge['valor'] }}</em>
                                <span>{{ $badge['rotulo'] }}</span>
                            </span>
                        @elseif(!empty($modulo['periodo']) || !empty($modulo['regra']))
                            <span class="public-module-meta">
                                @if(!empty($modulo['periodo']))
                                    <span><i class="fa fa-calendar-o" aria-hidden="true"></i> {{ $modulo['periodo'] }}</span>
                                @endif
                                @if(!empty($modulo['regra']))
                                    <span><i class="fa fa-unlock-alt" aria-hidden="true"></i> {{ $modulo['regra'] }}</span>
                                @endif
                            </span>
                        @endif
                    </a>
                @endforeach
            </div>
        @endif
    </div>
    <script>
    (function () {
      var grid = document.querySelector('[data-pm-fit]');
      if (!grid) return;
      var root = grid.closest('.public-modules');
      var n = grid.children.length;
      function fit() {
        var w = grid.clientWidth || (root ? root.clientWidth : 0);
        if (w < 40 || n < 1) return;
        var minCard = w < 420 ? 140 : (w < 720 ? 150 : 168);
        var cols = Math.max(1, Math.floor((w + 8) / (minCard + 8)));
        cols = Math.min(cols, n);
        /* Evita sobrar 1 card sozinho com 3 colunas quando há 4 itens, etc. */
        if (n > cols) {
          var resto = n % cols;
          if (resto === 1 && cols > 1) {
            cols = Math.max(1, cols - 1);
          }
        }
        grid.style.setProperty('--pm-cols', String(cols));
        grid.dataset.pmCols = String(cols);
      }
      fit();
      if (window.ResizeObserver) {
        new ResizeObserver(fit).observe(root || grid);
      } else {
        window.addEventListener('resize', fit);
      }
    })();
    </script>
@endif
