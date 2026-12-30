import SwiftUI
import UIKit

/// Cada tema es un cartel: un color plano y una tinta que se lee encima (contraste de 6:1 o más).
struct Cartel {
    let fondo: Color
    let tinta: Color

    static func de(_ tema: String) -> Cartel {
        switch tema {
        case "redes": Cartel(fondo: c(0xFFDD00), tinta: c(0x111111))
        case "mente": Cartel(fondo: c(0xFF6B45), tinta: c(0x111111))
        case "ciencia": Cartel(fondo: c(0x1B3FE0), tinta: .white)
        case "historia": Cartel(fondo: c(0x0B5D3B), tinta: .white)
        case "dinero": Cartel(fondo: c(0xBDEB4A), tinta: c(0x111111))
        case "seguridad": Cartel(fondo: c(0x141414), tinta: c(0xFFDD00))
        case "palabras": Cartel(fondo: c(0xFFA3C8), tinta: c(0x111111))
        default: Cartel(fondo: c(0x86D5FF), tinta: c(0x111111))
        }
    }

    private static func c(_ h: UInt32) -> Color {
        Color(red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255)
    }
}

extension Font {
    /// La letra de cartel: San Francisco estrecha y muy gruesa. Crece con el tamaño de texto del iPhone.
    static func cartel(_ estilo: Font.TextStyle) -> Font { .system(estilo, weight: .heavy).width(.condensed) }
}

/// Texto de cartel más grande que los estilos del sistema, pero que también crece con ellos.
struct TextoCartel: View {
    let texto: String
    @ScaledMetric(relativeTo: .largeTitle) private var medida: CGFloat
    init(_ texto: String, _ medida: CGFloat = 48) { self.texto = texto; _medida = ScaledMetric(wrappedValue: medida, relativeTo: .largeTitle) }

    var body: some View {
        Text(texto)
            .font(.system(size: min(medida, 76), weight: .heavy).width(.condensed))
            .lineSpacing(-2)
            .minimumScaleFactor(0.6)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct BotonLleno: ButtonStyle {
    let fondo: Color
    let tinta: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 56)
            .padding(.horizontal, 16)
            .background(fondo, in: .rect(cornerRadius: 14))
            .foregroundStyle(tinta)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
