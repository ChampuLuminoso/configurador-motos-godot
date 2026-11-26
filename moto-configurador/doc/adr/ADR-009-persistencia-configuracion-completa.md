# ADR-009: Ampliar la persistencia a toda la configuración (Laboratorio 15)

* **Estado:** Aprobado
* **Fecha:** 26/11/2026
* **Autor:** Jorge Eliecer Montes Rodríguez

## Contexto

ADR-004 (Laboratorio 7) ya agregó persistencia con `FileAccess` + `JSON`
a `user://save_data.json`, pero solo para `coupons`. La Guía 15 pide
guardar el estado del juego en "ciertos puntos específicos", usando el
mismo tipo de mecanismo (`FileAccess`/`store_var`/`get_var` en el
ejemplo de la guía). Ese requisito ya estaba cubierto en lo técnico
desde el Laboratorio 7, pero el resto de la configuración (color,
accesorios activos, rines elegidos) seguía viviendo solo en memoria y
se perdía al cerrar el proyecto.

A diferencia del ejemplo de la guía (un personaje controlado por
teclado, con guardado atado a una tecla en `_physics_process`), este
proyecto es un configurador manejado con el mouse sin un bucle de juego
por frame. No tiene sentido forzar un atajo de teclado para guardar.

## Decisión

Se renombran `save_coupons()`/`load_coupons()` a `save_estado()`/
`load_estado()` en `global_manager.gd`, y se extiende el mismo archivo
(`user://save_data.json`, misma ruta de ADR-004) para incluir también
`color_actual`, `accesorios_activos` y `moto_rines` dentro de una clave
`"configuracion"`, junto a la clave `"coupons"` ya existente.

Los "ciertos puntos específicos" donde se guarda pasan a ser cada vez
que el jugador cambia algo relevante: `_on_color_selected`,
`_on_accessory_toggled`, `_on_rim_selected`, `_on_coupon_obtained` y
`remove_coupon` llaman a `save_estado()` al final. No se agrega ningún
botón ni atajo de teclado nuevo para guardar manualmente; el guardado
automático en cada cambio ya cumple el objetivo de no perder progreso,
sin añadir una interacción que no tiene equivalente natural en un
configurador de mouse.

La carga (`load_estado()`) sigue ocurriendo una sola vez en `_ready()`,
antes de cualquier otra lógica del Autoload. Tras restaurar
`accesorios_activos` y `moto_rines`, se recalculan `precio_total` y
`moto_rines_total` llamando a los mismos métodos que ya se usan cuando
el jugador cambia algo en vivo (`_recalcular_total()`,
`_recalcular_rines_total()`), en vez de guardar esos totales
directamente: así no queda un precio desactualizado si el catálogo de
precios cambia entre una partida y otra.

## Consecuencias

### Positivas
- El jugador recupera la moto completa (color, accesorios, rines y
  cupones) al reabrir el proyecto, no solo sus cupones.
- Un solo archivo y un solo par de funciones para toda la persistencia,
  en vez de duplicar la lógica de `FileAccess`/`JSON` por cada dato.
- Compatible con partidas guardadas por la versión anterior (Laboratorio
  7): si el JSON no trae la clave `"configuracion"`, simplemente se
  ignora esa parte y se cargan los cupones igual que antes.

### Negativas / Costos
- `save_estado()` se llama más seguido (en cada cambio de configuración,
  no solo al ganar/usar un cupón). Para un archivo JSON pequeño como
  este, el costo es insignificante.
- El archivo sigue sin cifrar, igual que se aceptó en ADR-004.
