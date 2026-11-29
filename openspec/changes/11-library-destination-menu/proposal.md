# 11-library-destination-menu: propuesta

## Qué

Hacer que el botón «Mi lista» de las fichas de película y serie abra un menú para elegir la carpeta de destino, en vez de guardar directamente en la carpeta por defecto.

## Alcance

1. El botón sigue mostrando «Mi lista» / «En Mi lista» con el mismo icono.
2. Al pulsarlo se abre un menú con la carpeta por defecto del tipo y las carpetas personalizadas.
3. Si el título ya está guardado, el menú marca la carpeta actual y añade «Quitar de Mi lista».
4. Se reutilizan `LibraryRepository.add`, `move` y `remove`; no se toca la persistencia.

## Fuera de alcance

- Cambiar la clave `local_library_v1`, los límites ni el formato JSON.
- Meter títulos en la carpeta del otro tipo (película en Series o serie en Películas).
- Rediseñar las fichas, añadir arrastrar y soltar ni "deshacer".
- Dependencias nuevas, telemetría o guardar URLs de imagen.

## Criterios de éxito

- Un título no guardado se puede añadir directamente a una carpeta personalizada.
- Un título guardado se puede mover entre carpetas o quitar desde el mismo menú.
- Sin cambios en capturas fuera de este botón; `flutter analyze --fatal-infos` y `flutter test` en verde.
