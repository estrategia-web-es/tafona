# Dar de alta un proyecto en Tafona

Lo que necesita un repo para entrar en el proceso. Hecho en `gastronomicament-cat`,
`estrategiaweb-es`, el plugin y la propia Tafona (26-11-2026).

## 1. El fichero

Copiar [plantilla/tafona.yml](../plantilla/tafona.yml) a
`.github/workflows/tafona.yml` del proyecto y rellenar `prod_host`,
`prod_user` y `web` (si no tiene web, como el plugin o una herramienta,
quitar esas tres líneas). Nada más del proceso vive en el proyecto.

## 2. Los secretos del repo

| Secreto | Qué es | De dónde |
|---|---|---|
| `CLAUDE_CODE_OAUTH_TOKEN` | la suscripción de Claude de David | `claude setup-token`; caduca el 26-11-2027 |
| `TAFONA_APP_ID` y `TAFONA_APP_KEY` | la GitHub App `tafona-estrategia-web`: en cada ejecución da un token de una hora que escribe en el tablero y pone etiquetas que sí arrancan flujos | 1Password, baúl Estrategia Web, «Tafona - GitHub App». Se copian con `bash herramientas/secretos-app.sh <repo>`. Repo a repo porque en el plan gratuito de GitHub los secretos de organización solo llegan a repos públicos. La App ya está instalada en todos los repos de la organización |
| `PROD_LECTURA_KEY` | la llave de solo lectura del servidor (si tiene web) | ver el punto 4 |

Antes de lanzar `secretos-app.sh` hace falta `OP_SERVICE_ACCOUNT_TOKEN`: el token
de la cuenta de servicio de 1Password (`claude-ew`), que ve el baúl Estrategia
Web. En el PC de David está cifrado con DPAPI y se carga sin mostrarlo:

```
export OP_SERVICE_ACCOUNT_TOKEN="$(powershell -NoProfile -File C:/Users/David/secretos/op-token.ps1 | tr -d '\r')"
```

Solo funciona con su usuario de Windows. La trampa: sin la variable, `op whoami`
contesta «account is not signed in» y `op vault list --account …` se queda
esperando a que se desbloquee la app de escritorio. Parece que 1Password no
está, cuando lo que falta es la variable.

Un repo nuevo: añadirlo a `TODOS` en `herramientas/secretos-app.sh` y lanzar el
script con su nombre. Comprobar después con `gh secret list -R <org>/<repo>`.

## 3. Ajustes del repo

- Settings → Actions → General → **«Allow GitHub Actions to create and
  approve pull requests»**. Hay que mirarlo repo a repo: en el plugin estaba
  apagado aunque la organización lo permitía.
- Las etiquetas las crea Tafona sola en la primera ejecución.

## 4. La llave de solo lectura (solo si tiene web)

1. Generar una llave ed25519 nueva para ese repo.
2. En la cuenta de SiteGround de la web: `~/bin/solo-lectura.sh` (está en
   `auditoria-tool/servidor/`) y una línea en `~/.ssh/authorized_keys2`:
   `command="/home/<cuenta>/bin/solo-lectura.sh <dominio>",no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding <llave pública>`
   (copia de `authorized_keys2` antes).
3. Probarla con `auditoria-tool/servidor/probar-solo-lectura.sh`: lo que debe
   pasar pasa, lo que no, no.
4. La privada, como `PROD_LECTURA_KEY` del repo; borrarla de la máquina.

## 4 bis. La llave de aplicar (solo si despliega un tema hijo)

**Escribe en producción.** La instala una persona con el OK de David; Tafona
no instala nada en el servidor. Una por web.

1. Llave ed25519 nueva para ese repo.
2. En la cuenta de SiteGround: `servidor/aplicar.sh` de Tafona en
   `~/bin/` y una línea en `~/.ssh/authorized_keys2` (copia antes):
   `command="/home/<cuenta>/bin/aplicar.sh <dir-web> <dir-temas> <tema-hijo> <url-web>",no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding <llave pública>`
3. Probar el guardián con `servidor/probar-aplicar.sh` (en local, con wp y
   curl falsos) antes de instalarlo.
4. La privada, como `PROD_APLICAR_KEY` del repo; borrarla de la máquina.
5. El job `publicar` de `tafona.yml` declara dónde está el tema hijo en el
   repo (`tema_repo`); el servidor, en la línea de `authorized_keys2`.
6. Cada despliegue deja copia de la BD en `~/copias`, el tema anterior en
   `<tema>.ant` y una línea en `~/registro-aplicar.log`.
7. **Revocar:** borrar la línea de `authorized_keys2`.

## 5. La prueba

Una issue pequeña y real, la etiqueta `claude`, y mirar que salga la PR, el
veredicto de la revisora y la tarjeta en el tablero.

## Repos públicos (el plugin, la propia Tafona)

- Un repo **público** no puede usar flujos de uno **privado**: por eso Tafona
  se hizo pública el 26-11-2026 (el plugin falló con «workflow file issue» y
  cero trabajos mientras Tafona era privada).
- En un repo público cualquiera puede comentar `@claude`. La acción de Claude
  comprueba que quien lo pide tenga **permiso de escritura** en el repo; un
  extraño no lo arranca. Las etiquetas solo las ponen quienes escriben en el
  repo. Los secretos no llegan a las PR que vienen de forks.

## Trampas que ya mordieron

- Un fichero de proceso **copiado** en un proyecto se separa del de Tafona:
  nunca copiar, siempre llamar.
- Una PR creada por el bot de Actions **no arranca otros flujos** ni queda
  enlazada a su issue: por eso la revisora se lanza a mano y las PR dicen
  «Refs #n».
- `claude-code-action` no acepta eventos `push` ni actores bot sin
  `allowed_bots`, y deja las credenciales de git inservibles al terminar.
- PowerShell 5.1 añade CRLF al pasar un texto a un programa por tubería:
  `$t | gh secret set …` guarda el secreto con un `\r` al final. Copiar los
  secretos desde Bash, como hace `secretos-app.sh`, o pasar por `tr -d '\r'`.
