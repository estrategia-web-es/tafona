# propuestas/

Claude no puede escribir en `.github/workflows/` (la app no tiene el permiso
`workflows`, y es a propósito: así la IA no puede cambiar sus propias reglas).
Un cambio de un flujo viaja como copia en `propuestas/workflows/<flujo>.yml`.
Copiarla a `.github/workflows/` es un **paso fijo** del proceso (decisión de
David, 4-12-2026).

## Cuándo

Una PR que trae ficheros en `propuestas/workflows/`.

## Quién y cuándo

Quien fusiona esa PR, justo después de fusionarla:

1. Copia el fichero tal cual:
   `cp propuestas/workflows/<x>.yml .github/workflows/<x>.yml`.
2. Abre una **PR propia** con esa copia, con `Refs #<PR original>`.
3. Esa PR se fusiona **sin pasar por la revisora**: la revisora no puede ver
   `.github/workflows/`, y el contenido ya lo revisó en la PR original.

## La comprobación

Después de copiar, esto debe salir vacío:

```
diff propuestas/workflows/<x>.yml .github/workflows/<x>.yml
```

## La trampa

Si no se copia, el cambio está «fusionado» pero no hace nada. Pasó con la #48
(`verificar` seguía intentando `node tests/…`) hasta que se copió en la #55.

## Esto NO abre incidencia

Una incidencia es otra cosa: un cambio a mano que debería haber ido por el
circuito. Copiar desde `propuestas/` **es** el circuito.
