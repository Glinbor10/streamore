# 10-artwork-regression: diseño

## Cambio en `Artwork`

`Artwork` sigue envolviendo `CachedNetworkImage` en un `LayoutBuilder`:

- Con constraints acotadas calcula `ancho = min(maxWidth * devicePixelRatio, 1024)` y `alto = min(maxHeight * devicePixelRatio, 1024)` y los pasa solo como `memCacheWidth`/`memCacheHeight`.
- Sin constraints acotadas no pasa ningún parámetro de tamaño, igual que antes de la oleada 1.
- El `cacheManager` compartido `artworkCacheManager` se mantiene; `imageCacheClearerProvider` sigue vaciándolo en logout.
- Se añade `httpHeaders: {'User-Agent': xtreamUserAgent}` para alinear las peticiones de imagen con el cliente de la API Xtream.
- Se eliminan `maxWidthDiskCache`/`maxHeightDiskCache`: el archivo descargado se guarda tal cual y Flutter solo limita el tamaño de decodificación.

## Por qué no re-codificar en disco

`maxWidthDiskCache`/`maxHeightDiskCache` hacen que `flutter_cache_manager` use `getImageFile`, que decodifica el archivo, lo re-codifica como PNG y lo guarda bajo una clave `resized_w..._h..._...`. Esa ruta añade trabajo de decodificación/codificación y una segunda entrada por imagen; en el emulador con Xtream real acaba invocando `errorWidget`. Quitarla restaura el comportamiento previo a #51 sin perder el ahorro de memoria en pantalla.

## Persistencia y dependencias

No se toca `local_library_v1`, no se guardan URLs de imagen, no se suben fotos y no se añaden paquetes. `xtreamUserAgent` ya existe en `lib/shared/user_agent_client.dart`.

## Verificación

- Test de widget: con una caja 140×210 y DPR 2, `CachedNetworkImage` recibe 280/420 en memoria, `null` en disco, el gestor compartido y el User-Agent de Xtream.
- Test de widget: sin constraints acotadas, los tamaños en memoria siguen sin pasarse.
- `flutter analyze --fatal-infos` y `flutter test` en verde.
- Capturas generadas desde esta rama comparadas byte a byte con la línea base de `main`: sin diferencias.
