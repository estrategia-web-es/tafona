# Decisiones de Tafona

Lo que se decidió, cuándo y por qué. Cada línea es una regla que el código ya
aplica o que está pendiente de aplicar (y entonces lo dice). Quien cambie una
decisión, la cambia aquí con la fecha y el motivo; no se borra la vieja, se
tacha y se dice qué la sustituye.

## 26-11-2026 (David, en la sesión que montó Tafona)

| Decisión | Por qué | Dónde se aplica |
|---|---|---|
| Juan y David **dan el OK**; desarrolla el proceso | Ellos deciden; la IA hace | todo |
| **Empezar son dos pasos:** escribir la issue y poner la etiqueta `claude` | «Me gusta que haya que hacer alguna acción para que empiece» | `trabajar.yml` (abrir una issue no arranca nada) |
| **Contestar es decidir:** si quien está asignado comenta en algo con `decide`, Tafona lo retoma sin `@claude` | Antes había que saber la palabra mágica | `trabajar.yml`, tarea «retomar» |
| Las preguntas, **en un solo sitio:** la PR | David contestó en las issues y las preguntas estaban en las PR | reglas fijas de `trabajar.yml` |
| Una PR dice **siempre «Refs #n»**, nunca «Closes» | «Closes #5» cerró la issue al fusionar y pasó a Verificado sin que nadie lo comprobara | reglas fijas; la revisora lo corrige |
| **Un fallo se convierte en issue**, sin `claude` | «Estaría bien que ante un fallo hubiera creado la issue y después solo es asignársela» | reglas de `trabajar.yml` y `revisar.yml` |
| ~~La revisora en **modo sombra**: veredicto, no aprueba ni fusiona~~ | Primero datos: comparar su veredicto con lo que decide David. **Sustituida el 20-12-2026** (ver abajo) | `revisar.yml` |
| Quién decide: **David** datos de cliente, textos al público, lo legal, lo que cuesta; **Juan** lo técnico del plugin y del tema; si no está claro, los dos | — | `revisar.yml` |
| **`gettext` solo donde hay i18n:** el trabajo lo instala únicamente si el repo tiene `tools/i18n.mjs` | La máquina no trae `xgettext` y `node tools/i18n.mjs` del plugin fallaba con `spawnSync xgettext ENOENT`; en los demás repos serían segundos perdidos | `trabajar.yml` (#83) |
| El tablero, con **piezas de GitHub**: flujos integrados del proyecto y `actions/add-to-project` | «Tendríamos que buscar algo que ya estuviera implementado» (la sincronización casera de cada 2 h se apagó) | `trabajar.yml`, `revisar.yml`, reglas del tablero |
| **Fusionar acumula; la release publica**, en todos los proyectos | Un PR no tiene que desplegar | pendiente: [publicar.md](publicar.md) |
| Desplegar una web es **copiar su tema hijo**; el contenido va como **migraciones** dentro del tema hijo, y las ejecuta el **plugin** | Un commit: si es contenido, una migración; si es código, código | pendiente: [migraciones.md](migraciones.md), tafona#2, plugin#18 |
| La auditoría, las **tareas nocturnas** y las personas son **fuentes**: abren issues, nunca PR | Encajar las piezas nuevas sin tocar el motor | pendiente: [fuentes.md](fuentes.md) |
| Tafona será **pública** y vivirá en `estrategia-web-es`, como motor para otras organizaciones | Copiarla por organización repite los arreglos N veces | pendiente: PENDIENTES.md §8 |
| Copilot de GitHub como alternativa: **aparcado** | Probarlo con datos (la misma issue a los dos) cuando el ciclo funcione | — |

## 4-12-2026 (David, #54)

| Decisión | Por qué | Dónde se aplica |
|---|---|---|
| **Copiar `propuestas/workflows/` a `.github/workflows/` es un paso fijo**: lo hace quien fusiona la PR original, justo después, en una PR propia (`Refs` a la original) que se fusiona sin pasar por la revisora; se comprueba con `diff` vacío. **No abre incidencia.** No se da el permiso `workflows` a la app | Con ese permiso, la IA podría cambiar sus propias reglas. Sin la copia, el cambio está fusionado pero no hace nada (#48 → #55) | [propuestas/README.md](../propuestas/README.md) |

## 7-12-2026 (David, #78; aplicada el 20-12-2026)

| Decisión | Por qué | Dónde se aplica |
|---|---|---|
| **Las PR que la revisora clasifica RUTINA se fusionan solas.** Se acaba el modo sombra. DECIDE no se toca | Datos del 25-11 al 7-12 (106 PR con veredicto en los 7 repos): 17 RUTINA y las 17 se fusionaron sin corrección (la única que cambió, #43, la pasó a DECIDE la propia revisora). De 53 PR de Claude DECIDE, 26 hubo que rectificarlas | paso «Fusionar las RUTINA» de `revisar.yml` |

**Cómo funciona.** Lo hace un paso del flujo, determinista, después del de Claude
(Claude no fusiona). Ejecuta `gh pr merge --merge` solo si se cumplen TODAS:

1. tiene la etiqueta `rutina` y no `decide`;
2. el veredicto es sobre el commit actual: el `head` es el que había al empezar la revisión (y `--match-head-commit` lo exige en la propia fusión);
3. los demás checks están en verde (ninguno en rojo ni pendiente);
4. no es borrador y no tiene conflictos.

Si falta una, no fusiona y deja un comentario de una línea diciendo cuál (si es
DECIDE, calla: ya tiene su pregunta). Las que se fusionan así llevan la etiqueta
`auto`, para contarlas. Usa el token de la App (`contents: write`); sin los
secretos de la App, el paso no corre.

**La release no cambia:** sigue siendo manual. Fusionar solo acumula en la rama
principal; lo que llega a producción pasa por el OK de David ([publicar.md](publicar.md)).

**Criterio para volver atrás.** A las dos semanas de fusionar este cambio
(3-1-2027) se cuentan las PR `auto` que hubo que corregir después de fusionar
(un arreglo, una reversión, una issue que la cite). Si es **más de una**, se
vuelve al modo sombra. Lo vigila David.

## 20-12-2026 (David)

| Decisión | Por qué | Dónde se aplica |
|---|---|---|
| **Las PR que abre una sesión de Claude desde el PC** (con la cuenta de David) pasan por la revisora como todas, pero **las fusiona la propia sesión** si David le dio el OK a ESE cambio en la conversación, sean RUTINA o DECIDE. Si la revisora dice FALLA o señala algo que David no vio al dar el OK, se le cuenta antes de fusionar. La release sigue siendo su OK aparte | De 154 PR fusionadas entre el 20-11 y el 20-12-2026, 82 eran de sesiones desde el PC: pedir en GitHub el OK ya dado en la conversación era repetirlo | sesiones locales de Claude |
| **Las DECIDE que abre Claude en GitHub las decide una persona**, siempre | «Si al final hubo que corregirlas, es que está bien decidido»: la mitad se rectificaron | `revisar.yml` |
| **Las RUTINA de Claude en GitHub se fusionan solas**: #78, ya no espera a la #69; el detalle, en la sección del 7-12-2026 de arriba | 30 PR RUTINA al mes sin una sola corrección | paso «Fusionar las RUTINA» de `revisar.yml` |

## 27-11-2026 (David)

| Decisión | Por qué | Dónde se aplica |
|---|---|---|
| Tablero: *Aplicado* pasa a **Fusionado** y nace **Publicado** | Con releases, fusionado no es publicado | el tablero ([publicar](publicar.md#el-tablero-con-releases-hecho-el-27-11-2026-con-ok-de-david)) |
| **Tocar a mano es una incidencia:** cada cambio que hace una persona o Claude desde un PC (mover una tarjeta, reponer una etiqueta, editar una PR) se abre como issue `tafona` | «Quiere decir que algo no ha funcionado» | tafona#14 a #18 fueron las primeras |
| **El trabajo lo hace Claude en GitHub**, lanzado con la etiqueta `claude`, no una sesión local | «Si puede ser que las ejecute Claude desde GitHub» | todo |
| **La release mueve a Publicado** y pone la etiqueta `publicado` (antes `aplicado`), que lanza la verificación | A mano se olvida; al fusionar era mentira | `publicado.yml`, llamado al final de cada flujo de publicar |
