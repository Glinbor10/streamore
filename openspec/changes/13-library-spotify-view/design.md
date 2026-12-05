# 13-library-spotify-view: diseño

## Pantallas

### Móvil (< 600 px): lista

```
┌──────────────────────────────┐
│ Mi lista                  ⊞  + │   ⊞ alterna; + abre «Nueva carpeta»
│ 14 títulos · 5 carpetas        │
├──────────────────────────────┤
│ ┌──┬──┐  Películas            │
│ │▒▒│▒▒│  8 títulos         ⋯  │
│ ├──┼──┤                       │
│ │▒▒│▒▒│                       │
│ └──┴──┘                       │
│ ┌──┬──┐  Series               │
│ │▒▒│▒▒│  4 títulos         ⋯  │
│ └──┴──┘                       │
│ ┌──┬──┐  Saga Harry Potter    │
│ │▒▒│▒▒│  8 títulos          ⋯  │
│ └──┴──┘                       │
└──────────────────────────────┘
```

- Fila: mosaico 64×64 con esquinas de 8 px, nombre en `titleMedium` y línea secundaria en gris solo con el contador (el orden no se muestra fuera de la carpeta).
- Las dos fijas llevan un pequeño icono de pin y no tienen «Eliminar».
- Portada: 2×2 con los 4 primeros títulos según el orden de la carpeta; con 2 o 3, los huecos son cuadros oscuros; con 1 título, una sola portada. Carpeta vacía: icono de carpeta sobre `surfaceHigh`.

### Windows (≥ 600 px): rejilla

Tarjetas cuadradas con mosaico grande, nombre y contador debajo; hover con elevación y botón «⋯» visible. Mismo menú que en móvil.

### Dentro de una carpeta

```
┌──────────────────────────────┐
│ ←  Saga Harry Potter     ⇅  ⋯ │   ⇅ abre el selector de orden
│ 8 títulos                      │
├──────────────────────────────┤
│ [póster][póster][póster]       │
│  2001     2002     2004        │   año visible con orden por año
│ [póster][póster]…              │
└──────────────────────────────┘
```

- Selector de orden: menú inferior con las 4 opciones y la actual marcada.
- Pulsación larga o «⋯» en un póster: mover a carpeta…, quitar de Mi lista (con deshacer).
- Botón físico de atrás en Android y `PopScope` vuelven a la lista.

## Orden

| Clave guardada | Etiqueta | Regla |
|---|---|---|
| `recent` | Añadido recientemente | `addedAtMs` descendente (hoy) |
| `title` | Título, de la A a la Z | comparación sin mayúsculas ni acentos |
| `yearAsc` | Año: antiguos primero | año ascendente; sin año al final; desempate por título |
| `yearDesc` | Año: nuevos primero | año descendente; sin año al final; desempate por título |

Se reutiliza `_yearNumber` de `catalog_query.dart` (extrae `2024` de `2023-2024`). Hoy `sortEntriesByYear` solo ordena de nuevo a viejo, así que se generaliza con un parámetro de sentido. El año sale de `Movie.year` / `Series.year` del catálogo; si el catálogo aún no cargó, los títulos sin metadatos se omiten como ahora.

## Datos

```json
{
  "folders": [{ "id": "custom-123", "name": "Saga Harry Potter" }],
  "items":   [{ "key": "movie:42", "kind": "movie", "id": 42, "folderId": "custom-123", "addedAtMs": 1700000000000 }],
  "sorts":   { "custom-123": "yearAsc", "movies": "title" }
}
```

- `sorts` es opcional. Claves desconocidas o valores inválidos se ignoran y vuelven a `recent`.
- Aplica también a Películas y Series, que no están en `folders`.
- Al borrar una carpeta se borra su entrada de `sorts`.
- Misma clave `local_library_v1`, mismos límites. Ningún campo existente cambia.

## Arquitectura

- `features/library/domain`: enum `LibrarySort` con `fromKey`/`key`, y `LibraryState.inFolder(folderId, sort)`. `LibraryRepository` gana `setSort(folderId, sort)` y `sortOf(folderId)`.
- `features/library/data`: `PrefsLibraryRepository` lee y escribe `sorts`.
- `app/library_controller.dart` (Riverpod `AsyncNotifier`): crear, renombrar, reordenar, borrar, mover, quitar, deshacer y cambiar orden. Genera los IDs y devuelve errores tipados que la vista convierte en avisos. Sustituye a `.value` y a las escrituras de `build()`.
- `app/library_screen.dart` se parte en `library_folders_view.dart` (lista/rejilla) y `library_folder_view.dart` (interior). Sin imports nuevos entre capas: respeta `test/architecture/layers_test.dart`.

## Estilo

Tema oscuro azul/cian, sin rojo salvo el badge LIVE (rojo tampoco para «Eliminar»: usa el color de error del tema solo en el botón de confirmación). Radios y espaciado de los widgets compartidos de `lib/shared`. Textos en español, listos para #45.

## Decisiones

- **Lista y no tarjetas grandes:** con hasta 100 carpetas una lista de filas se recorre mejor que un carrusel (el PR #54 se cerró por esto).
- **Orden guardado por carpeta:** una saga se ordena una vez. Cuesta un campo opcional en el blob, sin migración destructiva.
- **Vista lista/rejilla no persistente:** es una preferencia de sesión; guardarla pediría otro campo y no aporta tanto.
- **Año no guardado:** evita guardar metadatos del proveedor.
