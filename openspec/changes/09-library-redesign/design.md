# 09-library-redesign: diseño

## Vocabulario y navegación

- `lib/app/shell.dart`: se conserva el label `Mi lista` en la NavigationBar/NavigationRail para no romper las claves `nav-library` ni los tests actuales.
- La cabecera de `library_screen.dart` pasa a `Mi biblioteca` con un resumen `N carpetas · M títulos` y la acción `library-new-folder`.
- La vista interior es un estado local dentro de la misma pantalla, no una ruta GoRouter nueva: `_activeFolderId` (antes `_folderId`) decide entre la vista de tarjetas y la vista de contenido. La cabecera interior lleva back + migas `Mi lista / <nombre>`. En Android se usa `PopScope` para que el botón físico vuelva a la vista de tarjetas.

## Modelo y persistencia

- `LibraryFolder` gana un campo opcional `String? icon` con clave estable de paleta (por ejemplo `star`, `heart`, `bolt`, `book`, `travel`, `music`). `toJson()` solo lo emite cuando no es null; `fromJson()` acepta mapas antiguos sin esa clave y devuelve `icon == null`. No hay cambio de clave del blob, de Versión ni de límites.
- `LibraryRepository` gana `Future<void> renameFolder(String id, String name)`. `PrefsLibraryRepository` lo implementa validando `id` no fijo, nombre no vacío tras `trim()` y sin colisión case-insensitive con otra carpeta. `createFolder` aplica las mismas reglas y respeta el tope de 100 carpetas.
- `deleteFolder` mantiene su comportamiento actual: los títulos vuelven a `LibraryFolder.defaultId(kind)`. La UI lo explica antes de borrar. No se introduce undo en la fase 1.
- `move` ya existe y admite cualquier `folderId` existente, así que una carpeta custom puede mezclar `movie` y `series` sin cambios de dominio. Las carpetas fijas siguen siendo el destino por defecto de su tipo, pero no se añade una restricción nueva que impida mover un título a otra carpeta.

## Controller

Nuevo `lib/features/library/presentation/library_controller.dart` con un `Notifier` de Riverpod que expone:

- `createFolder(String name, String? icon)` → genera `custom-<microsegundos>` y devuelve el `id` creado.
- `renameFolder(String id, String name)`, `deleteFolder(String id)`, `removeItem(String key)`.
- `moveItem(String key, String folderId)` queda declarado para la fase 2.

Todas las escrituras pasan por `ref.read(libraryRepositoryProvider)` e invalidan `libraryStateProvider`. La validación de nombre y la generación de IDs dejan de vivir en `build()`. Los fallos se devuelven al widget (por valor o excepción controlada) para mostrar un `SnackBar`; no se ignoran como hasta ahora.

## Tarjetas de carpeta

Nuevo widget `FolderCard` en `lib/features/library/presentation/` con:

- 4 celdas en mosaico 2×2 con las portadas de los 4 títulos más recientes de la carpeta, ordenados por `addedAtMs` descendente. Las portadas se resuelven desde el catálogo demo mediante el mismo mapa `key → MediaItem` que ya construye la pantalla; ese mapa se extrae a un provider auxiliar para no hacerlo en `build()`.
- Si faltan celdas, se rellena con el degradado determinista de `Artwork`. Si la carpeta está vacía, se muestra el icono elegido a tamaño grande.
- Badge con el contador de títulos y, cuando hay collage, un badge pequeño con el icono elegido.
- Las tarjetas fijas van primero en orden `Películas`, `Series`; después las custom por orden de creación; al final una tarjeta `+` con `Key('library-new-folder')`.
- Se conservan las claves `library-folder-<id>` existentes y se añaden `library-folder-rename-<id>` y `library-folder-delete-<id>`.

No se guarda ninguna URL nueva: el mosaico solo lee metadatos que el catálogo ya tiene en memoria.

## Vista interior de carpeta

- Misma rejilla que la pestaña Series: `posterGridDelegate` y `PosterCard`, sin añadir búsqueda ni chips de categoría en esta fase.
- Cada tarjeta mantiene el botón `library-remove-<key>` y abre el detalle de película/serie con `openItem()`.
- Estado vacío específico: «Esta carpeta está vacía. Guarda títulos desde el catálogo o muévelos aquí.»
- La navegación atrás (AppBar y botón físico) vuelve a la vista de tarjetas sin recargar la biblioteca.

## Layout adaptativo

`LayoutBuilder` con el breakpoint existente `isWide` (600 px):

- Wide: rejilla fluida de tarjetas de ~180 px de ancho (varias columnas según el ancho disponible).
- Narrow: `ListView` horizontal con `scrollDirection: Axis.horizontal`, `PageScrollPhysics` y tarjetas de ~150 px; una sola fila para que el resto de la pantalla no se desplace.

En ambos casos el contenido de la carpeta activa empieza justo debajo de las tarjetas.

## Diálogos y errores

- Crear/renombrar comparten un `AlertDialog` con `Key('library-folder-name')` y `Key('library-folder-save')`, validación en vivo y texto de error claro.
- Borrar usa un diálogo de confirmación que nombra la carpeta y dice explícitamente que sus títulos volverán a Películas o Series según su tipo.
- Los fallos de escritura muestran un `SnackBar` y no cambian la UI como si la operación hubiera tenido éxito.
- Se sustituye `ref.watch(...).value` por `AsyncValue.when` con un indicador mínimo y `ErrorView(onRetry: ...)`. El skeleton completo y los estados diferenciados por carpeta quedan para la fase 2.

## Textos e i18n

Los textos nuevos se agrupan en constantes privadas al final de cada archivo (`Mi biblioteca`, `Nueva carpeta`, `Renombrar`, `Borrar carpeta`, mensajes de validación y confirmación). Las claves de widgets no cambian. La #45 podrá migrar esas constantes a `app_es.arb`/`app_en.arb` sin tocar la lógica.

## Riesgos y mitigaciones

- Añadir `icon` al JSON: mitigado con lectura tolerante de mapas antiguos y test de round-trip/legacy.
- Cambiar la vista de chips por tarjetas puede romper claves usadas por tests: se conservan las claves antiguas y se añaden otras nuevas.
- El mosaico depende de que el catálogo demo tenga metadatos para cada `LibraryItem`: si falta, se cae al degradado igual que `Artwork` hace hoy.
- `PopScope` en rutas anidadas podría interferir con el shell: se limita al estado «dentro de carpeta» y se desactiva al volver.

## Fase 2 (no implementada aquí)

`move` con selector de carpeta destino, deshacer con snapshot previo al borrado, skeleton y orden configurable. Queda descrita en `specs/` y `tasks.md` para no reabrir el diseño cuando se retome.
