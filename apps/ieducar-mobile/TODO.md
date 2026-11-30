# TODO — App unificado i-Educar

## Fundação

- [x] README / EPIC / ROADMAP / TODO
- [x] Scaffold Flutter (`pubspec`, Android cleartext, deep links base)
- [x] Secure storage: `base_url`, `token`, `perfil`, `device_name`
- [x] Cliente Dio com interceptor Bearer + base URL dinâmica
- [x] Tela onboarding (URL) + validação `GET /auth/status`
- [x] Tela login (matrícula, senha, perfil)
- [x] Router: splash → onboard/login → shell perfil
- [x] APK debug gerado neste ambiente (`build/app/outputs/flutter-apk/app-debug.apk`)

## Família

- [x] Lista de filhos + detalhe
- [x] Frequência e notas por aluno
- [x] Reuniões (`GET /familia/reunioes`)
- [x] Alertas excesso de faltas (`GET /familia/filhos/{id}/faltas-excesso`)
- [x] Cardápio / fila / transporte / busca ativa (leitura)
- [ ] UI rica / gráficos de boletim
- [ ] Push real de convocação de reunião (hoje: registro de device + demo)

## Professor

- [x] Lista de turmas
- [x] Lançar chamada (POST)
- [x] Lançar notas (POST)
- [x] Conteúdos / atividades (`GET|POST /professor/conteudos`)
- [ ] Fila offline local → `/professor/sync` (Drift)
- [ ] Lista de alunos da turma (hoje: ID manual no formulário)

## Equipe (MVP)

- [x] Painel
- [x] Lista pedidos almox + confirmar token QR (manual)
- [ ] Scanner de câmera (CameraX / mobile_scanner)

## Push

- [x] `POST /devices` registro token (backend + chamada no login)
- [ ] Integração FCM real (homolog)
- [ ] Deep links `ieducar://…` nativos

## Qualidade

- [x] APK debug gerado neste ambiente
- [x] Smoke API: `GET /auth/status` → apps habilitados
- [ ] Smoke E2E no emulador com usuário família/professor
- [ ] Tratamento visual completo de município suspenso / feature desabilitada
