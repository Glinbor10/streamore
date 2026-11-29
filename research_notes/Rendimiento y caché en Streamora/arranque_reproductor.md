# Arranque y time-to-first-frame del reproductor

## Coste y momento correcto de `MediaKit.ensureInitialized()` y la inicialización de `media_kit_video`; recomendaciones oficiales para inicialización lazy/eager y precarga

### Takeaway
La inicialización de media_kit es ligera en API pero carga bindings nativos/libmpv; la documentación oficial la muestra de forma eager en `main()` antes de `runApp`, y no documenta un modo lazy oficial. En Streamora hoy se ejecuta eager en `main.dart`, lo que es simple y seguro, pero añade trabajo antes del primer frame.

### Cited Findings
- La guía oficial de media_kit indica llamar `WidgetsFlutterBinding.ensureInitialized()` y `MediaKit.ensureInitialized()` antes de usar el paquete, dentro de `main()` y antes de `runApp`. — [media_kit README](https://github.com/media-kit/media-kit/blob/main/README.md)
- `MediaKit.ensureInitialized` acepta argumentos opcionales para personalizar comportamiento global y puede envolverse en `try/catch` para manejar errores de inicialización. — [media_kit README](https://github.com/media-kit/media-kit/blob/main/README.md)
- `PlayerConfiguration` expone `ready` como callback opcional invocado cuando los internos de `Player` están inicializados y listos para reproducción; también expone `bufferSize`, `protocolWhitelist`, `vo`, `async`, `logLevel`, etc. — [PlayerConfiguration API](https://pub.dev/documentation/media_kit/latest/media_kit/PlayerConfiguration-class.html)
- `VideoControllerConfiguration` controla el backend de salida de vídeo/hwdec (`vo`, `hwdec`, `enableHardwareAcceleration`, `width`, `height`, `scale`, `androidAttachSurfaceAfterVideoParameters`); no expone un parámetro explícito de “esperar primer frame” en la API documentada consultada. — [VideoControllerConfiguration API](https://pub.dev/documentation/media_kit_video/latest/media_kit_video/VideoControllerConfiguration-class.html)
- En Streamora, `main()` llama eager a `WidgetsFlutterBinding.ensureInitialized()`, `MediaKit.ensureInitialized()` y luego `runApp(...)`. — [lib/main.dart:10-13](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/main.dart:10)
- En Streamora, el `Player` y `VideoController` se crean al entrar en `PlayerScreen.initState`, no en arranque de app; la apertura real ocurre en `_open()` con `player.open(...)`. — [lib/features/player/presentation/player_screen.dart:42-144](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:42)

### Inferences
- Mover `MediaKit.ensureInitialized()` a lazy (antes del primer uso del reproductor) puede reducir trabajo del arranque de app, pero introduce riesgo de latencia percibida al abrir el primer vídeo y requiere manejo cuidadoso de errores/concurrencia. La documentación oficial no lo prescribe; sería un tradeoff de producto.
- Crear `Player`/`VideoController` antes de navegar al reproductor (warm player) puede mejorar TTFF de la primera reproducción, pero consume recursos nativos y complica lifecycle/dispose, especialmente en Windows/Android.
- El `ready` callback de `PlayerConfiguration` puede servir para instrumentación o para diferir acciones hasta que el backend nativo esté listo, pero no sustituye la medición real de primer frame renderizado.

### Gaps
- No encontré documentación oficial de media_kit que cuantifique el coste de `MediaKit.ensureInitialized()` en ms por plataforma o recomiende lazy vs eager con benchmarks. Web search falló (HTTP 402) y la documentación consultada no incluye números.
- No confirmé en docs oficiales si `MediaKit.ensureInitialized()` es idempotente/barato tras la primera llamada; habría que verificar en código fuente de la versión 1.2.6.

## Qué afecta al time-to-first-frame en media_kit (opciones mpv/libmpv, buffering, headers/User-Agent, decodificación por hardware, precarga de playlist, abrir siguiente episodio por adelantado)

### Takeaway
El TTFF depende principalmente de la resolución/red, demux/cache inicial de mpv, selección de decodificador/salida de vídeo, y del momento en que se crea/abre el `Player`. Streamora ya usa una playlist con el episodio actual y siguientes, pero no precalienta un reproductor aparte ni ajusta opciones mpv de baja latencia/caché inicial.

### Cited Findings
- media_kit usa libmpv/FFmpeg como backend nativo y soporta hardware/GPU acceleration, HTTP headers, selección de pistas, playlist, y configuración de `Player`/`VideoController`. — [media_kit README](https://github.com/media-kit/media-kit/blob/main/README.md)
- `PlayerConfiguration.bufferSize` configura el tamaño de caché del demuxer en bytes para backend nativo; el valor por defecto documentado es `32 * 1024 * 1024`. — [PlayerConfiguration API](https://pub.dev/documentation/media_kit/latest/media_kit/PlayerConfiguration-class.html)
- `PlayerConfiguration.protocolWhitelist` limita protocolos permitidos en backend nativo. Streamora ya lo reduce a `tcp,tls,http,https,crypto`. — [PlayerConfiguration API](https://pub.dev/documentation/media_kit/latest/media_kit/PlayerConfiguration-class.html); [lib/features/player/presentation/player_screen.dart:42-47](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:42)
- `Media` acepta `httpHeaders`; Streamora envía `User-Agent: xtreamUserAgent` para cada item de playlist. — [media_kit README](https://github.com/media-kit/media-kit/blob/main/README.md); [lib/features/player/presentation/player_screen.dart:126-139](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:126)
- `VideoControllerConfiguration` permite configurar `vo`, `hwdec`, `enableHardwareAcceleration`, tamaño/escala de salida y `androidAttachSurfaceAfterVideoParameters`. — [VideoControllerConfiguration API](https://pub.dev/documentation/media_kit_video/latest/media_kit_video/VideoControllerConfiguration-class.html)
- Streamora ya construye una playlist completa de episodios con `playbackQueue(_target)` y pasa `start` solo al item actual; esto habilita skip next/previous de media_kit. — [lib/features/player/domain/playback.dart:115-130](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/domain/playback.dart:115); [lib/features/player/presentation/player_screen.dart:113-140](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:113)
- Streamora guarda progreso cada 5s y al completar/cambiar item; también restaura `resumeAt` antes de abrir. — [lib/features/player/presentation/player_screen.dart:105-176](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:105); [lib/features/player/domain/resume_policy.dart:25-42](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/domain/resume_policy.dart:25)
- El manual de mpv documenta que mpv está optimizado para reproducción normal y puede bufferizar; existe un perfil `low-latency` y opciones para reducir latencia, con la advertencia de posible pérdida de calidad. — [mpv manual](https://mpv.io/manual/stable/)

### Inferences
- Para streams HTTP progresivos/HLS de OTT, opciones mpv de caché y arranque (`cache`, `cache-secs`, `demuxer-max-bytes`, `cache-pause`, `cache-pause-wait`, `network-timeout`, `user-agent` si no se pasa por header de `Media`) suelen dominar el TTFF; pero hay que validarlas por tipo de stream porque bajar caché puede aumentar rebuffering.
- Abrir el siguiente episodio por adelantado es factible en este diseño porque ya existe `playbackQueue` y `upNext`; la forma de menor riesgo es precargar datos/metadata o preparar un `Player` secundario oculto solo cuando el usuario está cerca del final, no abrir dos reproducciones visibles a la vez.
- Reutilizar un `Player` entre pantallas puede mejorar la segunda reproducción, pero en Flutter/mobile/desktop hay que medir fugas, estado de audio, subtítulos, y limpieza de superficie de vídeo antes de adoptarlo.

### Gaps
- No pude extraer las secciones específicas de opciones mpv relevantes (`cache-secs`, `cache-pause-wait`, `demuxer-readahead-secs`, `stream-lavf-o`, `prefetch-playlist`) porque el fetch del manual de mpv devolvió el inicio y se truncó; web search no estaba disponible. Estas opciones deben confirmarse en la sección de opciones del manual antes de implementar.
- No hay evidencia en el repo de mediciones actuales de TTFF (instrumentación, traces, logs). Falta una línea base.
- No confirmé si `media_kit` expone una API de alto nivel para "prebuffer next item" aparte de usar playlist; la README no lo detalla.

## Restauración de sesión en arranque: costes de `flutter_secure_storage`/`shared_preferences` y patrones para no bloquear el primer frame

### Takeaway
La restauración actual es simple pero potencialmente bloqueante: el router redirige a `/splash` mientras `authControllerProvider` está en loading, y `restore()` lee tres claves de secure storage secuencialmente y puede validar cuenta por red. Es un punto claro de riesgo para el primer frame útil.

### Cited Findings
- `flutter_secure_storage` almacena datos sensibles con mecanismos seguros por plataforma (Keychain/Keystore/libsecret/DPAPI, etc.), con cifrado y opciones específicas; en Android la inicialización/cifrado puede implicar KeyStore/cifrados. — [flutter_secure_storage pub.dev](https://pub.dev/packages/flutter_secure_storage)
- En Streamora, `SecureCredentialStore.read()` hace tres lecturas secuenciales: `server`, `username`, `password`. — [lib/features/auth/data/secure_credential_store.dart:16-23](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/data/secure_credential_store.dart:16)
- `XtreamAuthRepository.restore()` lee credenciales y, si existen, intenta `checkXtreamAccount`; ante cualquier error devuelve `null`. — [lib/features/auth/data/xtream_auth_repository.dart:22-33](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/data/xtream_auth_repository.dart:22)
- `AuthController.build()` devuelve `repo.restore()`, por lo que el estado inicial de auth es async/loading. — [lib/features/auth/presentation/auth_providers.dart:16-25](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/presentation/auth_providers.dart:16)
- El router refresca con `refreshListenable` al escuchar cambios de auth; su redirect manda a `/splash` mientras `auth.isLoading`, a `/login` si no hay sesión, y a `/` si hay sesión. — [lib/app/router.dart:11-41](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/app/router.dart:11)
- Streamora usa `SharedPreferencesAsync` para progreso, watched, video fit y library; son lecturas/escrituras async independientes. — [grep shared_preferences](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/data/prefs_progress_repository.dart:3); [grep shared_preferences](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/data/prefs_video_fit_repository.dart:1)

### Inferences
- La secuencia actual puede retrasar la navegación útil: secure storage + validación remota en restore implica esperar I/O local y red antes de salir de splash. Una mejora de bajo riesgo es mostrar el primer frame rápido y diferir validación remota, manteniendo una sesión local optimista solo si la política de seguridad lo permite.
- Leer las tres claves de secure storage en paralelo o guardar un blob único puede reducir latencia local; requiere migración cuidadosa y compatibilidad con datos existentes.
- `SharedPreferencesAsync` evita bloqueo síncrono del main isolate en la API, pero sigue siendo I/O: conviene cachear en memoria providers/repos y evitar leer en rutas críticas de primer frame.

### Gaps
- No medí costes reales de `flutter_secure_storage` en Windows/Android para este proyecto; la página de pub.dev describe capacidades, no latencias.
- No revisé `checkXtreamAccount` ni la capa de red; no se puede cuantificar cuánto aporta la validación remota al arranque.

## Interacciones de redirect de go_router + auth provider que pueden retrasar el primer render; tradeoffs lazy/eager y keepAlive en Riverpod

### Takeaway
El patrón actual es correcto para consistencia de auth, pero acopla el primer render útil al estado async de auth. Riverpod está bien usado para dependencias, pero providers de catálogo/progreso pueden recalcularse o recargarse en momentos sensibles si no se delimitan lifecycle/caché.

### Cited Findings
- go_router es un router declarativo sobre Router API con soporte de redirection basada en estado de aplicación; el paquete documenta redirection como feature central. — [go_router pub.dev](https://pub.dev/packages/go_router)
- Streamora crea `GoRouter` dentro de `routerProvider`, escucha `authControllerProvider` y fuerza reevaluación con `refreshListenable = ValueNotifier<int>`. — [lib/app/router.dart:11-19](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/app/router.dart:11)
- El redirect devuelve `/splash` cuando `auth.isLoading`; por tanto, mientras restore no complete, la app no entra a login/home. — [lib/app/router.dart:19-26](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/app/router.dart:19)
- `authControllerProvider` es un `AsyncNotifierProvider`; `build()` hace restore async. — [lib/features/auth/presentation/auth_providers.dart:16-25](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/presentation/auth_providers.dart:16)
- `catalogRepositoryProvider` se construye desde `authControllerProvider.value` y lanza `StateError` si no hay sesión; `appOverrides` lo conecta en composición. — [lib/app/composition.dart:12-25](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/app/composition.dart:12)
- Providers del player (`continueWatchingProvider`, `videoFitProvider`) son `FutureProvider` que leen repos async al ser observados. — [lib/features/player/presentation/player_providers.dart:15-30](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_providers.dart:15)

### Inferences
- Un quick win es separar "tenemos credenciales locales" de "validamos credenciales en red": permitir render de shell/home con estado optimista y revalidar en background, con logout forzado solo ante fallo de autenticación real. Esto cambia semántica de seguridad/UX y debe evaluarse.
- `refreshListenable` que incrementa en cualquier cambio de auth es simple; hay que evitar rebuilds/redirecciones innecesarias cuando el valor efectivo no cambia.
- En Riverpod, `keepAlive`/caché en memoria puede reducir relecturas de SharedPreferences al volver al home o al abrir player, pero aumenta memoria y riesgo de datos stale; conviene aplicarlo selectivamente a repos/datos de solo lectura frecuente.

### Gaps
- No revisé la implementación de `CachedCatalogRepository` ni pantallas home/shell; no puedo cuantificar el coste post-login del primer contenido.
- No confirmé si go_router 18.1.4 tiene cambios específicos de rendimiento/redirección frente a versiones previas; la página consultada es la landing general.

## Especificidades de plataforma: workaround de Android emulator, Windows desktop y restricciones MSIX, acoplamiento `dart:io`/`dart:ui`

### Takeaway
El rendimiento y la viabilidad de cambios están condicionados por Android emulator (workaround vo/hwdec), Windows desktop, empaquetado MSIX y uso directo de `dart:io`/`dart:ui` en código de player.

### Cited Findings
- Streamora fuerza un workaround para Android emulator cuando `STREAMORA_ANDROID_EMULATOR` es true y `Platform.isAndroid`: usa `vo: 'mediacodec_embed'` y `hwdec: 'mediacodec'`, con referencia a media-kit/media-kit#1343. — [lib/features/player/presentation/player_screen.dart:38-58](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:38)
- El player importa `dart:io` y usa `Platform.isAndroid` y `defaultTargetPlatform == TargetPlatform.windows` para adaptar controles/comportamiento. — [lib/features/player/presentation/player_screen.dart:2-4,332-361](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:2)
- `main.dart` importa `dart:ui` para `PointerDeviceKind` en scroll behavior. — [lib/main.dart:1,17-26](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/main.dart:1)
- El proyecto declara soporte Windows en pubspec (iconos/windows config) y usa dependencias con binarios nativos (`media_kit_libs_video`, `flutter_secure_storage`). — [pubspec.yaml:41-46,96-105](C:/Users/guill/Desktop/PROYECTOS/streamora/pubspec.yaml:41)
- `VideoControllerConfiguration` expone `vo` y `hwdec` para backend nativo; esto hace viable el workaround actual, pero cualquier cambio debe preservar la ruta Android emulator. — [VideoControllerConfiguration API](https://pub.dev/documentation/media_kit_video/latest/media_kit_video/VideoControllerConfiguration-class.html)

### Inferences
- Cualquier optimización de TTFF que cambie `VideoControllerConfiguration`, `PlayerConfiguration`, o lifecycle del player debe probarse en Android real, Android emulator con flag, y Windows/MSIX. Un ajuste bueno para desktop puede romper el workaround de emulador.
- El acoplamiento a `dart:io` limita portabilidad web, pero no es un problema para los targets declarados (Android/Windows). Aun así, conviene aislar decisiones de plataforma detrás de helpers testeables.
- MSIX/Windows suele ser sensible a rutas, DLLs nativas y tiempos de arranque; precalentar libmpv o crear players en background puede aumentar uso de memoria al inicio y debe validarse en empaquetado.

### Gaps
- No inspeccioné configuración MSIX/installer/scripts de packaging en el repo; no puedo listar restricciones concretas de MSIX más allá del target declarado.
- No verifiqué el estado actual del issue media-kit/media-kit#1343 citado en código; la referencia existe en comentario, pero no la confirmé en web por la limitación de búsqueda.

## Qué hacen reproductores OTT comparables y qué ideas son factibles aquí

### Takeaway
Los patrones comunes son preconectar/precalentar, diferir trabajo no crítico, reutilizar reproductor/conexiones, y precargar siguiente contenido. En Streamora son factibles las mejoras de bajo riesgo centradas en diferir restore/red y preparar datos; la reutilización agresiva de player es posible pero más arriesgada.

### Cited Findings
- media_kit soporta playlists, selección de pistas, HTTP headers, y control de bajo nivel por `PlayerConfiguration`/`VideoControllerConfiguration`. — [media_kit README](https://github.com/media-kit/media-kit/blob/main/README.md); [PlayerConfiguration API](https://pub.dev/documentation/media_kit/latest/media_kit/PlayerConfiguration-class.html)
- Streamora ya modela cola de reproducción para episodios y abre una playlist completa, lo que da base para skip/next y potencial precarga. — [lib/features/player/domain/playback.dart:115-130](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/domain/playback.dart:115); [lib/features/player/presentation/player_screen.dart:113-140](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:113)
- Streamora ya guarda fit de vídeo y progreso en stores async; la UI puede necesitar estos datos, pero no necesariamente antes del primer frame de vídeo. — [lib/features/player/presentation/player_providers.dart:15-30](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_providers.dart:15)

### Inferences
- Feasible y alineado: cachear sesión local para render rápido, precargar metadata del siguiente episodio, mantener warm DNS/conexiones HTTP mediante reuse de clientes, y diferir cargas no críticas tras `first frame`.
- Feasible con cuidado: prewarm de `Player`/`VideoController` al entrar en detalle de contenido, o mantener un player singleton por sesión con reset explícito.
- Menos factible sin evidencia: cambiar agresivamente buffers mpv globalmente; OTT HLS/DASH/VOD/live pueden responder distinto. Requiere pruebas por tipo de stream.

### Gaps
- No pude consultar fuentes de ingeniería de OTT comparables (Netflix/YouTube/ExoPlayer/AVPlayer/blogs) por fallo de websearch y límite de tiempo/herramientas. Esta sección se apoya en inferencias de patrones comunes y capacidades observadas en el stack, no en citas externas comparables.
- No hay telemetría en el proyecto (restricción), así que medir mejoras requerirá instrumentación local/dev-only.

## Cambios low-risk quick wins vs cambios riesgosos de lifecycle, y código de Streamora que tocarían

### Takeaway
Los mayores retornos con menor riesgo están en reducir trabajo bloqueante de arranque/restore y en preparar reproducción sin alterar el lifecycle global del player. Los cambios de player singleton, precarga agresiva o alteración de semántica de auth son más riesgosos.

### Cited Findings
- Arranque actual: init de bindings + media_kit eager en `main`; router depende de auth async; auth restore lee secure storage y puede validar por red. — [lib/main.dart:10-13](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/main.dart:10); [lib/app/router.dart:11-41](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/app/router.dart:11); [lib/features/auth/presentation/auth_providers.dart:24-25](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/presentation/auth_providers.dart:24); [lib/features/auth/data/secure_credential_store.dart:16-23](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/data/secure_credential_store.dart:16); [lib/features/auth/data/xtream_auth_repository.dart:22-33](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/auth/data/xtream_auth_repository.dart:22)
- Reproducción actual: crea Player/VideoController en pantalla, abre playlist completa, guarda progreso cada 5s, restaura posición guardada, y tiene workaround Android emulator. — [lib/features/player/presentation/player_screen.dart:42-144,105-176,38-58](C:/Users/guill/Desktop/PROYECTOS/streamora/lib/features/player/presentation/player_screen.dart:42)

### Inferences
- **Low-risk quick wins**:
  - Instrumentar TTFF/tiempos de arranque localmente (dev flag/log) antes de optimizar. Tocar: `main.dart`, `player_screen.dart`, posiblemente un helper de diagnóstico.
  - Paralelizar lecturas de secure storage o consolidar formato almacenado con migración compatible. Tocar: `secure_credential_store.dart`, tests de auth.
  - Evitar validación remota bloqueante en restore cuando hay credenciales locales, si la política lo permite; mostrar UI y revalidar en background. Tocar: `xtream_auth_repository.dart`, `auth_providers.dart`, `router.dart`.
  - Cachear en memoria resultados de `SharedPreferencesAsync`/repos de uso frecuente. Tocar: `prefs_*_repository.dart`, providers Riverpod.
  - Revisar `PlayerConfiguration.bufferSize` y opciones mpv solo detrás de flags/config por plataforma y tipo de stream. Tocar: `player_screen.dart`.
- **Riesgo medio**:
  - Prewarm de `Player` al navegar a detalle/antes de abrir player; requiere gestionar dispose y memoria. Tocar: `player_providers.dart` o nuevo provider lifecycle, `player_screen.dart`.
  - Preabrir siguiente episodio con player secundario oculto. Tocar: `player_screen.dart`, `playback.dart`, manejo de audio/superficie.
- **Riesgo alto/lifecycle**:
  - Player singleton global reutilizado entre reproducciones. Tocar: composición/app providers, player screen, manejo de estado/subtítulos/audio tracks/orientation.
  - Cambiar semántica de auth/redirect para saltar splash. Puede exponer estados intermedios o romper guards. Tocar: `router.dart`, `auth_providers.dart`, pantallas que asumen sesión válida.
  - Lazy init de `MediaKit.ensureInitialized()` en primer playback. Puede introducir jank o fallo tardío. Tocar: `main.dart`, `player_screen.dart`.

### Gaps
- No pude priorizar con datos de profiling real; la clasificación quick win/riesgo es técnica y debe validarse con mediciones en Android real, emulador y Windows MSIX.
- Faltan pruebas específicas de rendimiento/regresión de arranque en el repo visible desde estos archivos; habría que inspeccionar `test/` y CI para confirmar cobertura.
