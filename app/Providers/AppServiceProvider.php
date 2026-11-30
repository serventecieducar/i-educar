<?php

namespace App\Providers;

use App\Models\LegacyInstitution;
use App\Providers\Postgres\DatabaseServiceProvider;
use App\Services\CacheManager;
use App\Services\StudentUnificationService;
use Exception;
use iEducar\Modules\ErrorTracking\HoneyBadgerTracker;
use iEducar\Modules\ErrorTracking\Tracker;
use iEducar\Support\Navigation\Breadcrumb;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Database\Schema\Builder as SchemaBuilder;
use Illuminate\Pagination\Paginator;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\URL;
use Illuminate\Support\ServiceProvider;
use Laravel\Telescope\TelescopeServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Load migrations from other repositories or packages.
     *
     * @return void
     */
    private function loadLegacyMigrations()
    {
        foreach (config('legacy.migrations') as $path) {
            if (is_dir($path)) {
                $this->loadMigrationsFrom($path);
            }
        }
    }

    /**
     * Load legacy bootstrap application.
     *
     * @return void
     *
     * @throws Exception
     */
    private function loadLegacyBootstrap()
    {
        setlocale(LC_ALL, 'en_US.UTF-8');
        date_default_timezone_set(config('legacy.app.locale.timezone'));
    }

    /**
     * Bootstrap any application services.
     *
     * @return void
     *
     * @throws Exception
     */
    public function boot()
    {
        if ($this->app->runningInConsole()) {
            $this->loadMigrationsFrom([
                database_path('migrations/addressing'),
                database_path('migrations/audit'),
                database_path('migrations/educacenso'),
                database_path('migrations/exporter'),
                database_path('migrations/misc'),
                database_path('migrations/report'),
                database_path('migrations/table'),
                database_path('migrations/view'),
            ]);
            $this->loadLegacyMigrations();
        }

        if (env('ASSETS_SECURE')) {
            URL::forceScheme('https');
        }

        $this->loadLegacyBootstrap();

        try {
            \Carbon\Carbon::setLocale('pt_BR');
        } catch (\Throwable) {
            try {
                \Carbon\Carbon::setLocale('pt');
            } catch (\Throwable) {
                //
            }
        }

        Collection::macro('getKeyValueArray', function ($valueField) {
            $keyValueArray = [];
            foreach ($this->items as $item) {
                $keyValueArray[$item->getKey()] = $item->getAttribute($valueField);
            }

            return $keyValueArray;
        });

        SchemaBuilder::defaultStringLength(191);

        Paginator::defaultView('vendor.pagination.default');

        QueryBuilder::macro('whereUnaccent', function ($column, $value) {
            $this->whereRaw('unaccent(' . $column . ') ilike unaccent(\'%\' || ? || \'%\')', [$value]);
        });

        $this->registerPublicModules();
    }

    private function registerPublicModules(): void
    {
        if (class_exists(\iEducar\Packages\BuritiLagunaAmbiente\Support\BuritiUi::class)) {
            \iEducar\Packages\BuritiLagunaAmbiente\Support\BuritiUi::registrar();
        }

        if (! class_exists(\App\Support\PublicModuleRegistry::class)) {
            return;
        }

        \App\Support\PublicModuleRegistry::register('idiario', [
            // url resolvida abaixo — preferir SSO quando autenticado
            'titulo' => 'i-Diário',
            'descricao' => 'Diário de classe, frequência e lançamentos pedagógicos.',
            'url' => static fn () => \App\Support\IdiarioPortal::urlEntrada() ?? \App\Support\IdiarioPortal::url(),
            'icone' => 'fa-book',
            'css_class' => 'public-module idiario',
            'aparecer_na_home' => (bool) config('services.idiario.aparecer_na_home', true),
            'ordem' => 15,
            'ativo' => true,
            'cor' => '#0e7490',
            'periodo' => 'Permanente',
            'regra' => 'Professores e equipe da rede',
        ]);
    }

    /**
     * Register any application services.
     *
     * @return void
     */
    public function register()
    {
        $this->app->singleton(Breadcrumb::class);

        if ($this->app->environment('development', 'local', 'testing')) {
            $this->app->register(TelescopeServiceProvider::class);
        }

        $this->app->bind(Tracker::class, HoneyBadgerTracker::class);

        $this->app->bind(LegacyInstitution::class, function () {
            return LegacyInstitution::query()->where('ativo', 1)->firstOrFail();
        });

        $this->app->bind(StudentUnificationService::class, function () {
            return new StudentUnificationService(Auth::user());
        });

        Cache::swap(new CacheManager(app()));
        $this->app->register(DatabaseServiceProvider::class);
    }
}
