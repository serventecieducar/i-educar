<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Symfony\Component\Process\Process;

class InstalarBisCommand extends Command
{
    protected $signature = 'bis:instalar';

    protected $description = 'Instala o módulo Power BI / BIS em packages/serventec/i-educar-bis-package, sem sudo';

    public function handle(): int
    {
        $script = base_path('scripts/instalar-bis');

        $process = new Process(['bash', $script]);
        $process->setTimeout(null);
        $process->setWorkingDirectory(base_path());
        $process->run(function (string $type, string $buffer): void {
            $this->output->write($buffer);
        });

        return $process->getExitCode() ?? self::FAILURE;
    }
}
