# ROADMAP — App unificado i-Educar

> Cliente: `apps/ieducar-mobile` · Backend: `buriti/i-educar-apps-api-package`

```text
Onboarding URL → auth/status → Login Sanctum
        ↓
   Shell por perfil (token ability)
        ↓
 /api/apps/v1/*  (família | professor | equipe)
```

## Fases

### F0 · Ambiente e contrato (agora)

- Scaffold Flutter + Material 3
- Docs EPIC / TODO / README / ROADMAP
- Endpoints backend: devices, reuniões, excesso faltas, conteúdos
- APK debug buildável neste host

### F1 · Fundação do app

- Secure storage (base URL + token + perfil)
- Login / logout / me
- Navegação bottom/drawer por perfil
- Tratamento 401 / 403 / 503 conforme DOC técnico

### F2 · Família (5.13)

- Filhos, notas, frequência
- Reuniões e alertas de excesso de faltas
- Cardápio, fila, transporte, atendimentos, biblioteca, busca ativa

### F3 · Professor (5.14)

- Turmas, chamada, notas
- Conteúdos / atividades
- Horário, eventos, sync offline (fila local → `/professor/sync`)

### F4 · Equipe + Push

- Painel e QR almox
- Registro FCM + tópicos por perfil/aluno
- Deep links

### F5 · Loja (pós-PoC)

- Assinatura release, ícones, políticas
- Internal testing Play Store
- Fechar ≤15% gaps TR em ≤30 dias

## Marcos

| Marco | Evidência |
| --- | --- |
| M1 PoC local | APK debug + login + filhos/turmas |
| M2 Família completa | Notas + faltas + reuniões + push alerta |
| M3 Professor operacional | Chamada/notas aceitas (202) |
| M4 Handoff loja | AAB + checklist 5.13-LOJA / 5.14-LOJA |
