# Especificación: estados de carga y error

## Fase 1

### Requisito: La vista no ignora el estado asíncrono

#### Scenario: Carga inicial

- **GIVEN** `libraryStateProvider` en loading
- **WHEN** se construye la pantalla
- **THEN** se muestra un indicador mínimo de carga
- **AND** no se usa `.value` para construir una vista con datos inexistentes

#### Scenario: Error de lectura

- **GIVEN** `libraryStateProvider` en error
- **WHEN** se construye la pantalla
- **THEN** se muestra `ErrorView` con la acción de reintento existente
- **AND** el reintento invalida el provider

#### Scenario: Carpeta vacía

- **GIVEN** una carpeta sin títulos
- **WHEN** se abre su vista interior
- **THEN** se muestra el mensaje específico de carpeta vacía
- **AND** no se reutiliza el mensaje genérico de biblioteca vacía

## Fase 2 (diferida)

- Skeleton con `Skeletonizer` para la rejilla de tarjetas, alineado con las pantallas de catálogo.
- Error diferenciado por operación con reintento.
- Orden configurable de los títulos de la carpeta por fecha de añadido o título.
- Snackbar de deshacer al quitar títulos y al borrar carpetas, reconstruyendo la carpeta borrada con `createFolder` + `move`.
