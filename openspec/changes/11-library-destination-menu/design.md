# 11-library-destination-menu: diseño

## Widget

`LibraryToggleButton` pasa de `OutlinedButton.icon` con toggle directo a un `PopupMenuButton<String>` cuyo hijo conserva el aspecto del botón original mediante un `IgnorePointer` que envuelve el `OutlinedButton.icon`.

El menú ofrece:

- La carpeta por defecto según `LibraryKind` (`Películas` o `Series`).
- Todas las carpetas personalizadas del `LibraryState`.
- Si el título ya está guardado, un separador y «Quitar de Mi lista».

Cada fila muestra un check cuando corresponde a la carpeta actual del título.

## Acciones

- No guardado + carpeta elegida → `repo.add(LibraryItem(...))` con `folderId` elegido y `addedAtMs` actual.
- Guardado + carpeta elegida → `repo.move(key, folderId)`.
- Guardado + quitar → `repo.remove(key)`.
- Después se invalida `libraryStateProvider` para refrescar el contador y la ficha.

No se añaden campos al blob ni se cambia la validación del repositorio.

## Verificación

Tests de widget con un repositorio falso cubren: añadir a carpeta personalizada, mover un título guardado y quitarlo desde el menú. El resto de la suite y las capturas quedan sin cambios.
