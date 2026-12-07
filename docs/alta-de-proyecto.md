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
   `<url-web>` es la dirección **final**: la que responde 200 sin redirigir.
   `aplicar.sh` exige un 2xx y no sigue redirecciones a propósito, así que
   una URL que redirige (301/302) hace volver atrás el tema. Compruébala con
   `curl -s -o /dev/null -w '%{http_code}' <url>`: tiene que dar `200`. En una
   web con WPML suele ser la del idioma por defecto. Ejemplo: en
   gastronomicament.cat, `https://gastronomicament.cat/` da 301 a `/ca`, y el
   primer despliegue (v0.2.0, 29-11-2026) falló; la línea correcta lleva
   `https://gastronomicament.cat/ca`.
3. Probar el guardián con `servidor/probar-aplicar.sh` (en local, con wp y
   curl falsos) antes de instalarlo.
4. La privada, como `PROD_APLICAR_KEY` del repo; borrarla de la máquina.
5. El job `publicar` de `tafona.yml` declara dónde está el tema hijo en el
   repo (`tema_repo`); el servidor, en la línea de `authorized_keys2`.
6. Cada despliegue deja copia de la BD en `~/copias`, el tema anterior en
   `<tema>.ant` y una línea en `~/registro-aplicar.log`.
7. **Revocar:** borrar la línea de `authorized_keys2`.

## 4 ter. Construir: `npm run build` (solo si hay algo generado)

Tafona solo ejecuta órdenes de una lista fija (`--allowedTools` de
`trabajar.yml`). Para construir, **solo `npm run build`**: así cada proyecto
dice cómo se regenera lo generado sin que la lista crezca con las rutas de
cada repo. Si el proyecto tiene ficheros generados (hojas de CSS juntadas,
bundles), lleva un `package.json` con un script `build` que los regenera, sin
bajar nada de Internet. Si no tiene nada generado, no hace falta. Las pruebas
van aparte, por nivel 1 (5 bis).

**La trampa (29-11-2026, en la web de Estrategia Web):** sin `build`, Tafona
no pudo ejecutar `node tools/juntar-css.mjs`, editó a mano el CSS generado y
la prueba falló. **Quién lo mantiene:** quien añada un paso generado al
proyecto, lo añade a `build` en el mismo commit.

### Traer `main` a la rama y herramientas del repo

`--allowedTools` incluye también `git fetch origin`, `git merge origin/main` y
`node tools/` (p. ej. `node tools/i18n.mjs` para regenerar traducciones). Así
Tafona puede poner una rama al día con `main` y resolver conflictos: la rama
se publica ya fusionada, **sin `rebase` ni `push --force`**, sin reescribir la
historia. Motivo: plugin#39 tenía conflictos con una PR ya fusionada y las
traducciones no se podían regenerar (estrategia-web-wp-plugin#46).

## 5. La prueba

Una issue pequeña y real, la etiqueta `claude`, y mirar que salga la PR, el
veredicto de la revisora y la tarjeta en el tablero.

## 5 bis. Pruebas de nivel 1 (qué cuenta la acción `nivel1`)

El job `pruebas` (sin secretos, en Linux con Node 22 y PHP 8.3 con zip) corre
cada fichero `tests/*.test.{mjs,js,cjs}` y `test/*.test.{mjs,js,cjs}`, **y
también `modules/*/tests/` y `modules/*/test/`** (los módulos del plugin), cuya
primera línea sea `// NIVEL: 1`. Sin esa marca, el fichero cuenta como fallo.
Las de integración que necesitan un WordPress levantado NO son nivel 1.
La revisora lee el resultado (`.tafona/nivel1.md`) y la verificación lo lee con
`gh pr checks`; ninguna ejecuta `node tests/…` con la llave de producción.
La trampa: una prueba en una carpeta que la acción no recorre no se cuenta, y
«10 en verde» no dice nada de ella.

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
