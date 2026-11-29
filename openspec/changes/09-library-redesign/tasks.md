# Tasks

> Fase 1 aprobada por el owner y ejecutada en la rama `feat/library-redesign`.

## Fase 1

1. [x] Añadir el campo opcional `icon` a `LibraryFolder` con JSON tolerante a mapas antiguos y test de round-trip/legacy
2. [x] Añadir `renameFolder` a `LibraryRepository` y `PrefsLibraryRepository` con validación de nombre no vacío, sin duplicados y no fijo; actualizar fakes de test
3. [x] Crear `lib/features/library/presentation/library_controller.dart` con crear/renombrar/borrar/quitar y validación centralizada; declarar `moveItem` para la fase 2
4. [x] Extraer el mapa `key → MediaItem` del catálogo a un provider auxiliar y quitar la búsqueda de metadatos de `build()`
5. [x] Crear `FolderCard` con mosaico de los 4 últimos títulos, contador, icono/badge y fallback degradado
6. [x] Definir la paleta fija de iconos y las claves estables `library-*` nuevas
7. [x] Sustituir los `FilterChip` por tarjetas, con fijas primero, custom después y tarjeta `+` al final
8. [x] Implementar el layout adaptativo: carrusel horizontal por debajo de 600 px y rejilla adaptable de tarjetas de 180 px por encima
9. [x] Implementar la vista interior de carpeta con migas, back, `PopScope` y rejilla de pósters mixta como la pestaña Series
10. [x] Sustituir el diálogo de crear por crear/renombrar validado y añadir confirmación de borrado con aviso de redistribución
11. [x] Mostrar errores de escritura con `SnackBar` y sustituir `.value` por `AsyncValue.when` con carga mínima y `ErrorView`
12. [x] Tests de widget para crear, renombrar, borrar, validación, contenido mixto, volver atrás y fallos simulados del repositorio
13. [x] Añadir las seis escenas deterministas de biblioteca en `test/screenshots/screenshots_test.dart` con override sembrado
14. [x] Verificar analyze, tests, Demo Mode y que las 12 capturas existentes fuera de la biblioteca siguen idénticas a la línea base de `main`
15. [ ] Comentar en la #49 el resultado de la fase 1 y dejar la fase 2 descrita para retomar

## Fase 2 (diferida)

16. [ ] Mover títulos entre carpetas con `LibraryRepository.move` y selector de destino
17. [ ] Snackbar de deshacer al quitar títulos y al borrar carpetas, con snapshot previo
18. [ ] Skeleton de tarjetas y estados de error diferenciados con reintento
19. [ ] Orden configurable de los títulos dentro de la carpeta
20. [ ] Migrar los textos agrupados a ARB cuando la #45 introduzca i18n
