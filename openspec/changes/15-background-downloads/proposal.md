# 15-background-downloads: propuesta

## Qué

Que una descarga siga en marcha al salir de la app en Android, con una notificación de progreso (#86).

## Alcance

1. Android: servicio en primer plano mientras haya una descarga activa o en cola.
2. Notificación con el título, el porcentaje y un botón «Cancelar»; al tocarla se abre la app.
3. Permiso de notificaciones (Android 13+) al iniciar la primera descarga; si se rechaza, la descarga sigue sin notificación.
4. Windows sin cambios.

## Fuera de alcance

- Reanudar a medias tras reiniciar el móvil, solo wifi, elegir calidad, temporadas enteras.

## Criterios de éxito

- Salir de la app o bloquear la pantalla no corta la descarga.
- Cancelar desde la notificación detiene la descarga y borra el parcial.
- Ninguna URL en la notificación ni en logs.
- `flutter analyze --fatal-infos` y `flutter test` en verde.
