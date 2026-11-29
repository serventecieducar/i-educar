<?php

namespace App\Console;

use App\Jobs\CheckInstitutionConfigurationsJob;
use App\Jobs\TenantsJob;
use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Console\Kernel as ConsoleKernel;

class Kernel extends ConsoleKernel
{
    /**
     * The Artisan commands provided by your application.
     *
     * @var array
     */
    protected $commands = [
        //
    ];

    /**
     * Define the application's command schedule.
     *
     *
     * @return void
     */
    protected function schedule(Schedule $schedule)
    {
        $schedule->job(new TenantsJob(CheckInstitutionConfigurationsJob::class))->cron('0 8 1 1 *');

        $schedule->command('notifications:delete')->saturdays()->dailyAt('04:00');

        $schedule->command('audit:reconcile')->dailyAt('03:30')->withoutOverlapping();

        // Papéis temporários: encerra acessos adicionais com fim_em vencido.
        // Requer crontab no servidor (Laravel docs):
        // * * * * * cd /var/www/ieducar && php artisan schedule:run >> /dev/null 2>&1
        $schedule->command('papeis-temporarios:revogar-expirados')
            ->dailyAt('01:20')
            ->withoutOverlapping();
    }

    /**
     * Register the commands for the application.
     *
     * @return void
     */
    protected function commands()
    {
        $this->load(__DIR__ . '/Commands');

        require base_path('routes/console.php');
    }
}
