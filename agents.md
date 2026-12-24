# agents.md — OpenParsec Custom Touch Gaming Edition

## Propósito
Extensión del cliente Parsec para iOS (OpenParsec) con un HUD de controles táctiles optimizado para gaming (joystick WASD continuo, botones virtuales, perfiles, editor visual, etc.). Conservar todas las funcionalidades originales del proyecto base.

## Repositorio base
- URL: https://github.com/hugeBlack/OpenParsec (GitHub resuelve a `NearFrame/OpenParsec`; mismo proyecto, misma rama `main`)
- Licencia: **GPL-3.0** (`LICENSE`). Cualquier fork/derivado debe mantener GPL-3.0.
- El framework `Frameworks/ParsecSDK.framework` es un **submodule git** (`MalfoyJW/parsec-sdk`, rama `sdk/ios/ParsecSDK.framework`). Clonar SIEMPRE con `--recursive`. No se incluye el fuente del SDK en este repo (propietario de Parsec).

## Entorno de este agente
- Plataforma: Windows (win32), sin Xcode, sin dispositivo iOS, sin simulador.
- No se puede compilar, firmar ni generar IPA localmente. La compilación verificable la hace GitHub Actions (runner macOS, Xcode 26.2) o el usuario en su Mac.
- Último paso completado: **análisis remoto completo del repositorio** + clone local con submódulo. Repositorio en `c:\Users\Ocho\Documents\Proyectos\OpenParsec\repo`.

## Arquitectura identificada (verificar antes de tocar)

| Capa | Archivo | Responsabilidad |
|------|---------|-----------------|
| Punto de entrada | `OpenParsec/AppDelegate.swift` | `@main`, ciclo de vida, `CParsec.destroy()` al terminar |
| Delegate de escena | `OpenParsec/SceneDelegate.swift` | Ventana principal (`ContentView`), `sendReleaseMessage()` en resign/disconnect |
| Vista raíz | `OpenParsec/ContentView.swift` | `ViewType`: login / main / **parsec** (stream) / test |
| Navegación/hosts | `OpenParsec/MainView.swift` | Lista de hosts, conexión → `ParsecBackgroundManager.connectionDidGoLive` → `.parsec` |
| Streaming | `OpenParsec/ParsecView.swift` | SwiftUI, `ZStack` con `UIViewControllerWrapper` (stream), overlays de estado, menú |
| Controlador de stream | `OpenParsec/ParsecViewController.swift` | UIViewController, scroll view, render GLK/Metal, cursor, ratón táctil, gamepad, `keysPaused` |
| Puentes a SDK | `OpenParsec/CParsec.swift` | Wrapper estático Swift sobre funciones C del SDK |
| Puente SDK impl | `OpenParsec/ParsecSDKBridge.swift` | Llama `ParsecClientSendMessage` del SDK C |
| Teclas | `OpenParsec/KeyCodeTranslators.swift` | HID usage → ParsecKeycode (W=26, A=4, S=22, D=7; SHIFT=225, CTRL=224, LALT=226, LGUI=227…) |
| Ajustes | `OpenParsec/SettingsHandler.swift` / `SettingsStore` | UserDefaults singleton, propiedades estáticas `SettingsHandler.*` |
| Vista ajustes | `OpenParsec/SettingsView.swift` | UI de ajustes (toggles, sliders, pickers) |
| Audio | `OpenParsec/audio.c`, `audio.h` | Captura/envío de audio |
| Proyecto | `OpenParsec.xcodeproj/project.pbxproj` | Xcode 26.2, iOS 15.0, Swift 5.0, iPhone+iPad, `CODE_SIGN_STYLE = Automatic`, `DEVELOPMENT_TEAM = 3C3YHUUV75` (hardcodeado del autor original) |
| Info | `OpenParsec/Info.plist` | Orientaciones portrait+landscape, Local Network, background audio |
| CI | `.github/workflows/build.yml` | macOS `xcodebuild archive` sin firmar → Linux `ldid` fakesign → `.ipa` + `altstore.json` nightly |

## Cómo viajan los inputs al PC anfitrión (SDK de Parsec, ya implementado)
- **Teclado:** `CParsec.sendKeyboardMessage(keyCode: UInt32, pressed: Bool)` → SDK envía `MESSAGE_KEYBOARD` con `ParsecKeycode` y pressed/released. **Esta es la API que usa el joystick WASD.**
- **Ratón:** `sendMouseMessage`, `sendMouseClickMessage`, `sendMouseDelta`, `sendMousePosition`, `sendWheelMsg`.
- **Mando virtual:** `sendGameControllerButtonMessage`, `sendGameControllerAxisMessage`, `sendGameControllerStateMessage` (existe, pero juegos sin soporte de mando no reaccionan).
- **Protección existente contra teclas atascadas:** `SceneDelegate` llama `CParsec.sendReleaseMessage()` en `sceneWillResignActive`, `sceneDidBecomeActive`, `sceneDidDisconnect`. `ParsecViewController.disconnect()` también lo hace. `ParsecView` llama `parsecViewController.resetKeyState()` en reconexión.

## Reglas de oro (no negociables)
1. No reescribir el proyecto innecesariamente. Todo es aditivo.
2. Conservar login, conexión, streaming, audio, teclado y ratón originales.
3. Usar `InputStateManager` con conteo de referencias por **origen (source id)**: si dos controles mantienen la misma tecla, soltar uno no la libera hasta que el último origen la suelte.
4. `releaseAll()` ante: toque cancelado, control deshabilitado, cambio de perfil, apertura editor HUD, pérdida de foco, segundo plano, cambio de orientación, interrupción/desconexión de sesión.
5. Los controles ocultos no deben interceptar toques (`hitTest` passthrough).
6. Posiciones normalizadas para diseños en distintas resoluciones.
7. No añadir servicios de pago ni servidores externos.
8. Documentar limitaciones técnicas antes de continuar.

## Estado del avance (Act mode)
- **M0 (v0.1.0 — Base):** Completado. Repositorio clonado con submódulo SDK en `bb336699`. `agents.md`, `steps.md`, `changelog.md` creados en la raíz.
- **M1 (v0.2.0 — Joystick y movimiento):** Pendiente de implementación. Archivos nuevos propuestos:
  - `OpenParsec/HUD/InputStateManager.swift`
  - `OpenParsec/HUD/JoystickView.swift`
  - `OpenParsec/HUD/TouchHUDView.swift`
- Modificaciones propuestas: `SettingsHandler.swift`, `SettingsView.swift`, `ParsecView.swift`, `AppDelegate.swift`.
- Punto de integración en `ParsecView.swift`: `ZStack` línea ~364, justo después de `UIViewControllerWrapper(self.parsecViewController)` y antes de `ParsecStatusBar(...)`.

## Próximos pasos
1. Leer íntegro `OpenParsec/SettingsHandler.swift` y `OpenParsec/SettingsView.swift` (cuerpos truncados en vista remota).
2. Crear los 3 archivos de HUD y modificar los 4 archivos existentes.
3. Commitear, taguear y disparar GitHub Actions para generar el `.ipa`.
4. Probar en dispositivo real (AltStore / SideStore / LiveContainer / TrollStore).

## Limitaciones conocidas
- Sin Xcode/macOS aquí: no hay compilación local ni IPA.
- `DEVELOPMENT_TEAM` hardcodeado (`3C3YHUUV75`): el usuario debe poner su equipo o dejar signing automático al compilar localmente.
- iOS 26.1 no validado (no hay dispositivo). Deployment target del proyecto: iOS 15.0.
- El SDK de Parsec es submodule binario; requieren `--recursive` y conexión a github.com/MalfoyJW/parsec-sdk.

## Archivos de referencia
- `steps.md`: checklist paso a paso M0 y M1.
- `changelog.md`: versiones planeadas y cambios.