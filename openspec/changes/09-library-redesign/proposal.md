# 09-library-redesign: propuesta

## Qué

Rediseñar la pantalla local «Mi lista» para que las carpetas se entiendan de un vistazo: tarjetas grandes con portada en mosaico, contador y acciones seguras; al pulsar una carpeta se abre una vista interior con **todos** sus títulos, mezclando películas y series. El modelo de datos local y su formato de persistencia no cambian.

## Decisiones del owner (entrada a este diseño)

- Las tarjetas son solo la entrada: al pulsarlas se abre una vista tipo pestaña Series con el contenido de la carpeta.
- La portada es un mosaico de los **4 últimos títulos añadidos** a esa carpeta, sin importar si son películas o series.
- Una carpeta personalizada puede contener películas **y** series a la vez (ej. «Marvel»).
- Para la portada se usa el collage automático; cuando no hay títulos o el usuario quiere distinguirla, se elige un icono de una paleta fija. No se suben fotos ni se guardan URLs.
- La barra de navegación sigue diciendo «Mi lista»; la cabecera de la pantalla dice «Mi biblioteca».
- Se hace por fases: primero el rediseño visual y crear/renombrar/borrar; mover, deshacer y estados avanzados después.
- Layout adaptativo: rejilla fluida en ambas plataformas, con tarjetas de ~180 px en Windows (≥600 px) y 2 columnas que bajan a la fila siguiente en móvil (<600 px).

## Alcance

### Fase 1 (este cambio)

1. Tarjetas grandes para `Películas`, `Series` y carpetas creadas, con contador, mosaico de hasta 4 portadas e icono opcional.
2. Entrar en una carpeta muestra su contenido en una rejilla de pósters igual a la de la pestaña Series, con películas y series mezcladas.
3. Crear, renombrar y borrar carpeta, con validación y confirmación; borrar avisa de que los títulos vuelven a su carpeta por defecto.
4. Lógica de escrituras y generación de IDs extraída de la vista a un controller; errores de escritura visibles.
5. Adaptación móvil/Windows con el breakpoint existente de 600 px y navegación atrás en Android.
6. Capturas deterministas nuevas de la biblioteca y tests de widget/repositorio.

### Fase 2 (diferida dentro de la misma issue)

- Mover títulos entre carpetas reutilizando `LibraryRepository.move`.
- Snackbar de deshacer al quitar títulos y al borrar carpetas.
- Skeleton, error diferenciado con reintento y orden por fecha/título dentro de la carpeta.

## Fuera de alcance

- Cambiar la clave del blob (`local_library_v1`), los límites (2000 títulos / 100 carpetas) ni el conjunto de identificadores locales guardados.
- Añadir dependencias, subir imágenes del dispositivo, guardar URLs de portada ni meter `image_picker`.
- Rediseñar catálogo, detalle, reproductor, releases ni versionado.
- Telemetría, analytics, M3U, EPG, debrid o publicación en tiendas.
- Abrir la infraestructura de i18n de la #45: los textos nuevos quedan como constantes agrupadas, listas para migrar a ARB.

## Criterios de éxito

- La pestaña sigue siendo «Mi lista», la cabecera «Mi biblioteca» y la vista interior muestra Migas de pan «Mi lista / <carpeta>».
- El mosaico usa los 4 últimos títulos por `addedAtMs` descendente; si hay menos, rellena con el degradado existente; si no hay ninguno, muestra el icono elegido.
- Una carpeta custom admite títulos de ambos `LibraryKind`; ninguna acción fuerza a separarlos.
- Crear/renombrar valida nombre no vacío y sin duplicados; borrar pide confirmación y explica la redistribución.
- Sin cambios en las capturas existentes fuera de la biblioteca y con Demo Mode funcional.
- `flutter analyze --fatal-infos` y `flutter test` en verde.
