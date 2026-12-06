# library-view

## Lista de carpetas

### Requisito: resumen de cada carpeta
- **Given** una biblioteca con la carpeta «Saga» con 8 títulos
- **When** se abre «Mi lista»
- **Then** hay una fila «Saga» con «8 títulos» y un mosaico de hasta 4 pósters

### Requisito: carpetas fijas primero
- **Given** carpetas creadas por el usuario
- **When** se abre «Mi lista»
- **Then** Películas y Series aparecen arriba, sin opción de eliminar ni renombrar, y las demás debajo

### Requisito: alternar lista y rejilla
- **Given** la lista de carpetas
- **When** se pulsa el botón de vista
- **Then** pasa a rejilla y vuelve a lista al pulsarlo otra vez; la elección no se guarda

## Acciones de carpeta

### Requisito: crear con validación
- **Given** el menú «+»
- **When** se elige «Nueva carpeta» con un nombre vacío o repetido (sin distinguir mayúsculas)
- **Then** el botón Crear queda desactivado y se explica el motivo

### Requisito: eliminar con confirmación
- **Given** una carpeta con 3 títulos
- **When** se elige «Eliminar»
- **Then** se pide confirmación que dice que los 3 títulos volverán a Películas o Series, y solo tras confirmar se borra

### Requisito: fallo de escritura visible
- **Given** un repositorio que falla al escribir
- **When** se crea, renombra o elimina una carpeta
- **Then** se muestra un aviso y la lista no cambia

## Orden dentro de una carpeta

### Requisito: orden por año para sagas
- **Given** una carpeta con películas de 2004, 2001 y 2002
- **When** se elige «Año: antiguos primero»
- **Then** se ven 2001, 2002, 2004, con el año bajo cada título

### Requisito: títulos sin año al final
- **Given** una carpeta con una película sin año
- **When** el orden es «Año: antiguos primero» o «Año: nuevos primero»
- **Then** esa película va la última y los empates se resuelven por título

### Requisito: orden recordado por carpeta
- **Given** la carpeta «Saga» en «Año: antiguos primero» y «Pendientes» en «Añadido recientemente»
- **When** se reinicia la app y se abre cada una
- **Then** «Saga» sale en «Año: antiguos primero» y «Pendientes» en «Añadido recientemente»

### Requisito: blob antiguo
- **Given** un blob guardado sin el campo `sorts`
- **When** se carga la biblioteca
- **Then** no se pierde ninguna carpeta ni título y todas salen en «Añadido recientemente»

### Requisito: orden inválido
- **Given** un blob con `sorts` que contiene un valor desconocido
- **When** se carga la biblioteca
- **Then** esa carpeta usa «Añadido recientemente»

## Títulos

### Requisito: mover a otra carpeta
- **Given** un título en una carpeta
- **When** se elige «Mover a carpeta…» y otra carpeta
- **Then** el título aparece en la carpeta elegida y desaparece de la actual

### Requisito: quitar con deshacer
- **Given** un título en una carpeta
- **When** se quita
- **Then** aparece un aviso «Quitado de Mi lista» con «Deshacer», que lo devuelve a su carpeta

## Estados

### Requisito: carga, vacío y error
- **Given** la biblioteca cargando, una carpeta vacía o un error de lectura
- **When** se muestra la pantalla
- **Then** hay skeleton, un mensaje específico de la carpeta o un error con «Reintentar», respectivamente

## Navegación

### Requisito: volver desde una carpeta
- **Given** una carpeta abierta en Android
- **When** se pulsa el botón de atrás
- **Then** se vuelve a la lista de carpetas y no se sale de la app
