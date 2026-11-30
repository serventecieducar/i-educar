@php
    $modulosPublicos = \App\Support\PublicModuleRegistry::forExternalHome();
@endphp
@if($modulosPublicos !== [])
    <div class="public-modules">
        <header class="public-modules-head">
            <span class="public-modules-kicker">Serviços abertos</span>
            <h2 class="public-modules-title">Atendimento público</h2>
            <p class="public-modules-lead">Canais da SME para família e cidadão — sem login interno.</p>
        </header>

        <div class="public-modules-grid" role="list" data-pm-equal>
            @foreach($modulosPublicos as $modulo)
                @php
                    $ehValidador = ($modulo['key'] ?? '') === 'advanced-reports-validar'
                        || str_contains((string) ($modulo['css_class'] ?? ''), 'document-validate')
                        || ! empty($modulo['destaque_home']);
                    $badge = is_array($modulo['contador'] ?? null) ? $modulo['contador'] : null;
                    $titulo = trim((string) ($modulo['titulo'] ?? ''));
                    $desc = trim((string) ($modulo['descricao'] ?? ''));
                    $nome = $ehValidador ? 'Autenticidade' : ($titulo !== '' ? $titulo : 'Serviço');
                    if ($desc === '' && $ehValidador) {
                        $desc = 'Confira se um documento emitido pela SME é autêntico, pelo QR Code ou pelo código impresso.';
                    }
                    if ($desc === '' && $titulo !== '' && $titulo !== $nome) {
                        $desc = $titulo;
                    }
                @endphp
                <a class="{{ $modulo['css_class'] }} public-module-card{{ session('login.destino') === 'idiario' && ($modulo['key'] ?? '') === 'idiario' ? ' is-destino' : '' }}"
                   href="{{ $modulo['url'] }}"
                   style="--pm-cor: {{ $modulo['cor'] ?? '#475569' }}"
                   title="{{ $desc !== '' ? $desc : $nome }}"
                   role="listitem">
                    @if($badge !== null)
                        <span class="public-module-balloon" title="{{ $badge['rotulo'] }} — {{ $badge['valor'] }}">
                            {{ $badge['valor'] }}
                        </span>
                    @endif
                    <span class="public-module-ico" aria-hidden="true"><i class="fa {{ $modulo['icone'] }}"></i></span>
                    <span class="public-module-copy">
                        <span class="public-module-tag">{{ $nome }}</span>
                        @if($desc !== '')
                            <small>{{ $desc }}</small>
                        @endif
                    </span>
                    <span class="public-module-go" aria-hidden="true"><i class="fa fa-angle-right"></i></span>
                </a>
            @endforeach
        </div>
    </div>
    <script>
    (function () {
      var grid = document.querySelector('[data-pm-equal]');
      if (!grid) return;
      var lastW = -1;
      function cards() {
        return grid.querySelectorAll('.public-module-card');
      }
      function equalize() {
        var list = cards();
        var mobile = window.matchMedia('(max-width: 640px)').matches;
        var w = grid.clientWidth;
        if (mobile) {
          lastW = -1;
          for (var i = 0; i < list.length; i++) list[i].style.minHeight = '';
          return;
        }
        if (w === lastW && list.length && list[0].style.minHeight) return;
        lastW = w;
        for (var j = 0; j < list.length; j++) list[j].style.minHeight = '';
        var max = 0;
        for (var k = 0; k < list.length; k++) {
          max = Math.max(max, list[k].getBoundingClientRect().height);
        }
        if (max < 1) return;
        var px = Math.ceil(max) + 'px';
        for (var n = 0; n < list.length; n++) list[n].style.minHeight = px;
      }
      equalize();
      if (window.ResizeObserver) {
        new ResizeObserver(equalize).observe(grid);
      } else {
        window.addEventListener('resize', equalize);
      }
      window.addEventListener('load', function () {
        lastW = -1;
        equalize();
      });
    })();
    </script>
@endif
