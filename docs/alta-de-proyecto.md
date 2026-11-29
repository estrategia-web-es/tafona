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

## Hosting que no es SiteGround

Los puntos 4 y 4 bis dan por hecho SiteGround: shell por SSH, `authorized_keys2`
con `command=` y WP-CLI. Primera web fuera: `llardestels-com` (OVH, dominio
llardestels.com, lanzamiento hacia el 4-12-2026). Hasta entonces su `tafona.yml`
apunta al staging (en nuestra SiteGround) y no tiene job `publicar`.

### Qué se mira antes

Antes de dar de alta nada, con las credenciales del cliente (en la máquina de
David, nunca en GitHub):

1. **¿Hay shell?** `timeout 20 ssh <usuario>@<host> 'echo ok'`. Un SFTP que
   entra no prueba nada: el de OVH de Llar d'Estels entra y cualquier orden por
   SSH se queda sin respuesta (29-11-2026).
2. **¿Hay `wp`?** `ssh … 'wp --info'`. Sin shell no se puede saber; se mira en
   el panel o se pregunta al soporte del hosting.
3. **¿Qué plan es?** En OVH, el plan de alojamiento (si incluye SSH y si se
   activa por usuario en el panel). Un usuario distinto del SFTP, o un plan
   superior, podría dar SSH: sin comprobar.
4. **¿Se puede restringir la llave?** Sin `authorized_keys` con `command=` no
   hay guardián: una llave con shell completa no es «solo lectura».

**Con shell y `wp`** se sigue el alta normal (puntos 4 y 4 bis, adaptando
rutas). **Sin ellos**, lo de abajo.

### Qué hace Tafona cuando no hay shell ni WP-CLI

**Lectura (la revisora).** No hay `ssh prod wp …` ni `ssh prod pagina`. Queda
`.tafona/ver.sh https://…` (la página real en navegador). En el alta: no hay
`PROD_LECTURA_KEY` y `tafona.yml` no declara `prod_host`/`prod_user`. La
revisora debe decir en su veredicto que no pudo comprobar el estado de la base
de datos (opciones, entradas, plugins). Una lectura por ruta REST de solo
lectura del plugin sería posible, pero no existe hoy.

**Aplicar una release.** Opciones:

| | Qué | Pros | Contras |
|---|---|---|---|
| (a) | Subir el tema hijo por SFTP desde el flujo y lanzar las migraciones por una ruta REST del plugin, autenticada | Automático | Hay que escribir en el plugin (ruta, autenticación con secreto propio, límite de uso); sin copia de BD ni deshacer automáticos; las credenciales SFTP del cliente tendrían que estar en GitHub (hoy solo en la máquina de David); una ruta que ejecuta código en producción es superficie de ataque |
| (b) | Pedir al cliente un plan con SSH | Reutiliza `aplicar.sh` tal cual, con copia de BD, `.ant` y deshacer | Cuesta dinero al cliente y depende de él |
| (c) | Despliegue a mano, paso a paso | Sirve ya; no toca el plugin ni pone secretos en GitHub | Lo hace una persona; sin guardián |

**Propuesta (decide David):** (c) para el lanzamiento del 4-12-2026 y, en
paralelo, preguntar al cliente por (b). Solo si (b) no es posible y habrá más
webs fuera de SiteGround, hacer (a) como proyecto aparte (plugin y seguridad),
no con prisas.

**Despliegue a mano (c).** Lo hace una persona con el OK de David:

1. La release de GitHub da el tema hijo (la etiqueta pone la `Version:`).
2. Copia previa: bajar por SFTP el tema actual a `~/copias/<fecha>/` y exportar
   la base de datos desde el panel de OVH. Si algo falla, parar.
3. Renombrar por SFTP el tema actual a `<tema>.ant`.
4. Subir el tema nuevo (con sus migraciones).
5. Migraciones: sin WP-CLI no se ejecutan solas. Si hay pendientes, **no se dan
   por aplicadas**: o se ejecutan desde otra máquina con acceso a la base de
   datos, o se dejan anotadas como pendientes en la issue. No improvisar SQL.
6. Mirar la página con `.tafona/ver.sh`, purgar la caché desde el panel del
   plugin de caché y anotar en la issue fecha, versión y dónde queda la copia.
7. **Deshacer:** renombrar `<tema>` a `<tema>.fallido` y `<tema>.ant` a `<tema>`;
   restaurar la base de datos solo si lo decide una persona.

El contrato de [migraciones](migraciones.md) (`wp estrategia migrar`) **no se
cumple** en este modo: un cambio de contenido sigue siendo una migración en el
tema hijo, pero hasta que haya (a) o (b) la aplica una persona (punto 5).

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
