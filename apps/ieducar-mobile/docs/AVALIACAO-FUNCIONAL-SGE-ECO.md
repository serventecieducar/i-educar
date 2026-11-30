# Avaliação funcional e visual — SGE - ECO

Data de referência: 2026-11-30.

## Veredito

O app está **apto como cliente operacional por perfil** (consultar + executar as escritas que a Apps-API expõe), com visual Workspace coerente.  
Escritas usam **POST** (sem PUT/PATCH/DELETE genérico) alinhadas aos fluxos web: almox (fechar/separar/trânsito/assinar), biblioteca (emprestar/devolver), conteúdos (criar/atualizar/excluir), reuniões (RSVP), busca ativa e governança.

## O que o app faz bem

| Área | Situação |
|------|----------|
| Visual / navegação | Workspace, hub de ambientes, shells por perfil, módulos em grade |
| Permissões | Token Sanctum com ability de perfil; 403 tratado nas ações |
| Família | Consulta filhos/reuniões/serviços; **escreve** acompanhamento de busca ativa e RSVP de reunião |
| Professor | **Escreve** chamada, notas, conteúdos (CRUD próprio), sync (turma da lotação) |
| Equipe | **Confirma** QR, **fecha/separa/trânsito**, **assina** pedidos; **empresta/devolve** biblioteca; ACT |
| Admin | Suspender/reativar, bloquear município, revogar token, auditoria |
| Governança web | Painel ERP (`/apps-api/governanca`) com KPIs, workbench e auditoria |

## Limites honestos (API + produto)

1. Família **não altera** cadastro escolar pelo app (correto: dados mestres ficam no i-Educar web).  
2. Chamada/notas do professor entram em **fila de sync** (não são DELETE/UPDATE legado direto).  
3. Exclusões são **por domínio** (conteúdo próprio, token, usuário) — não há CRUD genérico de tabelas.  
4. Telas secundárias (cardápio, fila…) ainda são listas amigáveis; aprofundar UX sob demanda.

## Critério “devidamente funcional”

Para o contrato atual (ondas 10–11 de escrita operacional): **sim**, com Apps-API publicada, features ligadas e módulos de domínio (almox/biblioteca/busca ativa) quando forem usados.
