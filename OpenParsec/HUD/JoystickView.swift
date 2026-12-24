import UIKit
import ParsecSDK

/// Código de tecla WASD según KeyCodeTranslators.swift (HID usage del SDK de Parsec).
private enum WASDKey: UInt32 {
    case w = 26
    case a = 4
    case s = 22
    case d = 7
}

/// Zona muerta por defecto (fracción del radio de la base, 0.0 - 1.0).
private let defaultDeadzone: Double = 0.20

/// Las 8 direcciones cardinales y diagonales, más el centro.
enum JoystickDirection: Int, CaseIterable {
    case center
    case north
    case northEast
    case east
    case southEast
    case south
    case southWest
    case west
    case northWest
}

/// Vista del joystick táctil. Usa UIKit (no gestos de SwiftUI) para soportar
/// multitouch independiente y permitir que toques fuera de su área activa
/// pasen al streaming debajo.
final class JoystickBaseView: UIView {

    // MARK: - Configuración

    var deadzone: Double = defaultDeadzone
    var sensitivity: Double = 1.0
    var sourceId: String = "joystick.left"

    // MARK: - Subvistas

    private let baseView = UIView()
    private let knobView = UIView()

    // MARK: - Estado

    private var activeTouch: UITouch?
    private var baseCenter: CGPoint = .zero
    private var baseRadius: CGFloat = 0
    private var knobRadius: CGFloat = 0

    private var currentDirection: JoystickDirection = .center
    private var activeKeys: Set<WASDKey> = []

    /// Callback opcional para notificar cambios de dirección.
    var onDirectionChanged: ((JoystickDirection) -> Void)?

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        isUserInteractionEnabled = true
        isMultipleTouchEnabled = true
        exclusiveTouch = false   // permitir multitouch con otros controles (botones, etc.)
        backgroundColor = .clear

        baseView.backgroundColor = UIColor.white.withAlphaComponent(0.20)
        baseView.layer.borderWidth = 1
        baseView.layer.borderColor = UIColor.white.withAlphaComponent(0.40).cgColor
        addSubview(baseView)

        knobView.backgroundColor = UIColor.white.withAlphaComponent(0.60)
        knobView.layer.shadowColor = UIColor.black.cgColor
        knobView.layer.shadowOpacity = 0.3
        knobView.layer.shadowRadius = 4
        knobView.layer.shadowOffset = .zero
        addSubview(knobView)
    }

    override func layoutSubviews() {
        super.layoutSubviews()

        let size = min(bounds.width, bounds.height)
        baseRadius = size * 0.45
        knobRadius = size * 0.20
        baseCenter = CGPoint(x: bounds.midX, y: bounds.midY)

        baseView.frame = CGRect(
            x: baseCenter.x - baseRadius,
            y: baseCenter.y - baseRadius,
            width: baseRadius * 2,
            height: baseRadius * 2
        )
        baseView.layer.cornerRadius = baseRadius

        knobView.frame = CGRect(
            x: baseCenter.x - knobRadius,
            y: baseCenter.y - knobRadius,
            width: knobRadius * 2,
            height: knobRadius * 2
        )
        knobView.layer.cornerRadius = knobRadius

        if let touch = activeTouch {
            updateKnob(at: touch.location(in: self))
        } else {
            resetKnob(animated: false)
        }
    }

    // MARK: - Hit testing (passthrough fuera del joystick activo)

    /// Permite que los toques fuera del radio activo pasen al streaming debajo,
    /// para que el joystick no bloquee otros controles ni el juego.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if activeTouch == nil {
            let dx = point.x - baseCenter.x
            let dy = point.y - baseCenter.y
            let distance = sqrt(dx * dx + dy * dy)
            // margen de 20 puntos alrededor del radio base para facilitar el agarre
            if distance > baseRadius + 20 {
                return nil
            }
        }
        return super.hitTest(point, with: event)
    }

    // MARK: - Touches (seguimiento independiente de un solo dedo)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTouch == nil, let touch = touches.first else { return }
        activeTouch = touch
        updateKnob(at: touch.location(in: self))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        updateKnob(at: touch.location(in: self))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = activeTouch, touches.contains(touch) else { return }
        activeTouch = nil
        resetKnob()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard activeTouch != nil else { return }
        activeTouch = nil
        resetKnob()
    }

    // MARK: - Lógica interna

    private func updateKnob(at location: CGPoint) {
        let dx = location.x - baseCenter.x
        let dy = -(location.y - baseCenter.y)   // invertir Y: arriba es positivo
        let distance = sqrt(dx * dx + dy * dy)

        var normalized = distance / baseRadius
        if normalized > 1.0 { normalized = 1.0 }

        if normalized < deadzone {
            setDirection(.center)
            return
        }

        let sens = max(sensitivity, 0.1)
        normalized = pow(normalized, 1.0 / sens)

        var angle = atan2(dx, dy)
        if angle < 0 { angle += 2 * .pi }

        let newDirection = directionFromAngle(angle)
        setDirection(newDirection)

        let knobDistance = min(distance, baseRadius - knobRadius)
        let knobX = baseCenter.x + sin(angle) * knobDistance
        let knobY = baseCenter.y - cos(angle) * knobDistance  // desinvertir Y para pantalla
        knobView.center = CGPoint(x: knobX, y: knobY)
    }

    private func directionFromAngle(_ angle: CGFloat) -> JoystickDirection {
        let sector = Int((angle + .pi / 8) / (.pi / 4)) % 8
        switch sector {
        case 0: return .north
        case 1: return .northEast
        case 2: return .east
        case 3: return .southEast
        case 4: return .south
        case 5: return .southWest
        case 6: return .west
        case 7: return .northWest
        default: return .center
        }
    }

    private func setDirection(_ newDirection: JoystickDirection) {
        guard newDirection != currentDirection else { return }

        let oldKeys = activeKeys
        currentDirection = newDirection
        activeKeys = directionKeyMap[newDirection] ?? []

        for key in oldKeys where !activeKeys.contains(key) {
            InputStateManager.shared.keyUp(keyCode: key.rawValue, source: sourceId)
        }
        for key in activeKeys where !oldKeys.contains(key) {
            InputStateManager.shared.keyDown(keyCode: key.rawValue, source: sourceId)
        }

        onDirectionChanged?(newDirection)
    }

    private func resetKnob(animated: Bool = true) {
        let animations = {
            self.knobView.center = self.baseCenter
        }
        if animated {
            UIView.animate(withDuration: 0.15, delay: 0, options: [.curveEaseOut, .allowUserInteraction], animations: animations)
        } else {
            animations()
        }
        if currentDirection != .center {
            setDirection(.center)
        }
    }
}

// MARK: - Dirección → teclas (debe ir después de la clase para que directionKeyMap sea visible)

private let directionKeyMap: [JoystickDirection: Set<WASDKey>] = [
    .north:     [.w],
    .south:     [.s],
    .west:      [.a],
    .east:      [.d],
    .northEast: [.w, .d],
    .southEast: [.s, .d],
    .southWest: [.s, .a],
    .northWest: [.w, .a],
    .center:    []
]

// MARK: - SwiftUI integration

/// Wrapper de SwiftUI para JoystickBaseView.
struct JoystickRepresentable: UIViewRepresentable {
    @ObservedObject private var settings = SettingsStore.shared

    func makeUIView(context: Context) -> JoystickBaseView {
        let view = JoystickBaseView()
        view.sourceId = "joystick.left"
        view.deadzone = settings.touchHUDDeadzone
        view.sensitivity = settings.touchHUDSensitivity
        return view
    }

    func updateUIView(_ uiView: JoystickBaseView, context: Context) {
        uiView.deadzone = settings.touchHUDDeadzone
        uiView.sensitivity = settings.touchHUDSensitivity
    }
}