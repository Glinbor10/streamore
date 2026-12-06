# 14-offline-downloads: diseño

## Capas

Nueva feature `lib/features/downloads/{domain,data}`; la interfaz que une features vive en `lib/app` (como Mi lista).

- `domain`: `DownloadItem` (estado, bytes, ruta; sin URL), `DownloadRepository` (metadatos), `DownloadEngine` (baja una URL a un fichero y avisa del progreso) y `DownloadManager` (cola de una sola descarga, cancelar, borrar, reintentar). Dart puro, sin Flutter.
- `data`: `HttpDownloadEngine` (`package:http`, flujo a fichero), `PrefsDownloadRepository` (JSON en preferencias, como el progreso) y la carpeta de descargas (`path_provider`, directorio de soporte de la app, privado).
- `app`: proveedores, botón de descarga, pantalla Descargas y la limpieza al cerrar sesión.

## Decisiones

- **Una descarga a la vez.** El proveedor IPTV limita las conexiones simultáneas y ver un vídeo ya usa una.
- **La URL no se guarda.** Se pide al catálogo en el momento de descargar y solo se persisten título, ids, tamaño y nombre de fichero.
- **Interrumpida = fallida.** Al arrancar, lo que estaba en descarga pasa a fallido; el usuario reintenta. No se reanuda a medias en esta versión.
- **Descarga parcial.** Se escribe en `<clave>.part` y se renombra al terminar, así un fichero a medias nunca se reproduce.
- **Reproducción.** `movieTarget`/`episodeTarget` reciben la ruta local si existe; media_kit abre rutas de fichero.
- **Cerrar sesión.** `signOut` cancela la descarga activa y borra carpeta y metadatos; fallar ahí no bloquea el cierre (las credenciales ya se han ido).
