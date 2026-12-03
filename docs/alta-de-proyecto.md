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
| `CLAUDE_CODE_OAUTH_TOKEN` | la suscripción de Claude de **proyectos@estrategiaweb.es** (no la personal de David) | 1Password, baúl Estrategia Web, «Claude - token de GitHub Actions» (su nota explica cómo se genera, la trampa de la ruta del CLI en Windows y cómo se renueva). Se copia con `op read "op://Estrategia Web/Claude - token de GitHub Actions/credential" \| gh secret set CLAUDE_CODE_OAUTH_TOKEN -R estrategia-web-es/<repo>` o con `bash herramientas/secretos-app.sh <repo>`. Caduca hacia el 29-11-2027 |
| `TAFONA_APP_ID` y `TAFONA_APP_KEY` | la GitHub App `tafona-estrategia-web`: en cada ejecución da un token de una hora que escribe en el tablero y pone etiquetas que sí arrancan flujos | 1Password, baúl Estrategia Web, «Tafona - GitHub App». Se copian con `bash herramientas/secretos-app.sh <repo>`. Repo a repo porque en el plan gratuito de GitHub los secretos de organización solo llegan a repos públicos. La App ya está instalada en todos los repos de la organización |
| `PROD_LECTURA_KEY` | la llave de solo lectura del servidor (si tiene web) | ver el punto 4 |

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

## 6. Qué declara el proyecto para el check «pruebas»

El job `pruebas` de `tafona.yml` (sin ningún secreto, en Linux, con Node 22 y
PHP 8.3 con la extensión zip) deja en cada PR un check verde o rojo; la
revisora y la verificación lo leen con `gh pr checks` y no ejecutan nada de
la PR. El proyecto dice qué se ejecuta de UNA de estas dos maneras:

1. **`.tafona/nivel1.cmd`**: la primera línea que no esté vacía ni empiece por
   `#` es el comando, desde la raíz (`npm test`, `node tests/run.mjs --nivel 1`).
   Si hay `package-lock.json`, antes se hace `npm ci`.
2. **Sin fichero**: cada `tests/*.test.{mjs,js,cjs}` o `test/*.test.{mjs,js,cjs}`
   cuya primera línea sea `// NIVEL: 1` (lo mismo que la acción `nivel1`).

Si no declara ninguna, el job **falla** con un mensaje que lo dice: no pasa
en verde. Las pruebas que necesitan un WordPress local son de nivel 2 y no
entran. El flujo está en `propuestas/workflows/pruebas.yml` hasta que una
persona lo copie a `.github/workflows/pruebas.yml`.

**Trampa:** el comando sale de la propia PR, así que una PR puede cambiar lo
que se ejecuta. El check es una puerta de calidad, no una frontera de
seguridad; la frontera es que el job no tiene secretos. Quien fusiona sigue
leyendo el diff.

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
