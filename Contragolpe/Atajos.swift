import AppIntents
import Nucleo

enum AppEnAtajos: String, AppEnum {
    case instagram, tiktok, x, youtube, facebook, threads, reddit, snapchat, otra

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "App"
    static let caseDisplayRepresentations: [AppEnAtajos: DisplayRepresentation] = [
        .instagram: "Instagram", .tiktok: "TikTok", .x: "X", .youtube: "YouTube", .facebook: "Facebook",
        .threads: "Threads", .reddit: "Reddit", .snapchat: "Snapchat", .otra: "Otra app",
    ]
    var vigilada: AppVigilada { AppVigilada(rawValue: rawValue) ?? .otra }
}

/// La acción que se pone en la automatización «Cuando se abra Instagram».
/// Empieza sin mostrarse: si hay pase, acaba ahí y la red social se abre como siempre. Así, al volver
/// a ella desde Contragolpe no salta otra lección.
struct DarContragolpe: AppIntent {
    static let title: LocalizedStringResource = "Dar un contragolpe"
    static let description = IntentDescription("Pone una lección de un minuto antes de una red social. Úsala en una automatización de Atajos.")
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @Parameter(title: "App") var app: AppEnAtajos

    static var parameterSummary: some ParameterSummary { Summary("Dar un contragolpe antes de \(\.$app)") }

    @MainActor
    func perform() async throws -> some IntentResult {
        let estado = Estado.compartido
        guard !estado.hayPase(app.vigilada), estado.hayLecciones else { return .result() }
        if systemContext.currentMode.canContinueInForeground {
            try await continueInForeground(alwaysConfirm: false)
        }
        estado.recibir(app.vigilada)
        return .result()
    }
}

struct UnaLeccion: AppIntent {
    static let title: LocalizedStringResource = "Una lección"
    static let description = IntentDescription("Abre Contragolpe con una lección de un minuto.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    @MainActor
    func perform() async throws -> some IntentResult {
        Estado.compartido.empezar()
        return .result()
    }
}

struct AtajosDeContragolpe: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: UnaLeccion(), phrases: ["Una lección de \(.applicationName)", "Abre una lección en \(.applicationName)"],
                    shortTitle: "Una lección", systemImageName: "text.book.closed")
    }
}
