# Teste do i-Educar Mobile em aparelho físico

Guia para instalar e validar o APK debug em um **celular Android real**, apontando para o i-Educar deste ambiente (Docker / LAN).

Documento relacionado: [README.md](./README.md) · contrato API em `packages/buriti/i-educar-apps-api-package/docs/DOC-TECNICO-APP-ANDROID-UNIFICADO.md`.

---

## 1. Pré-requisitos

| Item | Detalhe |
|------|---------|
| Celular Android | USB com cabo de dados (não só carga) |
| Mesma rede Wi‑Fi | Celular e PC na mesma LAN |
| i-Educar no ar | Containers `ieducar-nginx` (porta **80**), `ieducar-php`, `ieducar-postgres`, etc. |
| Apps-API | `GET /api/apps/v1/auth/status` → `apps_habilitados: true` |
| APK | `apps/ieducar-mobile/dist/app-debug.apk` (~153 MB) |
| Ferramentas no PC | `adb` (`$ANDROID_HOME/platform-tools`) |

> O build debug já permite HTTP (`usesCleartextTraffic=true`). Em produção use HTTPS.

---

## 2. Preparar o celular

1. Abra **Configurações → Sobre o telefone**.
2. Toque várias vezes em **Número da compilação** até liberar as opções de desenvolvedor.
3. Em **Opções do desenvolvedor**, ative **Depuração USB**.
4. Conecte o cabo USB ao PC.
5. No celular, aceite o diálogo **Permitir depuração USB** (marque “sempre deste computador” se desejar).
6. Mantenha o celular na **mesma Wi‑Fi** do PC (não use só dados móveis).

---

## 3. Conferir o aparelho no PC

```bash
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$ANDROID_HOME/platform-tools:$PATH"

adb devices -l
```

Esperado:

```text
List of devices attached
XXXXXXXX    device usb:... product:... model:...
```

| Situação | O que fazer |
|----------|-------------|
| Lista vazia | Trocar cabo/porta USB; no celular, desative e reative Depuração USB |
| `unauthorized` | Aceitar o prompt no celular; ou *Revogar autorizações USB* e reconectar |
| `offline` | `adb kill-server && adb start-server` e reconectar |

---

## 4. Instalar o APK

### Via ADB (recomendado)

```bash
adb install -r /home/jadergabriel/i-educar/apps/ieducar-mobile/dist/app-debug.apk
```

`-r` reinstala mantendo dados se o app já existir.

### Sem cabo

1. Copie o arquivo `dist/app-debug.apk` para o celular (Drive, cabo em modo arquivo, etc.).
2. Abra o APK no gerenciador de arquivos.
3. Se pedir, permita **Instalar apps de fontes desconhecidas** para aquele gerenciador.
4. Confirme a instalação.

O ícone do app aparece como **ieducar_mobile** / **i-Educar**.

---

## 5. Descobrir a URL do sistema (LAN)

No PC:

```bash
hostname -I | awk '{print $1}'
```

Use no app:

```text
http://IP_DO_PC
```

Exemplos:

| Onde roda o app | URL |
|-----------------|-----|
| Celular físico na LAN | `http://192.168.x.x` (IP do PC) |
| Emulador Android | `http://10.0.2.2` (**não** use no celular físico) |
| Homolog / produção | `https://ieducar.municipio.gov.br` |

Antes de abrir o app, teste no **navegador do celular**:

```text
http://IP_DO_PC/api/apps/v1/auth/status
```

Resposta esperada (trecho):

```json
{
  "apps_habilitados": true,
  "auth": "sanctum",
  "perfis": ["familia", "professor", "equipe", "admin"]
}
```

Se o navegador do celular não carregar essa URL, o app também não vai — corrija rede/firewall antes.

---

## 6. Fluxo no app

1. **Onboarding** — informe a URL (`http://IP_DO_PC`) e toque em Continuar.
2. O app chama `GET /api/apps/v1/auth/status`. Se o município estiver suspenso, aparece a mensagem da API.
3. **Login** — matrícula e senha **iguais às do portal web**; escolha o perfil (`Família`, `Professor` ou `Equipe`).
4. O app envia `POST /api/apps/v1/auth/login` e, em seguida, registra o device em `POST /api/apps/v1/devices`.
5. Você cai no shell do perfil:
   - **Família:** filhos, reuniões, notas, frequência, excesso de faltas, módulos extras.
   - **Professor:** turmas, chamada, notas, conteúdos/atividades.
   - **Equipe:** painel, pedidos almox, confirmar token QR.

Para trocar de servidor: no login, use **Trocar URL** (limpa URL e sessão).

---

## 7. Checklist de validação (PoC)

Marque ao testar:

- [ ] `adb devices` mostra o aparelho como `device`
- [ ] APK instalado sem erro
- [ ] Navegador do celular abre `/api/apps/v1/auth/status`
- [ ] Onboarding aceita a URL e avança
- [ ] Login família com credencial web válida
- [ ] Lista de filhos / reuniões carrega (ou mensagem clara se vazio)
- [ ] Detalhe do aluno: notas, frequência, faltas, alertas
- [ ] Login professor: turmas listadas; chamada/nota retornam 202 (quando turma válida)
- [ ] Logout e novo login funcionam
- [ ] Trocar URL volta ao onboarding

---

## 8. Problemas comuns

### Celular não alcança o PC

- Confirme IP: `hostname -I` no PC e compare com o digitado no app (sem barra no final).
- Firewall do PC/roteador bloqueando porta **80** → liberar acesso da LAN ao nginx.
- VPN no celular ou no PC pode isolar a LAN.
- Guest Wi‑Fi às vezes isola clientes entre si — use a rede principal.

### Login falha (`invalid_credentials` / 401)

- Use a **matrícula** do funcionário/portal, não e-mail (salvo se for o login configurado).
- Perfil escolhido precisa ser elegível (ex.: família só se houver vínculo responsável↔aluno).

### `apps_habilitados: false` / 503

- Município bloqueado ou feature desligada na configuração SME (`/apps-api/configuracao`).

### `Perfil insuficiente` / 403

- Token de um perfil acessando rota de outro (ex.: família em `/professor/...`).
- Faça logout e entre de novo no perfil correto.

### App antigo / comportamento estranho

```bash
adb uninstall br.gov.ieducar.ieducar_mobile
adb install /home/jadergabriel/i-educar/apps/ieducar-mobile/dist/app-debug.apk
```

(Confirme o `applicationId` em `android/app/build.gradle` se o uninstall falhar.)

### Regenerar o APK

```bash
export JAVA_HOME="$HOME/.jdk/jdk-17.0.14+7"
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$HOME/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$PATH"

cd /home/jadergabriel/i-educar/apps/ieducar-mobile
flutter build apk --debug
mkdir -p dist
cp -f build/app/outputs/flutter-apk/app-debug.apk dist/app-debug.apk
adb install -r dist/app-debug.apk
```

---

## 9. Logs úteis durante o teste

```bash
# Logcat filtrando o app
adb logcat | grep -iE 'flutter|ieducar|dio|AndroidRuntime'

# Ver se a API responde no PC
curl -sS http://127.0.0.1/api/apps/v1/auth/status | head -c 400; echo
```

No celular, se a instalação foi via ADB e o Flutter estiver no PATH do PC, também é possível:

```bash
cd /home/jadergabriel/i-educar/apps/ieducar-mobile
flutter run -d <device_id>
```

(`adb devices` mostra o `device_id`.)

---

## 10. Resumo rápido

```text
1. Depuração USB + mesma Wi‑Fi
2. adb devices  →  device
3. adb install -r …/app-debug.apk
4. No PC: hostname -I
5. No app: http://IP_DO_PC
6. Login = matrícula/senha do portal + perfil
```
