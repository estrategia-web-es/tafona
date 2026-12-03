# Cambios a `.github/workflows/revisar.yml` (tafona#46)

No los puede escribir la App (no toca `.github/workflows/`). Aplicar a mano
tras copiar `pruebas.yml` a `.github/workflows/`.

En el prompt, punto 1, sustituir el último guion («Las PRUEBAS DE NIVEL 1: …»)
por:

```
- Las PRUEBAS DE NIVEL 1: el check «pruebas» de la PR (gh pr checks <n>; lo ejecuta un trabajo sin secretos, en Linux; tú NO ejecutas nada de la PR). Si está en ROJO, si no existe porque el proyecto aún no lo tiene, o si sigue pendiente, la PR NO puede salir aprobada ni como RUTINA: el veredicto lo dice y cita el check. Además lee .tafona/nivel1.md con Read: es el resumen del trabajo interno «pruebas» de este flujo; si dice que no hay resultado, dilo.
```

La verificación (la etapa que da el cambio por bueno en la web real) debe
leer el mismo check con `gh pr checks` de la PR fusionada y no ejecutar
`node tests/…`.

Más adelante, el trabajo interno «pruebas» de `revisar.yml` puede retirarse
y el resumen salir del check; hoy se deja para no cambiar dos cosas a la vez.
