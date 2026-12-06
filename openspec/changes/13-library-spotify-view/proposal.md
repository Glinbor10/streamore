# 13-library-spotify-view: propuesta

Issue: #49. Sustituye al enfoque de tarjetas grandes del PR #54 (cerrado) por una biblioteca tipo «Tu biblioteca» de Spotify.

## Qué

Rediseñar la pestaña «Mi lista»: de la fila de chips a una lista densa de carpetas con portada en mosaico, contador y menú propio, y una vista interior de carpeta con orden elegible (incluido el año, para ordenar sagas).

## Alcance

1. **Lista de carpetas:** una fila por carpeta (portada, nombre y solo el contador «N títulos»; el orden no se muestra aquí). La portada es una cuadrícula 2×2 con los 4 primeros títulos según el orden de la carpeta, con huecos oscuros si hay menos de 4 (con 1 título, una sola portada). Películas y Series fijas arriba, las creadas por el usuario debajo con el orden que ya tienen.
2. **Vista lista / rejilla:** lista compacta en móvil y rejilla en Windows, con un botón para alternar. La elección vale mientras la app está abierta.
3. **Botón «+»** en la cabecera: abre directamente el diálogo de nueva carpeta.
4. **Menú «⋯» por carpeta** (también pulsación larga): renombrar, mover arriba/abajo y eliminar. Eliminar pide confirmación y avisa de adónde van los títulos.
5. **Dentro de una carpeta:** cabecera con volver, nombre y contador, y la rejilla de pósters actual.
6. **Orden dentro de la carpeta**, recordado por carpeta:
   - Añadido recientemente (por defecto).
   - Título, de la A a la Z.
   - Año: antiguos primero (sagas).
   - Año: nuevos primero.
7. **Año visible** bajo el título cuando el orden es por año.
8. **Mover un título a otra carpeta** desde la propia carpeta.
9. **Estados:** skeleton al cargar, vacío específico por carpeta, error con reintento y aviso si falla una escritura.
10. Se extrae la lógica de `build()` (generación de IDs, búsqueda de metadatos, escrituras) a un controlador.

## Persistencia

Cambio **aditivo** en el blob `local_library_v1`: un mapa `sorts` de `folderId` a clave de orden. Las claves, los límites (2000 títulos, 100 carpetas) y los campos existentes no cambian. Un blob antiguo sin `sorts` se lee igual y todas las carpetas salen en «Añadido recientemente». Sigue sin guardarse ningún título, URL ni credencial. El año se lee del catálogo al pintar, no se guarda.

## Fuera de alcance

- Cambiar la librería de persistencia (#37) o el esquema más allá de `sorts`.
- Rediseñar catálogo, fichas o reproductor.
- Arrastrar y soltar, carpetas anidadas, portadas con fotos propias.
- Dependencias nuevas, telemetría, M3U, EPG, debrid.
- Cambiar el nombre «Mi lista» (decidido en #49).

## Criterios de éxito

- Con 100 carpetas la lista se recorre sin esfuerzo y cada fila dice cuántos títulos tiene.
- Una carpeta con una saga ordenada por «Año: antiguos primero» se abre siempre en ese orden tras reiniciar la app.
- Borrar una carpeta pide confirmación; quitar un título ofrece deshacer.
- Un blob guardado antes del cambio se carga sin perder carpetas ni títulos (test de migración).
- Misma experiencia en Android y Windows; Demo Mode funciona.
- Las capturas existentes fuera de la biblioteca no cambian; hay capturas nuevas deterministas de la biblioteca.
- `flutter analyze --fatal-infos` y `flutter test` en verde.
