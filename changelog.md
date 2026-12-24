# Changelog

OpenParsec Custom Touch Gaming Edition — Versiones planeadas y cambios.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/).

## [Unreleased]

### Planeado — v0.2.0 (M1: Joystick y movimiento)
#### Añadido
- `OpenParsec/HUD/InputStateManager.swift`: gestor centralizado de inputs con conteo de referencias por origen (source id) y liberación segura de KeyDown/KeyUp.
- `OpenParsec/HUD/JoystickView.swift`: joystick virtual UIKit con 8 direcciones WASD, zona muerta configurable, histeresis, multitouch independiente y `UIViewRepresentable` para SwiftUI.
- `OpenParsec/HUD/TouchHUDView.swift`: overlay de pantalla completa sobre el streaming, joystick anclado inferior-izquierda con safe areas, ocultable desde ajustes.
- Interruptor "HUD táctil" en `SettingsHandler.swift` y `SettingsView.swift` (zona muerta, sensibilidad, lado).
- Limpieza de teclas (`releaseAll`) en segundo plano, desconexión y cambio de escena (`AppDelegate.swift`).

#### Cambiado
- `ParsecView.swift`: integración del overlay `TouchHUDView` sobre la vista de streaming.

#### Notas
- Todas las funcionalidades originales (login, conexión, streaming, audio, teclado, ratón, gamepad) se conservan sin modificación.
- Requiere Xcode 26.2 / iOS 15.0+ y el submodule `ParsecSDK.framework` (`--recursive`).

### Planeado — v0.1.0 (M0: Base del proyecto)
#### Añadido
- `agents.md`: guía de arquitectura para IAs futuras.
- `steps.md`: checklist paso a paso M0 y M1.
- `changelog.md`: este archivo.

#### Verificado (análisis remoto + clone local)
- Repositorio base: `hugeBlack/OpenParsec` (resuelto a `NearFrame/OpenParsec`, rama `main`).
- Licencia: GPL-3.0 (`LICENSE`).
- Submodule SDK: `Frameworks/ParsecSDK.framework` (`MalfoyJW/parsec-sdk`, `sdk/ios/ParsecSDK.framework`, commit `bb336699`).
- Build: Xcode 26.2, iOS 15.0, Swift 5.0, iPhone+iPad, `CODE_SIGN_STYLE = Automatic`.
- CI: `.github/workflows/build.yml` genera `.xcarchive` sin firmar y `.ipa` fakesigned vía `ldid`.
- API de inputs al host: `CParsec.sendKeyboardMessage(keyCode:pressed:)`, `sendMouseMessage*`, `sendGameController*`.
- Punto de integración HUD: `ParsecView.swift` `ZStack`, después de `UIViewControllerWrapper` (línea 364).

## Versiones futuras (planeadas, sin contenido aún)

### v0.3.0 (M2: HUD de teclado)
WASD virtual, ESC, F1–F12, modificadores, teclas especiales, botones de acciones, números, modos Momentary/Tap/Toggle, visibilidad por grupos e individual.

### v0.4.0 (M3: Editor visual)
Editor drag-and-drop, posiciones normalizadas, tamaño, opacidad, colores, etiquetas, duplicación, bloqueo, restauración, previsualización.

### v0.5.0 (M4: Perfiles)
Sistema de perfiles, persistencia JSON versionada, perfiles predeterminados, importación/exportación, cambio rápido, migraciones.

### v0.6.0 (M5: Ratón y cámara)
Movimiento relativo/absoluto, zona táctil de cámara, joystick secundario, LMB/RMB/MMB, scroll, sensibilidad, inversión de ejes, movimiento simultáneo.

### v0.7.0 (M6: Controles avanzados)
Botones personalizados, combinaciones de teclas, modificadores persistentes, feedback háptico, soporte opcional de mando virtual.

### v0.8.0 (M7: Optimización)
Optimización de inputs y rendering, pruebas de rendimiento, desconexión, multitouch, compatibilidad iPhone/iPad, regresión completa.

### v1.0.0 (M8: Release estable)
Documentación completa, release estable, IPA, configuraciones predeterminadas, guías de instalación y uso, changelog, pruebas finales.