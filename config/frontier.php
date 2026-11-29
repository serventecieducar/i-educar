<?php

declare(strict_types=1);

/**
 * Configuração Laguna da Frontier (SPA da pré-matrícula).
 * Defaults apontam para /pre-matricula-digital; variáveis de .env ainda sobrescrevem.
 */
return [

    'frontier' => [

        'enabled' => env('FRONTIER_DEFAULT_ENABLED', true),

        'type' => env('FRONTIER_TYPE', 'view'),

        'endpoint' => env('FRONTIER_ENDPOINT', '/pre-matricula-digital'),

        'view' => env('FRONTIER_VIEW', 'frontier::index'),

        'views' => [
            'frontier' => env('FRONTIER_VIEWS_PATH')
                ? base_path(env('FRONTIER_VIEWS_PATH'))
                : base_path('packages/portabilis/pre-matricula-digital/dist'),
        ],

        'publishes' => [
            'frontier' => [
                __DIR__ . '/frontier.php' => config_path('frontier.php'),
            ],
        ],

        'middleware' => [],

        'replaces' => array_combine(
            array_filter(explode(',', env('FRONTIER_FIND', ''))),
            array_filter(explode(',', env('FRONTIER_REPLACE_WITH', ''))),
        ),

        'cache' => env('FRONTIER_CACHE', true),

        'headers' => [
            'Accept' => 'text/html',
        ],

        'host' => env('FRONTIER_PROXY_HOST', ''),

        'rules' => array_filter(explode('|', env('FRONTIER_PROXY_RULES', ''))),

    ],

    'proxy' => [

        'enabled' => env('FRONTIER_PROXY_ENABLED', true),

        'type' => 'proxy',

        'host' => env('FRONTIER_PROXY_HOST', env('FRONTIER_VIEW', '')),

        'rules' => array_filter(explode('|', env('FRONTIER_PROXY_RULES', ''))),

    ],

];
