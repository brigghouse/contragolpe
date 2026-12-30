import Foundation

public struct Tema: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let nombre: String
    public let simbolo: String
}

public struct Carta: Codable, Hashable, Sendable {
    public let texto: String
    /// Una cifra corta que se lee antes que el texto.
    public let dato: String?
}

public struct Pregunta: Codable, Hashable, Sendable {
    public let texto: String
    public let correcta: String
    public let otras: [String]
    public let porque: String

    /// Las respuestas en un orden que depende de la semilla: el mismo mientras se contesta.
    public func respuestas(semilla: UInt64) -> [String] {
        var azar = Azar(semilla: semilla)
        return ([correcta] + otras).shuffled(using: &azar)
    }
}

public struct Fuente: Codable, Hashable, Sendable {
    public let texto: String
    public let enlace: String?
}

public struct Leccion: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let tema: String
    public let titulo: String
    public let cartas: [Carta]
    public let pregunta: Pregunta
    public let fuentes: [Fuente]
}

public struct Biblioteca: Codable, Sendable {
    public let temas: [Tema]
    public let lecciones: [Leccion]

    public init(temas: [Tema], lecciones: [Leccion]) { self.temas = temas; self.lecciones = lecciones }
    public static func leer(_ datos: Data) throws -> Biblioteca { try JSONDecoder().decode(Biblioteca.self, from: datos) }

    public func leccion(_ id: String) -> Leccion? { lecciones.first { $0.id == id } }
    public func tema(_ id: String) -> Tema? { temas.first { $0.id == id } }
    public func lecciones(de tema: String) -> [Leccion] { lecciones.filter { $0.tema == tema } }
}

/// Generador pequeño y repetible (SplitMix64).
public struct Azar: RandomNumberGenerator {
    private var estado: UInt64
    public init(semilla: UInt64) { estado = semilla }
    public mutating func next() -> UInt64 {
        estado &+= 0x9E37_79B9_7F4A_7C15
        var z = estado
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Las apps que se pueden vigilar. El esquema es la dirección que las abre.
public enum AppVigilada: String, Codable, CaseIterable, Sendable, Identifiable {
    case instagram, tiktok, x, youtube, facebook, threads, reddit, snapchat, otra
    public var id: String { rawValue }

    public var nombre: String {
        switch self {
        case .instagram: "Instagram"
        case .tiktok: "TikTok"
        case .x: "X"
        case .youtube: "YouTube"
        case .facebook: "Facebook"
        case .threads: "Threads"
        case .reddit: "Reddit"
        case .snapchat: "Snapchat"
        case .otra: "otra app"
        }
    }

    public var esquema: URL? {
        switch self {
        case .instagram: URL(string: "instagram://")
        case .tiktok: URL(string: "tiktok://")
        case .x: URL(string: "twitter://")
        case .youtube: URL(string: "youtube://")
        case .facebook: URL(string: "fb://")
        case .threads: URL(string: "barcelona://")
        case .reddit: URL(string: "reddit://")
        case .snapchat: URL(string: "snapchat://")
        case .otra: nil
        }
    }
}
