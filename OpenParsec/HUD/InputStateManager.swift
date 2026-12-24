import Foundation
import ParsecSDK

/// Gestor centralizado de estado de inputs del teclado.
///
/// Evita KeyDown duplicados y KeyUp incorrectos cuando varios controles
/// comparten la misma tecla. Cada tecla se referencia por origen (source id):
/// si dos controles mantienen presionada la misma tecla, liberar uno no
/// libera la tecla hasta que el último origen la suelte.
///
/// Todas las llamadas al SDK se efectúan en el hilo principal.
final class InputStateManager {
    static let shared = InputStateManager()

    // código de tecla (ParsecKeycode / HID usage) -> conjunto de orígenes activos que la mantienen presionada
    private var pressedKeys: [UInt32: Set<String>] = [:]
    private let lock = NSLock()

    private init() {}

    /// Notifica que una tecla ha sido presionada por un origen dado.
    /// Solo envía KeyDown al host si es el primer origen en presionar esa tecla.
    func keyDown(keyCode: UInt32, source: String) {
        lock.lock()
        let sources = pressedKeys[keyCode, default: Set()]
        let wasEmpty = sources.isEmpty
        pressedKeys[keyCode] = sources.union([source])
        lock.unlock()

        guard wasEmpty else { return }

        DispatchQueue.main.async {
            CParsec.sendKeyboardMessage(keyCode: keyCode, pressed: true)
        }
    }

    /// Notifica que una tecla ha sido liberada por un origen dado.
    /// Solo envía KeyUp al host cuando el último origen la suelta.
    func keyUp(keyCode: UInt32, source: String) {
        lock.lock()
        var sources = pressedKeys[keyCode, default: Set()]
        sources.remove(source)
        if sources.isEmpty {
            pressedKeys.removeValue(forKey: keyCode)
        } else {
            pressedKeys[keyCode] = sources
        }
        let isLast = sources.isEmpty
        lock.unlock()

        guard isLast else { return }

        DispatchQueue.main.async {
            CParsec.sendKeyboardMessage(keyCode: keyCode, pressed: false)
        }
    }

    /// Libera todas las teclas asociadas a un origen dado.
    func release(source: String) {
        var keysToRelease: [UInt32] = []
        lock.lock()
        for (keyCode, sources) in pressedKeys where sources.contains(source) {
            keysToRelease.append(keyCode)
            var updated = sources
            updated.remove(source)
            if updated.isEmpty {
                pressedKeys.removeValue(forKey: keyCode)
            } else {
                pressedKeys[keyCode] = updated
            }
        }
        lock.unlock()

        for keyCode in keysToRelease {
            DispatchQueue.main.async {
                CParsec.sendKeyboardMessage(keyCode: keyCode, pressed: false)
            }
        }
    }

    /// Libera todas las teclas presionadas independientemente del origen.
    /// Se invoca ante interrupciones: segundo plano, desconexión, cancelación de toque, etc.
    func releaseAll() {
        var keysToRelease: [UInt32] = []
        lock.lock()
        keysToRelease = Array(pressedKeys.keys)
        pressedKeys.removeAll()
        lock.unlock()

        for keyCode in keysToRelease {
            DispatchQueue.main.async {
                CParsec.sendKeyboardMessage(keyCode: keyCode, pressed: false)
            }
        }
    }

    /// Devuelve true si la tecla está presionada por al menos un origen.
    func isPressed(keyCode: UInt32) -> Bool {
        lock.lock()
        let pressed = pressedKeys[keyCode, default: Set()].isEmpty == false
        lock.unlock()
        return pressed
    }
}