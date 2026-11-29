# Especificación: acciones sobre carpetas

## ADDED Requirements

### Requisito: Crear carpeta con validación

#### Scenario: Crear con nombre válido

- **GIVEN** el diálogo de nueva carpeta
- **WHEN** se escribe `Viajes` y se pulsa Crear
- **THEN** se crea una carpeta con id `custom-<microsegundos>`
- **AND** aparece después de las carpetas fijas
- **AND** se puede elegir un icono de la paleta fija

#### Scenario: Nombre vacío o duplicado

- **GIVEN** un nombre vacío, solo espacios o igual a otra carpeta ignorando mayúsculas
- **WHEN** se intenta guardar
- **THEN** no se escribe en el repositorio
- **AND** el diálogo permanece abierto con un mensaje de error

#### Scenario: Límite de carpetas

- **GIVEN** 100 carpetas creadas
- **WHEN** se intenta crear otra
- **THEN** se muestra un error indicando el límite
- **AND** el repositorio no se modifica

### Requisito: Renombrar carpeta creada

#### Scenario: Renombrar con nombre válido

- **GIVEN** una carpeta custom y el diálogo de renombrar precargado
- **WHEN** se cambia el nombre a `Marvel 2026` y se guarda
- **THEN** se actualiza solo el nombre de esa carpeta
- **AND** sus títulos siguen en la misma carpeta

#### Scenario: Carpeta fija

- **GIVEN** `Películas` o `Series`
- **WHEN** se consultan las acciones disponibles
- **THEN** no aparece renombrar ni borrar

### Requisito: Borrar carpeta con confirmación

#### Scenario: Confirmación y redistribución

- **GIVEN** una carpeta custom con títulos de ambos tipos
- **WHEN** se pulsa borrar y se confirma
- **THEN** el diálogo avisaba previamente de que los títulos volverán a Películas o Series según su tipo
- **AND** la carpeta desaparece
- **AND** los títulos siguen guardados en la carpeta por defecto de su tipo

#### Scenario: Cancelar

- **GIVEN** el diálogo de confirmación
- **WHEN** se pulsa Cancelar
- **THEN** no se borra nada

### Requisito: Fallos de escritura visibles

#### Scenario: Error del repositorio

- **GIVEN** un repositorio que falla al crear, renombrar, borrar o quitar un título
- **WHEN** se intenta la acción
- **THEN** se muestra un `SnackBar` con un mensaje de error
- **AND** la vista no simula que la operación tuvo éxito

### Requisito: Quitar títulos

#### Scenario: Quitar desde la carpeta interior

- **GIVEN** un título dentro de una carpeta
- **WHEN** se pulsa su botón `library-remove-<key>`
- **THEN** el título desaparece de la carpeta
- **AND** el contador de la tarjeta se actualiza al volver a la vista de tarjetas

## Notas de fase

- Mover títulos entre carpetas y el snackbar de deshacer se implementan en la fase 2, reutilizando `LibraryRepository.move`.
