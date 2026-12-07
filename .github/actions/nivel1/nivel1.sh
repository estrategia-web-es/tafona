#!/usr/bin/env bash
# Tafona · nivel1 — see action.yml for how this is maintained.
# Usage: nivel1.sh <project dir>   (env: RUNNER_TEMP, GITHUB_OUTPUT, GITHUB_STEP_SUMMARY optional)
set -uo pipefail
RUTA=${1:-.}
TMP=${RUNNER_TEMP:-/tmp}
RESUMEN="$TMP/tafona-nivel1.md"
MEDIDAS="$TMP/tafona-medidas.jsonl"
cd "$RUTA" || { echo "::error::no existe la carpeta $RUTA"; exit 1; }
touch "$MEDIDAS"

shopt -s nullglob
unlevelled=(); level1=(); browser=()
# Also the modules' own tests (plugin: modules/<name>/tests/), same rules.
for f in tests/*.test.mjs tests/*.test.js tests/*.test.cjs test/*.test.mjs test/*.test.js test/*.test.cjs \
         modules/*/tests/*.test.mjs modules/*/tests/*.test.js modules/*/tests/*.test.cjs \
         modules/*/test/*.test.mjs modules/*/test/*.test.js modules/*/test/*.test.cjs; do
  first=$(head -n1 "$f" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//')
  # Browser checks (Armazón: browser-<name>.test.mjs, in tests/ or modules/*/tests/) are level 1
  # because they only READ, but they read what a browser run saved before:
  # on a fresh runner there is none, and they would always be red (measured
  # 1-12-2026 on lavanderia-mallorca: 9 of 25). Counted apart until phase 2
  # runs the browser first. Matched by NAME, the Armazón's convention.
  if [[ "$(basename "$f")" == browser-* ]]; then browser+=("$f")
  elif [[ "$first" =~ ^//[[:space:]]*NIVEL:[[:space:]]*1([^0-9]|$) ]]; then level1+=("$f")
  elif [[ "$first" =~ ^//[[:space:]]*NIVEL: ]]; then :   # another level or BANCO DE TRABAJO: not ours
  else unlevelled+=("$f"); fi
done

rojas=(); verdes=(); salidas=""; total=0
for f in "${level1[@]}"; do
  ini=$(date +%s)
  out=$(node "$f" 2>&1); code=$?
  seg=$(( $(date +%s) - ini )); total=$(( total + seg ))
  if [ $code -eq 0 ]; then verdes+=("$f")
  else
    rojas+=("$f")
    salidas+=$'\n'"#### $f (código $code, ${seg} s)"$'\n\n```\n'"$(tail -n 30 <<< "$out")"$'\n```\n'
  fi
done

if [ ${#level1[@]} -eq 0 ]; then result=none
elif [ ${#rojas[@]} -gt 0 ]; then result=red
else result=green; fi

{
  echo "### Pruebas de nivel 1"; echo
  if [ ${#level1[@]} -eq 0 ]; then echo "Este proyecto no tiene pruebas de nivel 1."
  else echo "**${#verdes[@]} en verde, ${#rojas[@]} en rojo** (${#level1[@]} ficheros, ${total} s)."; fi
  if [ ${#rojas[@]} -gt 0 ]; then echo; echo "En rojo:"; printf -- '- `%s`\n' "${rojas[@]}"; fi
  if [ ${#verdes[@]} -gt 0 ]; then echo; echo "En verde:"; printf -- '- `%s`\n' "${verdes[@]}"; fi
  if [ ${#unlevelled[@]} -gt 0 ]; then
    echo; echo "**Sin nivel declarado** (la primera línea debe ser \`// NIVEL: <n>\`; una prueba que no corre parece que cubre algo):"
    printf -- '- `%s`\n' "${unlevelled[@]}"
  fi
  if [ ${#browser[@]} -gt 0 ]; then
    echo; echo "**Pendientes de navegador** (${#browser[@]}, no se corren aquí: leen lo que guarda una pasada de navegador, que es la fase 2):"
    printf -- '- `%s`\n' "${browser[@]}"
  fi
  if [ -n "$salidas" ]; then echo; echo "Salida (últimas 30 líneas) de las que fallan:"; echo "$salidas"; fi
} > "$RESUMEN"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then cat "$RESUMEN" >> "$GITHUB_STEP_SUMMARY"; fi
cat "$RESUMEN"

medida() { printf '{"name":"%s","value":%s,"unit":"%s"}\n' "$1" "$2" "$3" >> "$MEDIDAS"; }
medida tests.level1.files ${#level1[@]} tests
medida tests.level1.failed ${#rojas[@]} tests
medida tests.level1.seconds "$total" s
medida tests.level1.unlevelled ${#unlevelled[@]} tests
medida tests.browser.pending ${#browser[@]} tests

if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "result=$result" >> "$GITHUB_OUTPUT"; fi
for f in "${unlevelled[@]}"; do echo "::error file=$f::prueba sin «// NIVEL:» en la primera línea"; done
if [ ${#rojas[@]} -gt 0 ]; then echo "::error::${#rojas[@]} prueba(s) de nivel 1 en rojo"; fi
if [ "$result" = red ] || [ ${#unlevelled[@]} -gt 0 ]; then exit 1; fi
exit 0
