import Foundation
import Nucleo
import Observation

/// Lo que se está enseñando a pantalla completa.
struct Sesion: Identifiable, Equatable {
    let id = UUID()
    var leccion: Leccion
    /// La app que se iba a abrir. `nil` si la lección se pidió desde aquí.
    var app: AppVigilada?
}

@MainActor @Observable
final class Estado {
    /// Uno solo: lo usan las pantallas y la acción de Atajos, que corre en este mismo proceso.
    static let compartido = Estado()

    let biblioteca: Biblioteca
    private(set) var progreso: Progreso
    var sesion: Sesion?
    var falloAlGuardar = false
    private let almacen: Almacen

    private init() {
        guard let url = Bundle.main.url(forResource: "lecciones", withExtension: "json", subdirectory: "Contenido"),
              let datos = try? Data(contentsOf: url), let b = try? Biblioteca.leer(datos)
        else { fatalError("Falta el contenido de la app") }
        biblioteca = b
        var carpeta = URL.applicationSupportDirectory.appending(path: "Contragolpe")
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-limpio") { carpeta = URL.temporaryDirectory.appending(path: UUID().uuidString) }
        #endif
        almacen = Almacen(carpeta: carpeta)
        progreso = almacen.leer()
        #if DEBUG
        if args.contains("-ejemplo") { ponerEjemplo() }
        if let i = args.firstIndex(of: "-golpe"), i + 1 < args.count, let a = AppVigilada(rawValue: args[i + 1]) { recibir(a) }
        #endif
    }

    // MARK: Lecciones

    func empezar(_ l: Leccion? = nil) {
        guard let l = l ?? biblioteca.siguiente(progreso, ahora: .now) else { return }
        sesion = Sesion(leccion: l, app: nil)
    }

    func otra(tras l: Leccion) {
        guard let s = biblioteca.siguiente(progreso, ahora: .now, saltando: [l.id]) else { sesion = nil; return }
        sesion = Sesion(leccion: s, app: nil)
    }

    func contestar(_ l: Leccion, bien: Bool) { cambiar { $0.contestar(l.id, bien: bien, ahora: .now) } }

    // MARK: Apps vigiladas

    /// Con todos los temas desactivados no hay nada que enseñar, y la red social se abre como siempre.
    var hayLecciones: Bool { biblioteca.siguiente(progreso, ahora: .now) != nil }

    func hayPase(_ app: AppVigilada) -> Bool { progreso.hayPase(app, ahora: .now) }

    func recibir(_ app: AppVigilada) {
        let aMedias = sesion?.app == app && progreso.sinDecidir(app)
        cambiar { $0.recibir(app, ahora: .now) }
        // Una lección a medias para esa app sigue donde estaba. Si ya se decidió, su despedida puede seguir
        // en pantalla desde la última vez: hay que cambiarla por otra lección.
        if aMedias { return }
        let anterior = sesion.map { [$0.leccion.id] } ?? []
        sesion = biblioteca.siguiente(progreso, ahora: .now, saltando: Set(anterior)).map { Sesion(leccion: $0, app: app) }
    }

    func decidir(entrar: Bool, app: AppVigilada) { cambiar { $0.decidir(entrar: entrar, app: app, ahora: .now) } }

    // MARK: Ajustes

    func activar(_ tema: Tema, _ si: Bool) {
        cambiar { if si { $0.temasFuera.remove(tema.id) } else { $0.temasFuera.insert(tema.id) } }
    }
    func ponerPase(_ minutos: Int) { cambiar { $0.minutosDePase = minutos } }
    func ponerMeta(_ n: Int) { cambiar { $0.meta = n } }

    func borrarTodo() {
        do { try almacen.borrar(); progreso = Progreso() } catch { falloAlGuardar = true }
    }

    private func cambiar(_ f: (inout Progreso) -> Void) {
        var p = progreso
        f(&p)
        guard p != progreso else { return }
        progreso = p
        do { try almacen.guardar(p) } catch { falloAlGuardar = true }
    }

    #if DEBUG
    /// Una semana de uso inventada, para las capturas.
    private func ponerEjemplo() {
        var p = Progreso()
        for (i, l) in biblioteca.lecciones.enumerated() where i % 3 == 0 {
            p.contestar(l.id, bien: true, ahora: .now.addingTimeInterval(-86_400 * Double(1 + i % 6)))
        }
        for l in biblioteca.lecciones.suffix(3) { p.contestar(l.id, bien: true, ahora: .now) }
        for i in (0..<18).reversed() {
            let app = AppVigilada.otra
            let f = Date.now.addingTimeInterval(-Double(i) * 30_000)
            p.recibir(app, ahora: f); p.decidir(entrar: i % 3 == 1, app: app, ahora: f)
        }
        p.pases = [:]
        progreso = p
    }
    #endif
}
