# 14-offline-downloads: propuesta

## Qué

Descargar una película o un episodio del catálogo del proveedor para verlo sin conexión (#84).

## Alcance

1. Botón «Descargar» en la ficha de la película, en cada episodio y en el reproductor.
2. Carpeta «Descargas» dentro de Mi lista (no una pestaña) con progreso, cancelar, reintentar y borrar.
3. Una sola descarga activa; el resto en cola.
4. Si un elemento está descargado, «Reproducir» usa el fichero local.
5. Cerrar sesión borra ficheros y metadatos.

## Fuera de alcance

- Descargas con la app cerrada, reanudar a medias, solo wifi, elegir calidad, temporadas enteras y directos.

## Criterios de éxito

- Se descarga y se reproduce sin red una película y un episodio.
- Ninguna URL se guarda ni se registra.
- `flutter analyze --fatal-infos` y `flutter test` en verde.
