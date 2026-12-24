# steps.md — Hoja de ruta M0 + M1

Estado actual: **Act mode**. Repositorio clonado en `c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo` con submódulo SDK en `bb336699`. `agents.md`, `steps.md`, `changelog.md` creados. Último avance: análisis remoto completo + lectura local de `ParsecView.swift`.

## M0 — v0.1.0 — Base del proyecto

### M0.1 — Preparación del entorno
- [x] Activar modo Act.
- [x] Clonar repositorio con submódulos:
  ```bash
  git clone --recursive https://github.com/hugeBlack/OpenParsec.git 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo'
  ```
- [x] Verificar que `Frameworks/ParsecSDK.framework` se descargó (submodule en `bb336699`).
- [x] Verificar existencia de `OpenParsec.xcodeproj/project.pbxproj`.
- [x] Leer íntegro `OpenParsec/ParsecView.swift` localmente (cuerpo remoto truncado).
- [x] Verificar `OpenParsec/Info.plist`: `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, orientaciones portrait+landscape.
- [x] Verificar `.github/workflows/build.yml`: Xcode 26.2, `xcodebuild archive`, ldid fakesign, `.ipa`, `altstore.json`.
- [x] Crear `agents.md`, `steps.md`, `changelog.md` en la raíz del repositorio.

### M0.2 — Verificación de compilación (CI o Xcode del usuario)
- [ ] Hacer fork del repositorio en GitHub (usuario).
- [ ] Habilitar GitHub Actions en el fork.
- [ ] Pushear una rama sin cambios para disparar el workflow `build.yml`.
- [ ] Verificar que el job `build` genere el `.xcarchive` y el job `package` genere el `.ipa` fakesigned.
- [ ] (Opcional, si el usuario tiene Xcode) Abrir `OpenParsec.xcodeproj`, seleccionar equipo propio en Signing & Capabilities, compilar para simulador y dispositivo.

**DoD M0:** Repo clonado, submódulo SDK presente, CI compila y genera `.ipa`, documentación de bloqueos registrada.

---

## M1 — v0.2.0 — Joystick y movimiento táctil

### M1.1 — Gestor centralizado de inputs
- [ ] Crear `OpenParsec/HUD/InputStateManager.swift`:
  - Singleton `InputStateManager.shared`.
  - `pressedKeys: [UInt32: Set<String>]` (código de tecla → conjunto de orígenes activos).
  - `NSLock` para seguridad de subprocesos.
  - `keyDown(keyCode:source:)` → envía `CParsec.sendKeyboardMessage(keyCode:pressed:true)` solo si es el primer origen en presionar esa tecla.
  - `keyUp(keyCode:source:)` → envía `pressed:false` solo cuando el conjunto de orígenes queda vacío.
  - `release(source:)` → libera todas las teclas de ese origen.
  - `releaseAll()` → libera todo y vacía el diccionario.
  - Todas las llamadas al SDK en `DispatchQueue.main.async`.

### M1.2 — Joystick virtual WASD (UIKit)
- [ ] Crear `OpenParsec/HUD/JoystickView.swift`:
  - `UIView` con base y knob, `hitTest` sobrescrito para passthrough fuera de zona activa (no bloquear streaming).
  - Seguimiento independiente de `UITouch` (multitouch real).
  - Cálculo de 8 direcciones con zona muerta configurable (`deadzone`) y histeresis (no parpadeo cerca de límites).
  - Mapeo: N=W, S=S, W=A, E=D, NW=W+A, NE=W+D, SW=S+A, SE=S+D, centro=ninguna.
  - Eventos solo en cambio de dirección (no por frame): `keyDown` al entrar en zona, `keyUp` al salir.
  - Al soltar/cancelar toque: `keyUp` de todas sus teclas vía `InputStateManager`.
  - `JoystickRepresentable: UIViewRepresentable` para integrar en SwiftUI.
  - Sensibilidad configurable.

### M1.3 — Overlay HUD en la vista de streaming
- [ ] Crear `OpenParsec/HUD/TouchHUDView.swift`:
  - SwiftUI `View` de pantalla completa, fondo transparente.
  - Visible solo si `SettingsHandler.touchHUDEnabled == true` y hay sesión activa.
  - Joystick anclado inferior-izquierda respetando safe area (notch, Dynamic Island, indicador de inicio).
  - Resto de pantalla sin interceptar toques (deja pasar al streaming).

### M1.4 — Ajustes y persistencia básica
- [ ] Modificar `OpenParsec/SettingsHandler.swift`:
  - Registrar defaults: `touchHUDEnabled` (false), `touchHUDJoystickSide` (izquierda), `touchHUDDeadzone` (0.20), `touchHUDSensitivity` (1.0).
  - Propiedades estáticas `SettingsHandler.touchHUDEnabled`, etc.
- [ ] Modificar `OpenParsec/SettingsView.swift`:
  - Categoría "Controles táctiles": toggle HUD táctil, selector de lado, sliders de zona muerta y sensibilidad.

### M1.5 — Limpieza de teclas al cambiar de estado de la app
- [ ] Modificar `OpenParsec/AppDelegate.swift`:
  - Observadores `applicationDidEnterBackground` / `applicationWillEnterForeground` → `InputStateManager.shared.releaseAll()`.
  - (Refuerzo a lo que ya hace `SceneDelegate` con `sendReleaseMessage()`.)

### M1.6 — Integración del overlay
- [ ] Modificar `OpenParsec/ParsecView.swift`:
  - Añadir `TouchHUDView()` como overlay en el `ZStack` justo después de `UIViewControllerWrapper(self.parsecViewController)` y antes de `ParsecStatusBar(...)`, para que aparezca sobre el streaming pero debajo de menús y overlays de estado.

### M1.7 — Cierre y entrega
- [ ] Revisar `git diff` para confirmar que no se eliminó ni modificó funcionalidad original.
- [ ] Commitear cambios con mensaje descriptivo.
- [ ] Taguear versión `v0.2.0`.
- [ ] Disparar GitHub Actions para generar `.ipa`.
- [ ] Probar en dispositivo real (AltStore / SideStore / LiveContainer / TrollStore).

**DoD M1:**
- [ ] Joystick aparece sobre el streaming cuando está habilitado.
- [ ] Mantener arriba mantiene W; soltar libera W.
- [ ] Las 4 diagonales funcionan (W+A, W+D, S+A, S+D).
- [ ] Cambiar de dirección libera las teclas correctas sin pulsaciones redundantes.
- [ ] Zona muerta y histeresis funcionan.
- [ ] Multitouch: joystick + otro botón simultáneo sin cancelarse.
- [ ] App a segundo plano / desconexión libera todas las teclas (no hay teclas atascadas).
- [ ] Joystick ocultable desde ajustes; oculto no intercepta toques.
- [ ] Funcionalidades originales (login, streaming, audio, teclado, ratón) conservadas.

---

## Comandos útiles

```powershell
# Clonar con submódulos (obligatorio para el SDK)
git clone --recursive https://github.com/hugeBlack/OpenParsec.git 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo'

# Estado del submódulo
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' submodule status

# Ver cambios antes de commitear
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' status
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' diff --stat

# Crear rama para M1
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' checkout -b feature/m1-touch-joystick

# Commit y tag
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' add -A
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' commit -m "M1: joystick táctil WASD con InputStateManager y HUD overlay"
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' tag v0.2.0
git -C 'c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo' push origin feature/m1-touch-joystick --tags
```

## ¿Qué hacer si algo falla?
1. **El submódulo del SDK no baja:** verificar conexión a `github.com/MalfoyJW/parsec-sdk`; el submodule es `shallow = true`, rama `sdk/ios/ParsecSDK.framework`.
2. **CI falla en firmado:** el workflow usa `CODE_SIGN_IDENTITY=""` y `ldid -S` (fakesign). El IPA resultante no está firmado por Apple; requiere AltStore/SideStore/LiveContainer/TrollStore.
3. **`ParsecView.swift` no encaja con el overlay:** se ha leído localmente; el `ZStack` tiene `UIViewControllerWrapper` en línea 364, `ParsecStatusBar` en 368, overlays en zIndex 2 y 10. Insertar `TouchHUDView()` entre el stream y los overlays.
4. **Teclas atascadas tras prueba:** verificar que `InputStateManager.releaseAll()` se llama en `sceneWillResignActive`, `sceneDidEnterBackground`, `sceneDidDisconnect` y `disconnect()`.