<?php

namespace App\Providers\Postgres;

use Illuminate\Database\PostgresConnection as ParentPostgresConnection;
use Staudenmeir\LaravelCte\Connections\CreatesQueryBuilder;

/**
 * Conexão PostgreSQL do i-Educar (legado: publicRun + setFetchMode).
 *
 * O pacote staudenmeir/laravel-cte (puxado por laravel-adjacency-list) troca o
 * db.factory e, sem este resolver + trait, passa a servir
 * Staudenmeir\LaravelCte\Connections\PostgresConnection — que não tem
 * setFetchMode/publicRun e quebra intranet/clsBancoPgSql.
 */
class PostgresConnection extends ParentPostgresConnection
{
    use CreatesQueryBuilder;

    public function publicRun($query, $bindings = [], $forceUseWritePdo = false)
    {
        return parent::run($query, $bindings, function ($query, $bindings) use ($forceUseWritePdo) {
            if ($this->pretending()) {
                return [];
            }

            $statement = $this->prepared($this->getPdoForSelect($forceUseWritePdo)
                ->prepare($query));
            $this->bindValues($statement, $this->prepareBindings($bindings));
            $statement->execute();

            $lower = strtolower($query);
            if (str_contains($lower, 'insert') || str_contains($lower, 'update') || str_contains($lower, 'delete')) {
                $this->recordsHaveBeenModified();
            }

            return $statement;
        });
    }

    public function setFetchMode($fetchMode)
    {
        $this->fetchMode = $fetchMode;
    }
}
