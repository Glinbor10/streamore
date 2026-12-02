# 12-player-ux-polish: diseño

## Etiquetas de episodio

`EpisodeLabels` (`episode_label.dart`) agrupa el texto actual y los números de los episodios vecino. Es inmutable y se compara por valor.

`_PlayerScreenState` guarda un `ValueNotifier<EpisodeLabels>` y lo refresca al cargar la cola y al cambiar el índice de la playlist. La barra superior y los botones de anterior y siguiente escuchan el notifier con `ValueListenableBuilder`, de modo que no dependen de que el tema se reconstruya.

El título ocupa siempre un `Expanded` (vacío si no hay etiqueta) para no colocar el `ValueListenableBuilder` entre el `Row` y su hijo flexible.

## Etiquetas que nunca salían

`_open()` asignaba `_queue` y `_queueIndex` sin `setState`, y el `build` ya se había ejecutado con la cola vacía, así que las etiquetas de episodio anterior y siguiente quedaban siempre vacías. `_refreshLabels()` se llama justo tras asignar la cola.
