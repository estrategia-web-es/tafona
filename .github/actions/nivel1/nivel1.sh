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

# What the project itself declares in package.json (Armazón SPAs: vitest).
script_of() { [ -f package.json ] && node -e 'try{const s=require("./package.json").scripts||{};process.stdout.write(s[process.argv[1]]||"")}catch(e){}' "$1"; }
uses_vitest() { [ -f package.json ] && node -e 'try{const p=require("./package.json");const d=Object.assign({},p.dependencies,p.devDependencies);process.exit(d.vitest||/vitest/.test((p.scripts||{}).test||"")?0:1)}catch(e){process.exit(1)}'; }
SCRIPT_T1=$(script_of test:1)
SCRIPT_T=$(script_of test)

# Where tests are looked for: the same places the project's runner looks.
# With vitest: every *.test.* outside node_modules (src/**, app/**, tests/…).
# Else tests/, test/ and the modules' own (plugin: modules/<name>/tests/).
if uses_vitest; then
  mapfile -t candidates < <(find . -name node_modules -prune -o -name .git -prune -o -name dist -prune -o -type f \
    \( -name '*.test.mjs' -o -name '*.test.js' -o -name '*.test.cjs' -o -name '*.test.ts' \) -print | sed 's|^\./||' | sort)
else
  candidates=(tests/*.test.mjs tests/*.test.js tests/*.test.cjs test/*.test.mjs test/*.test.js test/*.test.cjs
    modules/*/tests/*.test.mjs modules/*/tests/*.test.js modules/*/tests/*.test.cjs
    modules/*/test/*.test.mjs modules/*/test/*.test.js modules/*/test/*.test.cjs)
fi
for f in "${candidates[@]}"; do
  first=$(head -n1 "$f" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//')
  # Browser checks (Armazón: browser-<name>.test.mjs, in tests/ or modules/*/tests/) are level 1
  # because they only READ, but they read what a browser run saved before:
  # on a fresh runner there is none, and they would always be red (measured
  # 1-12-2026 on lavanderia-mallorca: 9 of 25). Counted apart until phase 2
  # runs the browser first. Matched by NAME, the Armazón's convention.
  if [[ "$(basename "$f")" == browser-* ]]; then browser+=("$f")
  elif [[ "$first" =~ ^//[[:space:]]*(NIVEL|level):[[:space:]]*1([^0-9]|$) ]]; then level1+=("$f")
  elif [[ "$first" =~ ^//[[:space:]]*(NIVEL|level): ]]; then :   # another level or BANCO DE TRABAJO: not ours
  else unlevelled+=("$f"); fi
done

rojas=(); verdes=(); salidas=""; total=0
# The project's own command wins when it declares one: test:1, or else test
# when the project has no «// NIVEL: 1» files. One «suite»; the exit code decides.
CMD=""
if [ -n "$SCRIPT_T1" ]; then CMD="npm run test:1"
elif [ -n "$SCRIPT_T" ] && { [ ${#level1[@]} -eq 0 ] || uses_vitest; }; then CMD="npm test"; fi
if [ -n "$CMD" ]; then
  ini=$(date +%s)
  out=$($CMD 2>&1); code=$?
  total=$(( $(date +%s) - ini ))
  level1=("$CMD")   # one suite
  if [ $code -eq 0 ]; then verdes+=("$CMD")
  else
    rojas+=("$CMD")
    salidas+=$'\n'"#### $CMD (código $code, ${total} s)"$'\n\n```\n'"$(tail -n 30 <<< "$out")"$'\n```\n'
  fi
  level1_runs=()
else
  level1_runs=("${level1[@]}")
fi
for f in "${level1_runs[@]}"; do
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
  else echo "**${#verdes[@]} en verde, ${#rojas[@]} en rojo** (${#level1[@]} $([ -n "$CMD" ] && echo suite || echo ficheros), ${total} s)."; fi
  if [ ${#rojas[@]} -gt 0 ]; then echo; echo "En rojo:"; printf -- '- `%s`\n' "${rojas[@]}"; fi
  if [ ${#verdes[@]} -gt 0 ]; then echo; echo "En verde:"; printf -- '- `%s`\n' "${verdes[@]}"; fi
  if [ ${#unlevelled[@]} -gt 0 ]; then
    echo; echo "**Sin nivel declarado** (la primera línea debe ser \`// NIVEL: <n>\` o \`// level: <n>\`; una prueba que no corre parece que cubre algo):"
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
for f in "${unlevelled[@]}"; do echo "::error file=$f::prueba sin «// NIVEL:» ni «// level:» en la primera línea"; done
if [ ${#rojas[@]} -gt 0 ]; then echo "::error::${#rojas[@]} prueba(s) de nivel 1 en rojo"; fi
if [ "$result" = red ] || [ ${#unlevelled[@]} -gt 0 ]; then exit 1; fi
exit 0
