# Especificación: capturas deterministas de la biblioteca

## ADDED Requirements

### Requisito: Escenas nuevas en `test/screenshots`

El archivo `test/screenshots/screenshots_test.dart` añade un override determinista de `libraryRepositoryProvider` y genera las escenas:

- `<platform>-7-library-empty`: sin títulos ni carpetas custom.
- `<platform>-8-library-folders`: solo `Películas` y `Series`, con títulos sembrados.
- `<platform>-9-library-custom`: carpeta custom con icono y mosaico mixto.
- `<platform>-10-library-inside`: vista interior de una carpeta con películas y series.
- `<platform>-11-library-create`: diálogo de nueva carpeta abierto.
- `<platform>-12-library-delete`: confirmación de borrado abierta.

#### Scenario: Determinismo

- **GIVEN** el mismo fixture sembrado en `SharedPreferences` simuladas
- **WHEN** se generan las capturas dos veces
- **THEN** los PNG resultantes son byte-idénticos
- **AND** no aparecen timestamps, IDs generados ni datos de proveedor en la imagen

#### Scenario: Sin regresión fuera de la biblioteca

- **GIVEN** las capturas existentes `1-login` a `6-live`
- **WHEN** se regenera la suite completa
- **THEN** esos 14 PNG siguen siendo byte-idénticos a los actuales

## Notas

Las capturas se ejecutan en Windows (1280×800, dpr 1) y Android (412×892, dpr 2.625), según el helper `_suite` existente.
