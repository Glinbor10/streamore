# 10-artwork-regression: propuesta

## Qué

Restaurar la carga de portadas, carátulas y logos en cuentas Xtream reales. El usuario.reportó que, tras la oleada 1 de rendimiento (#51), las tarjetas muestran el degradado con el título en lugar de la imagen remota.

## Diagnóstico

La oleada 1 cambió `Artwork` para añadir, además de `memCacheWidth`/`memCacheHeight`, los parámetros `maxWidthDiskCache`/`maxHeightDiskCache` y un `CacheManager` propio. Esos últimos activan la ruta de redimensionado en disco de `flutter_cache_manager`: la imagen descargada se decodifica, se vuelve a codificar como PNG y se guarda con una clave distinta. En los orígenes Xtream del emulador esa ruta Termina en `errorWidget`, que es precisamente el degradado con el título. El dataset demo no tiene URLs de imagen, por lo que el fallo solo se ve con credenciales reales.

## Alcance

1. Mantener el `CacheManager` compartido y su borrado en logout.
2. Mantener el redimensionado en memoria al tamaño renderizado (`memCacheWidth`/`memCacheHeight`).
3. Quitar `maxWidthDiskCache`/`maxHeightDiskCache` para no re-codificar el archivo descargado.
4. Enviar el mismo User-Agent que ya usa el cliente de la API Xtream (`okhttp/4.12.0`) en las peticiones de imagen.
5. Añadir un test de widget que fije los parámetros enviados a `CachedNetworkImage` y conservar las capturas byte-idénticas.

## Fuera de alcance

- Cambiar la clave del blob de biblioteca, límites o datos locales.
- Guardar URLs de imagen, subir fotos o añadir dependencias.
- Rediseñar tarjetas, pantallas de catálogo o reproductor.
- Telemetría, M3U, EPG, debrid o versionado.
- Tocar el PR de biblioteca #54; el fix sale desde `main` en su propia rama.

## Criterios de éxito

- Con una cuenta Xtream real, películas, series y canales vuelven a mostrar su imagen remota.
- Demo Mode sigue mostrando el degradado determinista, porque su JSON no trae imágenes.
- Sin cambios en las capturas existentes, sin dependencias nuevas y sin URLs persistidas.
- `flutter analyze --fatal-infos` y `flutter test` en verde; logout sigue vaciando el mismo caché.
