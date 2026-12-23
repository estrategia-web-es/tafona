#!/usr/bin/env bash
# Copia los secretos de Tafona (la GitHub App y el token de Claude de
# proyectos@) desde 1Password a los secretos de GitHub de uno o varios repos de estrategia-web-es. No imprime ningún valor:
# van de `op read` a `gh secret set` por una tubería.
#
#   bash herramientas/secretos-app.sh gastronomicament-cat estrategiaweb-es
#   bash herramientas/secretos-app.sh --todos       los repos que usan Tafona
#
# Necesita: `op` (1Password CLI) con OP_SERVICE_ACCOUNT_TOKEN de una cuenta de
# servicio que vea el baúl «Estrategia Web», y `gh` con permiso para poner
# secretos en esos repos.
#
# Cómo se mantiene:
#   - La fuente es 1Password: baúl «Estrategia Web», elemento «Tafona - GitHub
#     App», campo app_id y la clave privada (.pem) ADJUNTA. GitHub solo guarda
#     copias. Quien cambie algo lo cambia allí y vuelve a lanzar esto.
#   - CLAUDE_CODE_OAUTH_TOKEN: baúl «Estrategia Web», elemento «Claude - token
#     de GitHub Actions», campo credential (suscripción de proyectos@; caduca
#     hacia el 29-11-2027; su nota dice cómo se renueva).
#   - Rotar la clave: en la página de la App, «Generate a private key»;
#     adjuntar el .pem nuevo al elemento y quitar el viejo; cambiar ADJUNTO
#     abajo si el nombre cambia; lanzar con --todos; borrar la clave vieja en
#     la página de la App.
#   - Un repo nuevo de Tafona: añadirlo a TODOS y lanzarlo con su nombre.
#   - La trampa: el nombre de un elemento de 1Password no puede llevar «·» en
#     una referencia op:// («invalid character»); por eso el elemento usa guion.
set -euo pipefail
ORG=estrategia-web-es
REF="op://Estrategia Web/Tafona - GitHub App"
CLAUDE="op://Estrategia Web/Claude - token de GitHub Actions/credential"
ADJUNTO="tafona-estrategia-web.2026-11-29.private-key.pem"
TODOS="tafona estrategia-web-wp-plugin gastronomicament-cat estrategiaweb-es auditoria-tool llardestels-com armazon-ui"

[ $# -gt 0 ] || { sed -n '2,11p' "$0"; exit 1; }
[ "$1" = --todos ] && set -- $TODOS
for r in "$@"; do
  op read "$REF/app_id" </dev/null | gh secret set TAFONA_APP_ID -R "$ORG/$r" >/dev/null
  op read "$REF/$ADJUNTO" </dev/null | gh secret set TAFONA_APP_KEY -R "$ORG/$r" >/dev/null
  op read "$CLAUDE" </dev/null | gh secret set CLAUDE_CODE_OAUTH_TOKEN -R "$ORG/$r" >/dev/null
  echo "$r: TAFONA_APP_ID, TAFONA_APP_KEY y CLAUDE_CODE_OAUTH_TOKEN puestos"
done
