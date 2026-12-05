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

### 2.2 Desactivar SAC solo dentro de la VM

Windows Security → **App & browser control** → **Smart App Control settings** →
**Off**.

Es irreversible en esa VM. Es aceptable porque es desechable; si se rompe, se
restaura el snapshot o se recrea.

**Nunca hacerlo en el PC principal.**

### 2.3 Ejecutar Streamore

```powershell
git clone https://github.com/Glinbor10/streamore.git
cd streamore
flutter pub get
flutter run -d windows
```

Para probar el binario de release:

```powershell
flutter build windows --release
.\build\windows\x64\runner\Release\streamora.exe
```

### 2.4 Límites de la VM

- La GPU es virtual: sirve para UI, navegación, ventana y reproducción
  funcional, pero **no para medir rendimiento real** (FPS, 4K, consumo).
- El audio sale por el host; comprobar que no está silenciado.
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
