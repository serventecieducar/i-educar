# i-Educar Mobile (APK unificado)

**SGE - ECO** · versão **2.5.0** (build 250) · ecossistema **3.0**

Aplicativo Flutter único para **família**, **professor** e **equipe**, consumindo a Apps-API do i-Educar (`/api/apps/v1` + Sanctum).

## O que faz

- No primeiro acesso, a pessoa configura a **URL base** do sistema (ex.: `http://192.168.x.x` no Wi‑Fi local ou `https://ieducar.municipio.gov.br`).
- Login com a **mesma matrícula/senha** do portal web, escolhendo o perfil elegível.
- Shell por perfil com os módulos expostos no catálogo da API.
- Pais: filhos, notas, frequência, reuniões, alertas de excesso de faltas, cardápio, fila, etc.
- Professores: turmas, chamada, notas, horário, eventos/conteúdos, sync.
- Equipe: painel, almox (QR), biblioteca, contratações.

## Stack

| Camada | Tecnologia |
|--------|------------|
| UI | Flutter 3 + Material 3 |
| Estado | Riverpod |
| HTTP | Dio |
| Segredos | flutter_secure_storage (URL + token) |
| Backend | `buriti/i-educar-apps-api-package` |

## Pré-requisitos

- Flutter SDK ≥ 3.24
- Android SDK (cmdline-tools) para gerar APK
- i-Educar rodando (Docker) com Apps-API habilitada

## APK debug (já gerado)

```text
apps/ieducar-mobile/dist/app-debug.apk
```

Instale no celular (`adb install -r …`) ou compartilhe o arquivo. No onboarding, use o IP da máquina na LAN (porta 80 do nginx).

## Configurar e rodar (debug)

```bash
export JAVA_HOME="$HOME/.jdk/jdk-17.0.14+7"
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$HOME/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH"

cd apps/ieducar-mobile
flutter pub get
flutter run   # emulador ou device USB
# ou
flutter build apk --debug
```

No onboarding do app, informe a URL acessível pelo celular/emulador:

- Emulador Android → host: `http://10.0.2.2` (mapeia para o localhost da máquina)
- Celular na mesma rede → `http://<IP-LAN-da-máquina>` (porta 80 do `ieducar-nginx`)
- Produção/homolog → `https://…`

O build debug permite HTTP (`usesCleartextTraffic`).

## Estrutura

```text
apps/ieducar-mobile/
  lib/
    main.dart
    app.dart
    core/          # storage, dio, router, theme
    features/
      onboarding/
      auth/
      familia/
      professor/
      equipe/
  EPIC.md
  ROADMAP.md
  TODO.md
  README.md
```

## Documentação relacionada

- **Teste em celular físico:** [TESTE-APARELHO-FISICO.md](./TESTE-APARELHO-FISICO.md)
- Contrato Android: `packages/buriti/i-educar-apps-api-package/docs/DOC-TECNICO-APP-ANDROID-UNIFICADO.md`
- OpenAPI: `GET {HOST}/api/apps/v1/openapi.yaml`
- Este app: [EPIC.md](./EPIC.md) · [ROADMAP.md](./ROADMAP.md) · [TODO.md](./TODO.md)

## Licença

Alinhada ao i-Educar (GPL-2.0-or-later) para código que integra o monorepo.
