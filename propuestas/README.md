# propuestas/

Claude no puede escribir en `.github/workflows/` (la app no tiene el permiso
`workflows`, y es a propósito: una PR de Claude no debe poder cambiar sus
propias reglas). Un cambio de un flujo viaja como copia en
`propuestas/workflows/<flujo>.yml`.

**Quien fusiona la PR hace la copia en ese mismo momento:**

1. Fusionar la PR.
2. `cp propuestas/workflows/<flujo>.yml .github/workflows/<flujo>.yml` y commit.
3. Abrir una incidencia `tafona` con la plantilla de la #54 (qué se tocó,
   por qué no pudo ir por el circuito, qué lo habría evitado).

Un flujo en `.github/workflows/` distinto de su copia en `propuestas/` es
señal de que falta el paso 2.
