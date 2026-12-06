# QA local de Windows: VM desechable y paquete firmado de preproducción

> Objetivo: probar Streamore en Windows **sin desactivar Smart App Control (SAC)** en el PC principal.

---

## 1. El problema

Smart App Control bloquea ejecutables sin firma o sin reputación. En un PC de
desarrollo suele estar en `On`, así que `flutter run -d windows` y los `.exe` /
`setup.exe` generados en local pueden fallar con:

> An Application Control policy has blocked this file.

Comprobar el estado:

```powershell
Get-MpComputerStatus | Select-Object SmartAppControlState
# On / Evaluation / Off
```

O con el script del repo:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/qa/check-windows-sac.ps1
```

Reglas:

- **No desactivar SAC en el PC principal.** Pasar de `On` a `Off` es
  irreversible sin reinstalar Windows.
- **No comprar un certificado** solo para saltar SAC: un certificado propio no
  garantiza reputación y SAC no tiene lista de exclusiones por aplicación.
- Hay dos caminos válidos: una **VM desechable** para el ciclo diario y el
  **paquete firmado de Microsoft Store** para preproducción y release.

---

## 2. Ruta A: VM desechable (iteración diaria)

Windows Sandbox y Hyper-V no están disponibles en Windows 11 Home. Usar
VirtualBox 7+ o VMware Workstation Pro. En este equipo (31 GB de RAM, 24 hilos)
asignar 4 vCPU y 8 GB a la VM es suficiente.

### 2.1 Crear la VM

1. Descargar una imagen de evaluación:
   - Windows 11 Enterprise Evaluation (90 días), o
   - la **Windows 11 development environment** de Microsoft
     (<https://developer.microsoft.com/windows/downloads/virtual-machines/>),
     que ya incluye herramientas de desarrollo.
2. Crear la VM con EFI, TPM 2.0 y Secure Boot si es Windows 11; 4 vCPU, 8 GB,
   60 GB de disco y aceleración 3D.
3. Instalar las Guest Additions / VMware Tools y activar carpeta compartida o
   portapapeles.
4. Dentro de la VM, instalar:
   - Git for Windows.
   - Flutter stable.
   - Visual Studio 2022 Build Tools con **Desktop development with C++**
     (MSVC v143 y Windows 10/11 SDK).
5. Activar **Modo desarrollador** en la VM (Settings → System → For developers);
   Flutter lo necesita para los symlinks de plugins.
6. Comprobar:

   ```powershell
   flutter doctor -v
   ```

#### Aprovisionamiento automático

En lugar de instalar a mano los pasos 3-5, copia
`scripts/qa/provision-windows-vm.ps1` a la VM (con `VBoxManage guestcontrol …
copyto`, no hace falta carpeta compartida) y ejecútalo **como Administrador**
dentro de la VM. Descarga lo que falte (Build Tools y Flutter), instala Git con
`winget install --id Git.Git -e --source winget`, Visual Studio Build Tools con
el workload C++ **y el componente ATL** (`flutter_secure_storage_windows`
necesita `atlstr.h`), activa Modo desarrollador, desactiva SAC solo en la VM y
crea el relay del VM service (puerto 8182 → 8181). Deja el log en
`C:\streamora-provision.log`. Reinicia la VM al terminar si SAC seguía activo.

La instalación de Windows también puede automatizarse desde el host:

```powershell
VBoxManage unattended install "Streamora-Win11-QA" `
  --iso="C:\Users\guill\Downloads\Win11_Enterprise_es-es.iso" `
  --user=guill --user-password="<password-de-la-VM>" `
  --full-user-name="Guill" --locale=es_ES --country=ES `
  --time-zone=Europe/Madrid --install-additions --image-index=1 `
  --start-vm=headless
VBoxManage modifyvm "Streamora-Win11-QA" --accelerate3d off
```

Notas que ahorran horas:

- **Aceleración 3D desactivada.** Con VBoxSVGA + 3D, Windows 11 se congela tras
  instalar las Guest Additions. Flutter funciona con render por software.
- **Guest Additions.** Si el instalador desatendido no las instala, ejecuta
  `D:\VBOXPOST.CMD --vista-or-newer` como Administrador (la unidad `D:` es el
  ISO auxiliar). Comprueba `GuestAdditionsRunLevel=3` en
  `VBoxManage showvminfo Streamora-Win11-QA --machinereadable`.
- **No suspender el host** durante la instalación. Si se atasca en el 42 % o en
  «Casi hemos terminado»: apagar, recrear el disco con caché de E/S del host
  (`storagectl --hostiocache on`), instalar sin red y activar la red al acabar.
- `guestcontrol` ejecuta **sin privilegios** y no puede apagar la VM. Para
  pasos como el aprovisionamiento hay que elevar dentro del invitado (Win+R →
  Ctrl+Mayús+Intro → aceptar UAC), por ejemplo con
  `VBoxManage controlvm … keyboardputscancode`.
- Guarda un snapshot con el toolchain listo:
  `VBoxManage snapshot Streamora-Win11-QA take toolchain-ready`.

### 2.2 Desactivar SAC solo dentro de la VM

`provision-windows-vm.ps1` fija
`HKLM\SYSTEM\CurrentControlSet\Control\CI\Policy\VerifiedAndReputablePolicyState=0`
y, tras reiniciar, `Get-MpComputerStatus` informa `Off`. (En compilaciones
actuales el estado de evaluación se llama `Eval`; `check-windows-sac.ps1` lo
reconoce.) También puede hacerse en Windows Security → **App & browser
control** → **Smart App Control settings** → **Off**.

Es irreversible en esa VM. Es aceptable porque es desechable; si se rompe, se
restaura el snapshot o se recrea.

**Nunca hacerlo en el PC principal.**

### 2.3 Ejecutar Streamore

La forma recomendada es desde VS Code, igual que en Android y Windows. Con la
VM apagada o encendida, elige la configuración
**Streamore Windows QA VM (Debug)** y pulsa **F5**. La tarea de prelanzamiento
`Start Windows QA VM`:

1. arranca la VM si está apagada y espera a las Guest Additions,
2. empaqueta el **árbol de trabajo actual** del host (archivos versionados y
   nuevos no ignorados, incluidos cambios sin commit; nunca `reports/`,
   `research_notes/` ni `.git`) en un zip y lo copia a `C:\qa\src.zip` con
   `VBoxManage guestcontrol copyto`,
3. dentro de la VM, `run-current.ps1` lo descomprime, lo sincroniza con
   `robocopy /MIR` en `C:\src\streamora` (conserva `build` y `.dart_tool`),
   ejecuta `flutter pub get` y `flutter run -d windows`,
4. espera al VM service en `127.0.0.1:8182` y deja que VS Code se conecte.

El código viaja por Guest Additions, no por carpeta compartida: las carpetas
compartidas no llegaron a montarse en la VM (`\\VBoxSvr\…`, errores 64/67) y
así funciona desde cualquier checkout o `git worktree`.

El primer arranque compila dentro de la VM y puede tardar varios minutos. Los
siguientes reutilizan la caché de `build`.

#### Cómo funciona

```mermaid
sequenceDiagram
    autonumber
    actor Dev as VS Code (host)
    participant T as tasks.json<br/>Start Windows QA VM
    participant S as start-windows-qa-vm.ps1
    participant VB as VBoxManage
    participant G as VM Windows 11 (SAC off)
    Dev->>T: F5 «Streamore Windows QA VM (Debug)»
    T->>S: preLaunchTask
    S->>VB: startvm (si está apagada)
    S->>VB: espera GuestAdditionsRunLevel ≥ 2
    S->>S: qa-pack.ps1 → zip del árbol de trabajo
    S->>VB: guestcontrol copyto run-current.ps1 + src.zip
    S->>VB: guestcontrol run powershell run-current.ps1
    VB->>G: tar -x · robocopy /MIR · flutter pub get
    G->>G: flutter run -d windows<br/>(VM service :8181, desacoplado)
    G-->>S: puerto 8181 abierto
    Note over G,S: portproxy 8182→8181 en la VM +<br/>NAT de VirtualBox 127.0.0.1:8182→8182
    S-->>T: Ready (127.0.0.1:8182)
    T-->>Dev: la tarea termina
    Dev->>G: attach vmServiceUri http://127.0.0.1:8182/<br/>(depurar y hot reload)
    Dev->>T: parar la depuración → Stop Windows QA App
```

Si algo falla, el log del invitado está en `C:\qa\flutter-run.log` y
`C:\qa\flutter-run.err.log`.

#### Resultado verificado

Capturas tomadas con `VBoxManage controlvm … screenshotpng` de la app lanzada
por el flujo anterior con el árbol de trabajo actual (Modo demo, sin datos de
ningún proveedor):

| Acceso | Catálogo (Modo demo) |
|---|---|
| ![Pantalla de acceso en la VM](images/qa/windows-vm-login.png) | ![Catálogo de demo en la VM](images/qa/windows-vm-demo-catalog.png) |

Estado de la verificación:

- [x] La VM arranca, recibe el árbol de trabajo, compila y ejecuta Streamore.
- [x] La app pinta y se puede navegar con el teclado (acceso → Modo demo).
- [x] El VM service responde en `127.0.0.1:8182` y el host abre una sesión
      JSON-RPC (isolate y árbol de widgets), que es lo que usa el *attach*.
- [x] `Stop Windows QA App` cierra la app y `flutter run`.
- [ ] *Attach* desde VS Code con F5 y hot reload (pendiente de probar a mano).
- [ ] Reproducción de vídeo en la VM (sin aceleración 3D).

Detalles del lanzador que salieron de probarlo:

- **Resolución fija a 1920×1080** (`-GuestWidth`/`-GuestHeight`) y sin
  autoajuste de VirtualBox. Sin aceleración 3D, Flutter pinta por software: con
  la ventana maximizada en un monitor 4K el invitado llegaba a 3840×2090 y la
  app iba lentísima.
- **Ventana en blanco.** Con la pantalla por software la ventana de Flutter no
  se pinta hasta que Windows la repinta. `run-current.ps1` la minimiza y
  restaura y la ajusta al 80 % de la pantalla de la VM.
- **Cuándo termina la tarea.** `guestcontrol run` puede quedarse bloqueado
  aunque el script del invitado ya haya acabado, y F5 esperaría para siempre. El
  host lanza el runner con `guestcontrol start` y espera a que el invitado deje
  `C:\qa\ready.txt` (o `failed.txt`, con el log) y a que el VM service responda
  por HTTP. Un servicio viejo que siga respondiendo no cuenta como listo.
- **Ventana de la VM.** Si la VM quedó en modo *headless*, el lanzador abre una
  ventana (`startvm --type separate`).
- Las capturas de este documento usan solo el Modo demo. No subas capturas de la
  VM con un proveedor real iniciado.

#### Pruebas del empaquetado

La lógica que decide qué viaja a la VM está en `scripts/qa/qa-pack.ps1` y tiene
tests de Pester contra un repositorio temporal (archivos versionados, nuevos
sin commit, modificados, borrados, ignorados y privados):

```powershell
Invoke-Pester scripts/qa/tests
```

#### Problemas conocidos

| Síntoma | Causa | Arreglo |
|---|---|---|
| `error C1083: 'atlstr.h'` al compilar | Falta el componente ATL de Build Tools | `vs_BuildTools.exe modify … --add Microsoft.VisualStudio.Component.VC.ATL` (ya en el provisionado) |
| `tar` falla con `Cannot connect to C:` | `tar.exe` resolvía a GNU tar de Git | Se usa `%SystemRoot%\System32\tar.exe` por ruta completa |
| El primer fichero del zip sale corrupto | Lista de ficheros con BOM | UTF-8 **sin** BOM (`qa-pack.ps1`) |
| `copyto --target-directory` falla | El directorio ya existe | `copyto <fichero> <ruta-destino>` |
| `winget install Git.Git` falla (0x8a15005e) | Origen `msstore` ambiguo | `--source winget` |
| El invitado se congela tras las Guest Additions | VBoxSVGA con 3D | `--accelerate3d off` |

Tareas relacionadas (`Terminal → Run Task`):

| Tarea | Efecto |
|---|---|
| `Start Windows QA VM` | Arranca VM + app en debug y espera al VM service. |
| `Run Windows QA VM (Release)` | Compila y abre el `.exe` de release en la VM. |
| `Stop Windows QA App` | Cierra la app y el `flutter run` de la VM, sin apagarla. |

Para hacerlo a mano:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/qa/start-windows-qa-vm.ps1
powershell -ExecutionPolicy Bypass -File scripts/qa/start-windows-qa-vm.ps1 -Mode Release
powershell -ExecutionPolicy Bypass -File scripts/qa/start-windows-qa-vm.ps1 -Stop
```

La contraseña de la VM se lee de `STREAMORA_QA_VM_PASSWORD` o de
`%USERPROFILE%\.streamora-qa\vm-password`; no se guarda en el repo. El
lanzador falla con un mensaje claro si no encuentra Flutter en la VM o no puede
copiar el código.

### 2.4 Límites de la VM

- La GPU es virtual: sirve para UI, navegación, ventana y reproducción
  funcional, pero **no para medir rendimiento real** (FPS, 4K, consumo).
- El audio sale por el host; comprobar que no está silenciado.
- No suspender el host durante la instalación de Windows ni la primera
  compilación: una suspensión puede dejar el setup colgado. Si ocurre, apagar la
  VM, recrear el disco e instalar de nuevo.
- Guardar un snapshot con el toolchain instalado para no repetir la puesta a
  punto. La evaluación de Windows caduca a los 90 días.

---

## 3. Ruta B: QA firmado de preproducción (Microsoft Store)

Es la única prueba 1:1 con producción: misma firma, mismo instalador y mismo
comportamiento frente a SAC y a las actualizaciones de Store. Se usa para
release candidates, no para cada commit.

### 3.1 Preparar el paquete

1. Congelar el candidato y crear el tag `vX.Y.Z`.
2. Esperar el workflow **Release** y descargar el artifact `msix-store`:

   ```powershell
   gh run download <run-id> -n msix-store -D "C:/Users/guill/AppData/Local/Temp/streamora-qa-vX.Y.Z"
   ```

3. Confirmar identidad, versión, arquitectura y que sigue sin firma (Microsoft
   lo firma al certificar):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/qa/check-windows-package.ps1 `
     -MsixPath "...\streamore-windows-X.Y.Z.0.msix" -MinimumVersion X.Y.Z
   ```

   El script debe terminar con `The MSIX is ready to upload to the private
   flight.` y código de salida 0. También imprime el SHA-256 del paquete para
   anotarlo en la issue.

### 3.2 Publicar el paquete en un vuelo privado

1. Partner Center → producto **Streamore** → **Packages** → **Package flights**.
2. Crear un vuelo, por ejemplo `qa-internal`.
3. Audiencia: **grupo privado** con la cuenta de Microsoft que va a probar.
4. Subir el MSIX sin firmar y enviar a certificación.
5. Cuando Microsoft firme y publique el vuelo, instalar desde el enlace del
   vuelo o desde **Store → Library**.
6. Comprobar la firma, la versión y el estado del paquete instalado:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/qa/check-windows-package.ps1 `
     -Installed -MinimumVersion X.Y.Z
   ```

   Debe indicar `Signature: Store`, `Status: Ok`, el publisher de Streamore y
   terminar con código de salida 0. Después, abrir la app y confirmar que
   arranca sin aviso de SAC/SmartScreen.

Para un nuevo candidato: subir una versión superior al mismo vuelo, instalar la
actualización y repetir el checklist. No promover el vuelo a público; la
publicación normal es una submission aparte.

Si el vuelo no está disponible, usar una submission con audiencia privada. No
publicar en público solo para hacer QA.

### 3.3 Límites

- La certificación puede tardar horas.
- El número de versión del paquete debe subir en cada iteración **y ser mayor
  que la versión pública ya instalada**: si Store tiene `0.7.10.0`, el primer
  candidato del vuelo debe ser `0.7.11.0` o superior; con una versión menor la
  Store no ofrece la actualización del vuelo.
- Para que el vuelo sirva de release candidate, crear el tag del siguiente
  release (`vX.Y.Z`), usar su artifact `msix-store` en el vuelo y, tras la QA,
  enviar ese mismo paquete como submission pública. No reutilizar el MSIX de
  una versión ya publicada.
- La identidad, el publisher y el PFN no cambian.

---

## 4. Checklist de QA de Windows

- [ ] Arranca desde Inicio o desde Store sin aviso de SAC/SmartScreen.
- [ ] Demo Mode: catálogo, película, serie, directo, reproducción, audio,
      subtítulos, pantalla completa y salida.
- [ ] Proveedor real: login, secciones, búsqueda, seguir viendo, Mi lista y
      directos. No pegar credenciales en la issue.
- [ ] Ventana: redimensionar, maximizar, restaurar, tamaño mínimo, varios
      monitores y escalado 100 % / 150 %.
- [ ] Ratón y teclado: hover, clic, rueda, Tab, atajos del reproductor y teclas
      multimedia.
- [ ] Reproducción: pausa, seek, volumen, pistas, banner de error, reintento y
      siguiente episodio.
- [ ] Persistencia: credenciales, progreso y estado de ventana tras reiniciar.
- [ ] Desinstalar, reinstalar y actualizar desde Store.
- [ ] Rendimiento: arranque, scroll y memoria (solo en hardware real).

---

## 5. Qué usar en cada momento

| Necesidad | Ruta |
|---|---|
| Iterar UI, navegación o ventana cada día | VM desechable |
| Probar reproducción y mandos sin SAC | VM desechable |
| Verificar la firma, la instalación y la actualización reales | Vuelo privado de Store |
| Comprobar que compila o que la UI no cambia | CI: `build-windows` y `test/screenshots` |
| Medir rendimiento o GPU real | PC físico con SAC desactivado o build de Store |

---

## 6. Referencias

- `docs/MICROSOFT_STORE_SUBMISSION.md`: envío y Partner Center.
- `docs/CERTIFICATION_NOTES.md`: notas para certificación.
- `scripts/qa/check-windows-sac.ps1`: estado de SAC.
- `scripts/qa/check-windows-package.ps1`: valida el MSIX antes de subirlo y el
  paquete firmado ya instalado.
- `scripts/qa/start-windows-qa-vm.ps1`: arranca la VM, sincroniza el árbol de
  trabajo y lanza la app desde el host.
- `scripts/qa/provision-windows-vm.ps1`: aprovisiona la VM desechable
  (SAC, modo desarrollador, relay del VM service, Git, Build Tools, Flutter).
