# Propuesta para #97: lo que toca flujos (no lo puede escribir el bot)

Hecho en la PR (acción `nivel1`, no es un flujo): usa `npm run test:1` / `npm test` del proyecto, acepta `// level: <n>`, busca los `*.test.*` donde los busca vitest.

## 1. `test:3` en `revisar` y `publicar` (punto 3)

Tras el paso «Pruebas de nivel 1», en el mismo trabajo (`pruebas` en revisar; antes de publicar en publicar):

```yaml
      - name: Pruebas de nivel 3 (navegador, solo si el proyecto declara test:3)
        id: nivel3
        continue-on-error: true
        working-directory: pr        # . en publicar
        run: |
          if node -e 'process.exit((require("./package.json").scripts||{})["test:3"]?0:1)' 2>/dev/null; then
            npx playwright install --with-deps chromium
            npm run test:3 2>&1 | tee "$RUNNER_TEMP/tafona-nivel3.log"; exit "${PIPESTATUS[0]}"
          else echo "sin test:3"; fi
```

Después: subir `tafona-nivel3.log` en el artefacto `tafona-nivel1`, copiarlo a `.tafona/nivel3.md` junto a `nivel1.md`, y decirle al revisor (prompt, línea «PRUEBAS DE NIVEL 1») que lo lea igual: rojo = la PR no sale aprobada.

## 2. Checks en la PR del bot (punto 4)

El trabajo despachado debe publicar un check sobre el commit de la cabeza de la PR (`gh api repos/{repo}/check-runs` con `GITHUB_TOKEN` y `checks: write`, o `gh api repos/{repo}/statuses/{sha}`), con `success`/`failure` según `steps.<nivel1>.outcome` y `steps.nivel3.outcome`. Decisión de David: si ese check será obligatorio para fusionar (protección de rama).

## 3. `trabajar`: `--max-turns` (`trabajar.yml`, línea ~316)

Subir `80` a `150` cuando la issue es `codigo`, o no marcar el trabajo como fallido si ya hay una PR de la rama (`gh pr list --head <rama>`). Propuesta: ambas.

## 4. «Repo público» del revisor

Pasarle la visibilidad real en el prompt (`gh repo view --json visibility`) o quitar esa frase.
