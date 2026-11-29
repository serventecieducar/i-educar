# Comandos úteis em produção

> **Tipo:** Referência técnica · **Módulo:** Infraestrutura / deploy · **Público:** DevOps, suporte, desenvolvimento  
> **Índice:** [Documentação](../README.md)

Referência rápida para atualizar código, dependências, caches e o módulo de relatórios. Ajuste caminhos e usuário (`www-data`, `serventec`, etc.) ao seu ambiente.

**Composer:** os exemplos usam `php composer.phar` na raiz do i-Educar (arquivo `composer.phar` junto ao `composer.json`). Se usar o binário global `composer`, substitua o prefixo.

---

## Índice

| # | Seção |
|---|--------|
| — | [Pré-requisitos no servidor](#pré-requisitos-no-servidor) |
| 1 | [Atualizar o core](#1-atualizar-o-core-este-repositório) |
| 2 | [Dependências Composer](#2-dependências-composer) |
| 3 | [Pacote de relatórios](#3-pacote-de-relatórios-i-educar-reports-package) |
| 3.1 | [Módulo Power BI / BIS](#31-módulo-power-bi--bis-i-educar-bis-package) |
| 4–7 | [Laravel, FPM, permissões, fila](#4-laravel-caches-e-optimização) |
| 8–12 | [Jasper, instalações múltiplas, fork 2.11](#8-relacionado-com-jasper--relatórios) |
| — | [Ordem mínima sugerida (deploy)](#ordem-mínima-sugerida-deploy-típico) |

---

## Pré-requisitos no servidor

- **PHP** ≥ 8.3, extensões exigidas pelo `composer.json`; **Composer** disponível como `composer.phar` invocado via `php composer.phar`.
- **PostgreSQL** (ou o SGBD configurado) acessível.
- **Relatórios Jasper:** Java instalado; em `php.ini` / pool **FPM** não bloquear `exec` (e normalmente `shell_exec`) se usares `Portabilis_Report_ReportFactoryPHPJasper`.
- **Fila / Horizon / Pulse** (se activos): processo supervisor ou systemd conforme a vossa instalação.

---

## 1. Actualizar o core (este repositório)

Na raiz do projecto (onde está o `composer.json` do i-Educar):

```bash
cd /caminho/para/i-educar
git fetch origin
git checkout 2.11
git pull origin 2.11
```

Se existir **tag** com o mesmo nome que a branch, usa a referência explícita:

```bash
git pull origin refs/heads/2.11
```

---

## 2. Dependências Composer

```bash
php composer.phar install --no-dev --optimize-autoloader
```

Com **Composer Plug-and-Play** (pacotes em `packages/`):

```bash
php composer.phar plug-and-play
# ou, se o vosso fluxo usar:
# php composer.phar update
```

Registar pacotes Laravel após mudanças em `vendor/`:

```bash
php artisan package:discover --ansi
```

---

## 3. Pacote de relatórios (`i-educar-reports-package`)

Se o pacote estiver como **path** em `packages/serventec/i-educar-reports-package` (estrutura Serventec):

```bash
cd packages/serventec/i-educar-reports-package
git fetch origin
git checkout 2.11
git pull origin 2.11
cd ../../..
php composer.phar update serventec/i-educar-reports-package --no-dev --optimize-autoloader
php artisan package:discover --ansi
```

O nome após `update` deve ser **exactamente** o do `require` no `composer.json` da raiz (se ainda for `portabilis/i-educar-reports-package`, usa esse nome no comando).

Confirmar que os comandos existem:

```bash
php artisan list community
```

Instalação / ligação de assets e permissões (conforme README do pacote):

```bash
php artisan community:reports:install
```

Opções úteis: `--no-compile`, `--no-migrate` se precisares de controlar passos.

---

## 3.0 Otimizar Laguna (containers + DB + caches)

Após exportações pesadas (ex.: PDF de servidores) ou saturação do host:

```bash
bash scripts/otimizar-laguna
# ou
php artisan laguna:otimizar
# só caches/DB, sem Docker:
php artisan laguna:otimizar --sem-docker
```

Serviços religados por padrão: `postgres redis fpm nginx horizon php`. Conexão runtime: `laguna`.

No RH → Servidores, prefira **CSV/XLSX**; PDF fica limitado a 100 registros para não travar o Dompdf.

---

## 3.1 Módulo Power BI / BIS (`i-educar-bis-package`)

Pacote em `packages/serventec/i-educar-bis-package` · org: https://github.com/i-Educar/i-educar-powerbi-package

Ritual automatizado (composer path, migrate, assets):

```bash
bash scripts/instalar-bis
# ou
php artisan bis:instalar
```

Passos manuais equivalentes:

```bash
git clone https://github.com/i-Educar/i-educar-powerbi-package.git packages/serventec/i-educar-bis-package
php composer.phar plug-and-play
php composer.phar update serventec/i-educar-bis-package consoletvs/charts --no-interaction
php artisan migrate --force
php artisan vendor:publish --tag=bis-assets --force
```

Habilite o pacote em `config/tenants.local.php` → `packages['serventec/i-educar-bis-package']`. Menu: **Escola → BI** (`/bis`).

---

## 4. Laravel: caches e optimização

Após deploy ou quando algo parecer desactualizado:

```bash
php artisan optimize:clear
```

Se o deploy **recria** caches (recomendado em muitos ambientes):

```bash
php artisan config:cache
php artisan route:cache
php artisan view:cache
```

(Se não usarem `route:cache` / `view:cache` em produção, omitem esses passos.)

---

## 5. PHP-FPM / OPcache

Em muitos servidores o **OPcache** não volta a ler ficheiros alterados em `vendor/` até haver **reload** do pool PHP-FPM (ou restart do container PHP). Se após `php composer.phar install` o comportamento continuar o antigo, recarrega o FPM:

```bash
# Exemplo Debian/Ubuntu
sudo systemctl reload php8.3-fpm
```

---

## 6. Permissões (Laravel)

Se o script do projecto o definir:

```bash
php composer.phar run-script set-permissions
# ou manualmente storage e bootstrap/cache com escrita para o utilizador do servidor web
```

---

## 7. Fila e Horizon (se aplicável)

```bash
php artisan queue:restart
# Horizon, se estiver em uso:
php artisan horizon:terminate
```

---

## 8. Relacionado com Jasper / relatórios

- Núcleo: dependência **`geekcom/phpjasper`** na raiz do i-Educar; binário usado pelos comandos do pacote: `vendor/geekcom/phpjasper/bin/jasperstarter/bin/jasperstarter`.
- Erros comuns e Artisan `community:reports:*`: [PR-JASPER-REPORTS-PACKAGE.md](PR-JASPER-REPORTS-PACKAGE.md).
- Diagnóstico (exec, pastas, symlink do módulo, Java no PATH):

```bash
php artisan reports:jasper-diagnose
```

---

## 9. Várias instalações (um domínio = um `git pull` + uma BD) — uma funciona, outras não

Cada domínio tem **pasta própria** no servidor e **base PostgreSQL própria**. O PHP-FPM / `php.ini` pode ser o mesmo; o que muda é o **conteúdo do clone** e da **BD**. Ordem de verificação:

1. **Paridade de código e vendor** — Em **cada** pasta do i-Educar: mesmo branch/commit (`git rev-parse HEAD`), `php composer.phar install` concluído, pasta `vendor/geekcom/phpjasper` presente. O comando `php artisan reports:jasper-diagnose` agora imprime uma tabela **“Paridade de instalação”** (Git, `composer.lock`, `config.php` em cache, `APP_URL`, factory) para **colar lado a lado** com a instalação que funciona.

2. **`bootstrap/cache/config.php`** — Se existir, foi gerado com `config:cache` **nessa** máquina após o `.env` correcto. **Não copies** `bootstrap/cache/*.php` de outro servidor (paths e `env()` ficam errados). Em cada clone: `php artisan config:clear` ou `php artisan config:cache` após ajustar `.env`.

3. **Symlink do pacote de relatórios** — `ieducar/modules/Reports` deve ser symlink válido para o `ieducar` do pacote. O diagnóstico indica **DESTINO INVÁLIDO** se o link estiver partido. Em cada instalação: `php artisan community:reports:link` (e o mesmo utilizador dono dos ficheiros que o FPM usa).

4. **Permissões em `ReportSources/`** — O Jasper grava ficheiros temporários na pasta de fontes. O core agora falha com mensagem explícita se a pasta **não for gravável**. Alinha `chown`/`chmod` com a instalação boa (`www-data` ou o user do pool).

5. **Tabela `settings` (mesmo sem multi-tenant)** — Por pedido HTTP, `LoadSettings` aplica a tabela **`settings` da BD dessa instalação** e pode **sobrepor** `legacy.report.default_factory` e `legacy.report.source_path`. Compare entre instalações:  
   `SELECT key, value FROM settings WHERE key LIKE 'legacy.report.%' ORDER BY key;`

6. **PHP-FPM vs CLI** — `reports:jasper-diagnose` corre em **CLI**; se `exec` aparecer aí mas falhar na web, confirma `exec` via **phpinfo()** no mesmo vhost (§11).

7. **Nginx / DNS / CDN** — `root` diferente, cache, IP antigo, ModSecurity (menos frequente que os pontos 1–5).

### Multi-tenant (`APP_MULTI_TENANT=true`)

Com várias bases no mesmo código, o ponto 5 aplica-se **por tenant**. O diagnóstico Artisan usa só o `DB_CONNECTION` do `.env`. O nome do banco da instituição no pedido HTTP fica em `config('legacy.app.database.dbname')` depois do `LoadSettings`. Como condicionar pacote, seed ou fila a uma instituição: [Multi-tenant](MULTI-TENANT.md).

---

## 10. Jasper e `exec()`: original Portabilis vs alterações (fork Serventec)

### O que o **upstream** Portabilis faz (`portabilis/i-educar`, branch `2.11`)

- `ReportFactoryPHPJasper` usa **`JasperPHP\JasperPHP`** (pacote Composer **`cossou/jasperphp`**, hoje marcado *abandoned*).
- Instancia `new JasperPHP` **sem** caminho absoluto ao binário; o vendor chama **`exec()`** no ficheiro `JasperPHP.php` do pacote para correr o **JasperStarter** (Java).
- **Não existe** verificação prévia `function_exists('exec')`; se `exec` estiver em `disable_functions`, o PHP falha **dentro** do vendor (mensagem pouco clara, por exemplo referência a `JasperPHP\exec()` consoante versão do PHP e do pacote).

### O que mudou neste fork (resumo)

| Tópico | Portabilis (original) | Fork (Serventec / alterações descritas) |
|--------|----------------------|------------------------------------------|
| Biblioteca | `cossou/jasperphp` | **`geekcom/phpjasper`** (`PHPJasper\PHPJasper`) |
| Caminho ao binário | Relativo ao pacote no vendor | **`base_path()`** ou **`JASPER_BIN_DIR`** (`config/legacy.php` → `legacy.report.jasper_bin_dir`) |
| Antes de gerar PDF | Nada | **`assertJasperRuntime()`** — verifica `function_exists('exec')`, pasta e `+x` do `jasperstarter` |
| Mensagem “exec indisponível” | Não existe no core | **Nova**, explícita, a orientar FPM / `php artisan reports:jasper-diagnose` |

**Conclusão:** o **requisito** de o PHP poder executar processos externos **já existia** no pacote original; **não** foi introduzido pelo fork. O fork **torna o erro visível cedo** e **corrige** o caminho ao JasperStarter com `geekcom/phpjasper`. **Remover** `assertJasperRuntime()` não “liberta” o `exec`; apenas voltaria a falhar mais tarde, com mensagem pior.

### Abordagens em **hosts** onde o relatório falha com `exec`

1. **Habilitar `exec` no PHP que serve o site (FPM)**  
   - Em `/etc/php/*/fpm/pool.d/*.conf` (ou `php.ini` do FPM), remover `exec` de `php_admin_value[disable_functions]` / `disable_functions`.  
   - `sudo systemctl reload php*-fpm`.  
   - Confirmar **no mesmo pool** do vhost (script `phpinfo()` ou ficheiro temporário com `function_exists('exec')` via HTTP).

2. **Manter política restritiva** — usar **factory remota** (`Portabilis_Report_ReportsRenderServerFactory` + `REPORTS_URL` / token em `config/legacy.php`), para o Jasper correr **fora** deste PHP (outro serviço ou máquina onde `exec` seja permitido). É o desenho previsto quando não se quer Jasper na app web.

3. **Tabela `settings` por instalação** — alinhar `legacy.report.*` em cada base (ver §9, mesmo sem multi-tenant).

4. **Não substituir `exec` por “desligar a verificação”** no código: isso só mascara a causa; o JasperStarter continua a precisar de executar um binário.

---

## 11. `php.ini` / PHP-FPM: permitir `exec()` para o Jasper

O **PHP CLI** (`php -i`) e o **PHP-FPM** (pedidos HTTP) usam ficheiros **diferentes**. O i-Educar nos relatórios usa o **FPM**. Ajusta a **versão** (`8.2`, `8.3`, …) e caminhos ao teu servidor (Debian/Ubuntu como referência).

### 11.1 Onde editar

| Contexto | Ficheiro típico |
|------------|-----------------|
| PHP-FPM global | `/etc/php/8.3/fpm/php.ini` |
| Pool de um site (recomendado) | `/etc/php/8.3/fpm/pool.d/www.conf` ou `pool.d/ieducar.conf` |
| Apache `mod_php` (raro hoje) | `/etc/php/8.3/apache2/php.ini` |

Depois de gravar: `sudo systemctl reload php8.3-fpm`.

### 11.2 Directiva principal: `disable_functions`

O Jasper (`geekcom/phpjasper`) precisa de **`exec()`**. Não pode constar em `disable_functions`.

**Exemplo — comentar a linha global** (em `fpm/php.ini`):

```ini
; Lista vazia = nenhuma função de sistema desactivada (máximo permissivo; só em ambientes controlados)
disable_functions =

; OU, se quiseres manter outras restrições, define uma lista SEM exec, shell_exec, proc_open, passthru, system
; (o Jasper usa sobretudo exec; outras partes do Laravel/podem usar proc_open)
disable_functions = pcntl_alarm,pcntl_fork,pcntl_waitpid,pcntl_wait,pcntl_wifexited,pcntl_wifstopped,pcntl_wifsignaled,pcntl_wexitstatus,pcntl_wtermsig,pcntl_wstopsig,pcntl_signal,pcntl_signal_dispatch,pcntl_get_last_error,pcntl_strerror,pcntl_sigprocmask,pcntl_sigwaitinfo,pcntl_sigtimedwait,pcntl_exec,pcntl_getpriority,pcntl_setpriority
```

**Importante:** se existir **outra** linha `disable_functions` mais abaixo ou no **pool**, a mais específica pode **sobrepor**. Grep ajuda:

```bash
sudo grep -R "disable_functions" /etc/php/8.3/fpm/
```

### 11.3 Pool FPM (exemplo de bloco)

Ficheiro: `/etc/php/8.3/fpm/pool.d/ieducar.conf` (nome à escolha). Ajusta `user`, `group`, `listen` e caminhos.

```ini
[ieducar]
user = www-data
group = www-data
listen = /run/php/php8.3-fpm-ieducar.sock
listen.owner = www-data
listen.group = www-data
pm = dynamic
pm.max_children = 50
pm.start_servers = 5
pm.min_spare_servers = 5
pm.max_spare_servers = 35

; Garantir que exec (e o que o Laravel/Jasper precisarem) NÃO estão na lista
php_admin_value[disable_functions] = pcntl_alarm,pcntl_fork,pcntl_waitpid
; Se esta linha existir com "exec" na lista, remove "exec", "shell_exec", "proc_open", "passthru", "system" conforme necessidade.

; Opcional: PHP consegue invocar java no PATH do worker
env[PATH] = /usr/local/bin:/usr/bin:/bin
```

Se o pool **não** definir `php_admin_value[disable_functions]`, herda o `php.ini` do FPM.

### 11.4 `open_basedir` (só se estiver activo)

Se usares `open_basedir`, tem de incluir **pelo menos**:

- raiz do projecto i-Educar (onde está `vendor/` e `ieducar/`);
- `/tmp` (ficheiros temporários de relatório);
- pastas do Java (`which java` / `readlink -f $(which java)`).

Exemplo ilustrativo (**uma única linha**, separador `:` no Linux):

```ini
php_admin_value[open_basedir] = /home/serventec/central-ba.serventecassessoria.com.br/:/tmp/:/usr/lib/jvm/
```

Erros típicos: esquecer o `vendor/geekcom` ou o symlink `ieducar/modules/Reports` dentro da raiz — tudo tem de cair **dentro** dos prefixos permitidos.

### 11.5 Outras directivas úteis (opcional)

```ini
; Relatórios grandes / Jasper
memory_limit = 512M
max_execution_time = 120

; Log de erros do pool (caminho à escolha)
php_admin_value[error_log] = /var/log/php8.3-fpm-ieducar.log
```

### 11.6 Verificação

1. `php -i | grep disable_functions` — reflecte **CLI**, não FPM.  
2. `phpinfo()` servido **pelo mesmo vhost** / pool, ou ficheiro temporário com `<?php var_export(function_exists('exec'));`.  
3. `php artisan reports:jasper-diagnose` no servidor (mesmo utilizador do pool, se possível: `sudo -u www-data …`).

---

## 12. Core 2.11: fork vs Portabilis (relatórios) e contornos

Referência: [`portabilis/i-educar`](https://github.com/portabilis/i-educar) branch **`2.11`**.

### 12.1 O que mudou no core (relatórios Jasper)

| Área | Portabilis (original 2.11) | Fork (alterações) |
|------|---------------------------|-------------------|
| `composer.json` (raiz) | Dependência `cossou/jasperphp` via pacote de relatórios | **`geekcom/phpjasper`** declarado no core |
| `ReportFactoryPHPJasper.php` | `JasperPHP\JasperPHP`, sem caminho absoluto ao bin | **`PHPJasper\PHPJasper($binDir)`**, `assertJasperRuntime()`, paths normalizados, opcional escrita em ReportSources |
| `config/legacy.php` | `report` só com `default_factory`, `source_path`, `remote_factory` | + `jasper_bin_dir` (`JASPER_BIN_DIR`), + `skip_sources_writable_check` (`REPORTS_SKIP_SOURCES_WRITABLE_CHECK`) |
| Comando Artisan | — | **`reports:jasper-diagnose`** (paridade entre instalações) |

O **fluxo** Portabilis (compilar/processar via JasperStarter + `exec`) **mantém-se**; o fork troca biblioteca abandonada, fixa caminhos e **falha cedo** com mensagens claras. **Não** há substituição do `exec` por outra API no core.

### 12.2 Contornos quando “deixou de funcionar” após actualizar o core

1. **`php composer.phar install`** em **cada** clone + `php artisan community:reports:link` + permissões em `ReportSources/` (ver §9 e `reports:jasper-diagnose`).
2. **`JASPER_BIN_DIR`** — caminho absoluto ao directório que contém `jasperstarter`, se o `vendor/` não estiver no sítio esperado.
3. **`REPORTS_SKIP_SOURCES_WRITABLE_CHECK=true`** — só se `is_writable(ReportSources)` for **falso positivo** (alguns NFS); não resolve falta real de permissão.
4. **Factory remota (sem `exec` na app web)** — no `.env`:  
   `REPORTS_FACTORY=Portabilis_Report_ReportsRenderServerFactory`  
   e preencher `REPORTS_URL`, `REPORTS_TOKEN` (`legacy.report.remote_factory`). O PDF gera-se noutro serviço (desenho original do i-Educar).
5. **Tabela `settings`** — valores `legacy.report.*` por instalação podem sobrepor o `.env`; alinhar com a instalação que funciona (SQL na §9).
6. **Regredir só em último caso** — voltar ao upstream Portabilis implica **voltar a `cossou/jasperphp`** e código antigo do factory (avisos Composer *abandoned*, caminhos antigos); não é recomendado face ao `geekcom/phpjasper`.

### 12.3 Diff local contra Portabilis (reproduzir no clone)

```bash
git fetch https://github.com/portabilis/i-educar.git 2.11:refs/remotes/portabilis/2.11
git diff portabilis/2.11 HEAD -- \
  ieducar/lib/Portabilis/Report/ReportFactoryPHPJasper.php \
  config/legacy.php \
  composer.json
```

O `composer.lock` diverge em muitas entradas; para Jasper, filtrar no diff ou procurar `geekcom/phpjasper` / `cossou/jasperphp`.

---

## Pacote `buriti/i-educar-setup-package` (Amélia Rodrigues e demais perfis)

Após `composer update buriti/i-educar-setup-package` e `php artisan optimize:clear`:

```bash
# Idades de referência e Educacenso no ano vigente
php artisan ieducar:idades-referencia --ano=2026 --force-production

# Atividades complementares EF — preparação (curso/regra, sem turmas)
php artisan ieducar:atividades-complementares-ef --apenas-preparacao --force-production

# Continuidade letiva (se ainda não rodou no setup)
php artisan ieducar:continuidade-letiva --ano-vigente=2026 --anos=2024,2025,2026 --force-production

# AC INEP nas turmas EF existentes
php artisan ieducar:atividades-complementares-ef --apenas-turmas --anos=2025,2026 --force-production
```

Documentação completa: `packages/buriti/i-educar-setup-package/docs/COMANDOS-ARTISAN.md`.

---

## Agendador Laravel (crontab)

Conforme a [documentação de Task Scheduling](https://laravel.com/docs/scheduling), o servidor deve ter **uma** entrada no crontab do usuário da aplicação. O Laravel dispara as rotinas definidas em `app/Console/Kernel.php` (ex.: `papeis-temporarios:revogar-expirados` diário às 01:20).

```cron
* * * * * www-data cd /var/www/ieducar && php artisan schedule:run >> /dev/null 2>&1
```

Em VPS, preferir `/etc/cron.d/ieducar-laravel-schedule` (campo usuário obrigatório). Alternativa: `sudo crontab -u www-data -e` sem o campo `www-data` na linha.

```bash
cd /var/www/ieducar && sudo -u www-data php artisan schedule:list
```
---

## Ordem mínima sugerida (deploy típico)

1. `git pull` no core (e no pacote local de relatórios em `packages/serventec/`, se existir).  
2. `php composer.phar install --no-dev --optimize-autoloader` (e `php composer.phar plug-and-play` se aplicável).  
3. `php artisan package:discover --ansi`  
4. Migrações, se necessário: `php artisan migrate --force`  
5. `php artisan community:reports:install` (se usarem o pacote de relatórios)  
6. `php artisan reports:jasper-diagnose` (deve terminar com código 0 em cada instalação / pool relevante)  
7. `php artisan optimize:clear` ou recriar `config:cache` / `route:cache` conforme política do ambiente  
8. Reload do **PHP-FPM** (todos os pools do i-Educar) se OPcache “segurar” código antigo  
9. `php artisan queue:restart` (e Horizon, se houver)

---

## Ver também

| Documento | Relação |
|-----------|---------|
| [Índice da documentação](../README.md) | Todos os guias por tema |
| [Matrícula dupla](../operacao/MATRICULA-DUPLA-REGULAR-AEE-ATIVIDADE-COMPLEMENTAR.md) | Seeds AEE, operação escolar |
| [Doc executivo — relatórios](../relatorios/DOC-EXECUTIVO-PACOTE-RELATORIOS-PORTABILIS.md) | Arquitetura Jasper |

---

[↑ Voltar ao índice](../README.md)
