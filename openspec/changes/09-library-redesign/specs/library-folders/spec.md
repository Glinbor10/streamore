# Especificación: tarjetas de carpeta y vista interior

## ADDED Requirements

### Requisito: La biblioteca muestra tarjetas grandes en lugar de chips

Cuando se abre la pestaña «Mi lista», la pantalla muestra tarjetas grandes para `Películas`, `Series`, las carpetas creadas por el usuario y una tarjeta `+` para crear otra. Cada tarjeta muestra el nombre, el número de títulos de esa carpeta y una portada en mosaico.

#### Scenario: Mosaico con los cuatro últimos títulos

- **GIVEN** una carpeta con 6 títulos mezclados, ordenados por `addedAtMs`
- **WHEN** se muestra su tarjeta
- **THEN** el mosaico contiene exactamente las portadas de los 4 títulos más recientes
- **AND** el contador muestra 6
- **AND** no se guarda ninguna URL nueva para construir el mosaico

#### Scenario: Carpeta vacía con icono elegido

- **GIVEN** una carpeta custom vacía con `icon = 'star'`
- **WHEN** se muestra su tarjeta
- **THEN** se muestra un icono `star` grande y el contador 0
- **AND** no se muestra ninguna celda de mosaico vacía con borde roto

#### Scenario: Icono sobre el mosaico

- **GIVEN** una carpeta con títulos y un icono elegido
- **WHEN** se muestra su tarjeta
- **THEN** el mosaico ocupa el fondo y el icono aparece como badge pequeño

#### Scenario: Orden de las tarjetas

- **GIVEN** dos carpetas fijas y tres custom
- **WHEN** se muestra la lista de tarjetas
- **THEN** aparecen primero `Películas` y `Series`, después las custom y al final la tarjeta `+`
- **AND** las carpetas fijas no ofrecen acciones de renombrar ni borrar

### Requisito: Al pulsar una carpeta se abre su contenido

#### Scenario: Contenido mixto

- **GIVEN** una carpeta «Marvel» con 2 películas y 3 series
- **WHEN** se pulsa su tarjeta
- **THEN** se muestra una rejilla de pósters con los 5 títulos
- **AND** cada póster indica si es película o serie
- **AND** la cabecera muestra las migas «Mi lista / Marvel» y un botón de volver

#### Scenario: Volver desde la vista interior

- **GIVEN** la vista interior de una carpeta
- **WHEN** se pulsa el botón de volver o el botón físico de Android
- **THEN** se vuelve a la vista de tarjetas sin perder la selección
- **AND** no se recarga la biblioteca desde persistencia

### Requisito: La disposición se adapta al ancho

- **GIVEN** el breakpoint existente de 600 px
- **WHEN** la pantalla es ancha
- **THEN** las tarjetas se disponen en una rejilla fluida de tarjetas de ~180 px
- **WHEN** la pantalla es estrecha
- **THEN** las tarjetas se disponen en 2 columnas y las que no caben bajan a la fila siguiente
- **AND** no hay desplazamiento horizontal
