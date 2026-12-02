# 12-player-ux-polish: diseño

## Etiquetas de episodio

`EpisodeLabels` (`episode_label.dart`) agrupa el texto actual y los números de los episodios vecino. Es inmutable y se compara por valor.

`_PlayerScreenState` guarda un `ValueNotifier<EpisodeLabels>` y lo refresca al cargar la cola y al cambiar el índice de la playlist. La barra superior y los botones de anterior y siguiente escuchan el notifier con `ValueListenableBuilder`, de modo que no dependen de que el tema se reconstruya.

El título ocupa siempre un `Expanded` (vacío si no hay etiqueta) para no colocar el `ValueListenableBuilder` entre el `Row` y su hijo flexible.

## Etiquetas que nunca salían

`_open()` asignaba `_queue` y `_queueIndex` sin `setState`, y el `build` ya se había ejecutado con la cola vacía, así que las etiquetas de episodio anterior y siguiente quedaban siempre vacías. `_refreshLabels()` se llama justo tras asignar la cola.

## Gestos verticales de volumen y brillo (solo móvil)

- Volumen del sistema (`volume_controller`, con la interfaz del sistema oculta para que no tape el indicador) y brillo de la propia app (`screen_brightness`, sin permisos). El brillo se restaura al salir.
- Los gestos solo actúan con los controles ocultos (`gesturesEnabledWhileControlsVisible: false`): así el vídeo se ve limpio mientras se ajusta. Otras apps abiertas revisadas (mpv-android) no ocultan los controles durante el gesto.
- Los niveles iniciales se leen antes de montar los controles, porque media_kit solo los lee al montarlos. Si la lectura falla o tarda más de 1 s se usan 0,5 (volumen) y 1 (brillo).
- El indicador es una barra vertical con el icono encima, sin porcentaje. media_kit gestiona su aparición y desaparición.
- Windows mantiene ratón y teclado.
