import SwiftUI

/// Overlay de pantalla completa con el HUD de controles táctiles.
///
/// Se muestra sobre el streaming solo cuando `SettingsHandler.touchHUDEnabled` es true
/// y hay una sesión activa. El joystick ancla inferior-izquierda respetando las
/// áreas seguras del dispositivo (notch, Dynamic Island, indicador de inicio).
/// El resto de la pantalla permanece transparente y no intercepta toques.
struct TouchHUDView: View {
    @ObservedObject private var settings = SettingsStore.shared
    @State private var sessionActive: Bool = false

    var body: some View {
        Group {
            if settings.touchHUDEnabled && sessionActive {
                ZStack {
                    // Joystick principal: inferior izquierda
                    HStack(alignment: .bottom, spacing: 0) {
                        if SettingsHandler.touchHUDJoystickSide == "left" {
                            JoystickRepresentable()
                                .frame(width: 150, height: 150)
                                .padding(.leading, 30)
                                .padding(.bottom, 50)
                        }
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                    .edgesIgnoringSafeArea(.all)
                }
                .allowsHitTesting(true)
            }
        }
        .onAppear {
            sessionActive = ParsecBackgroundManager.shared.hasActiveConnection
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ParsecBackgroundDisconnect"))) { _ in
            sessionActive = false
        }
    }
}