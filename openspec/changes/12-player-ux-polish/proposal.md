# 12-player-ux-polish: propuesta

## Qué

Cuatro mejoras del reproductor, una por commit: títulos de episodio al día, selectores de audio y subtítulos con el tema de la app, «Seguir viendo» con un solo episodio por serie y gestos verticales de volumen y brillo en móvil.

## Alcance de este commit

1. El título del episodio de la barra superior y las etiquetas de episodio anterior y siguiente se actualizan al cambiar de episodio.
2. Se extraen las funciones puras `episodeNumber`, `episodeTitle` y `episodeLabel`.
3. Las películas y los canales en directo muestran su título en la barra superior (antes quedaba vacía).

## Causa

`MaterialVideoControlsTheme.updateShouldNotify` está invertido en media_kit_video 2.0.1: los controles siguen leyendo el tema viejo aunque `_PlayerScreenState` haga `setState`.

## Fuera de alcance

- Parchear o copiar media_kit_video.
- Cambiar el parseo del subtítulo («S1 E3 · Título») ni el doble toque de ±10 s.

## Criterios de éxito

- Al pasar al episodio siguiente o anterior, el título y las etiquetas cambian sin reabrir el reproductor.
- `flutter analyze --fatal-infos` y `flutter test` en verde.
