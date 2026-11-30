# EPIC — App unificado i-Educar (APK)

| Campo | Valor |
| --- | --- |
| Código | `apps/ieducar-mobile` |
| TR Laguna | **5.13** (família) + **5.14** (professor) + fatias equipe |
| Prioridade | **P0** |
| Backend | `buriti/i-educar-apps-api-package` · `/api/apps/v1` |
| Entrega | Um APK/AAB com experiências por perfil Sanctum |

## Objetivo

Entregar **um único aplicativo** instalável (APK debug agora; release/loja depois) em que a pessoa:

1. Configura a URL do i-Educar no primeiro acesso.
2. Autentica com as mesmas credenciais do portal web.
3. Acessa módulos e funções do seu perfil (família, professor ou equipe).
4. Recebe (família) notificações de reuniões e excesso de faltas; consulta notas e acompanha o aluno.
5. Lança (professor) chamada, notas, conteúdos/atividades e demais operações expostas pela API.

## Épicos filhos

1. **Fundação do cliente** — Flutter, secure storage (URL+token), Dio, onboarding, login, router por perfil.
2. **Shell família** — filhos, frequência, notas, reuniões, alertas de faltas, cardápio, fila, transporte, busca ativa.
3. **Shell professor** — turmas, chamada, notas, conteúdos/atividades (eventos), horário, sync offline.
4. **Shell equipe** — painel, almox QR, biblioteca, ACT (MVP leitura + confirmar QR).
5. **Push** — registro de device na API + FCM (homolog); deep links `ieducar://…`.
6. **Gate PoC local** — APK debug contra Docker; evidências de login + fluxos família/professor.

## Critérios de aceite (PoC local)

- [x] APK debug gerado em `apps/ieducar-mobile/build/app/outputs/flutter-apk/`
- [x] Onboarding persiste URL; `GET /auth/status` valida o host
- [x] Login Sanctum com perfil; 401 limpa sessão
- [x] Família lista filhos e abre notas/frequência/reuniões/alertas
- [x] Professor lista turmas e envia chamada/notas (202 + sync)
- [x] Device registra token push (mesmo sem FCM real no debug)

## Fora de escopo desta fatia

- Contas Google Play / Apple Developer e review de loja
- Assinatura digital nativa (abre WebView/LibreSign)
- Substituição do i-Diário web

## Dependências

- Apps-API habilitada (`APPS_API_ENABLED` / config SME)
- Docker i-Educar (nginx + php + postgres + redis)
- Endpoints novos: devices, reuniões, excesso de faltas, conteúdos professor
