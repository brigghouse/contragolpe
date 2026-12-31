import Foundation

/// Cuándo toca volver a ver una lección.
public struct Repaso: Codable, Equatable, Sendable {
    public var caja: Int
    public var toca: Date
    /// Días de espera según las veces seguidas que se ha acertado.
    public static let esperas = [1, 3, 7, 21, 60]
}

/// Un intento de abrir una app vigilada.
public struct Golpe: Codable, Equatable, Sendable {
    public var app: AppVigilada
    public var fecha: Date
    /// `nil` hasta que la persona decide.
    public var entro: Bool?
}

public struct Progreso: Codable, Equatable, Sendable {
    public var repasos: [String: Repaso] = [:]
    /// Lecciones hechas cada día, con la fecha local como clave.
    public var porDia: [String: Int] = [:]
    public var golpes: [Golpe] = []
    /// Hasta cuándo se puede entrar en cada app sin que salte otra lección.
    public var pases: [String: Date] = [:]
    public var temasFuera: Set<String> = []
    public var minutosDePase = 10
    public var meta = 5

    public init() {}

    public static func clave(_ fecha: Date, _ calendario: Calendar = .current) -> String {
        let c = calendario.dateComponents([.year, .month, .day], from: fecha)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: Lecciones

    public mutating func contestar(_ id: String, bien: Bool, ahora: Date, calendario: Calendar = .current) {
        let antes = repasos[id]
        let caja = bien ? min((antes?.caja ?? -1) + 1, Repaso.esperas.count - 1) : 0
        let manana = calendario.startOfDay(for: ahora)
        let toca = calendario.date(byAdding: .day, value: Repaso.esperas[caja], to: manana) ?? ahora
        repasos[id] = Repaso(caja: caja, toca: toca)
        porDia[Self.clave(ahora, calendario), default: 0] += 1
    }

    public func hechas(el dia: Date, calendario: Calendar = .current) -> Int { porDia[Self.clave(dia, calendario)] ?? 0 }

    // MARK: Pases y golpes

    public func hayPase(_ app: AppVigilada, ahora: Date) -> Bool { (pases[app.rawValue] ?? .distantPast) > ahora }

    /// Apunta el intento. Dos seguidos sin decidir son el mismo.
    public mutating func recibir(_ app: AppVigilada, ahora: Date) {
        if let u = golpes.last, u.app == app, u.entro == nil { golpes[golpes.count - 1].fecha = ahora; return }
        golpes.append(Golpe(app: app, fecha: ahora, entro: nil))
        if golpes.count > 2000 { golpes.removeFirst(golpes.count - 2000) }
    }

    /// Ha saltado para esa app y aún no se ha elegido entre entrar y no entrar.
    public func sinDecidir(_ app: AppVigilada) -> Bool { golpes.last { $0.app == app }.map { $0.entro == nil } ?? false }

    public mutating func decidir(entrar: Bool, app: AppVigilada, ahora: Date) {
        if let i = golpes.lastIndex(where: { $0.app == app && $0.entro == nil }) { golpes[i].entro = entrar }
        if entrar { pases[app.rawValue] = ahora.addingTimeInterval(Double(minutosDePase) * 60) }
    }

    /// Intentos ya decididos en los últimos días: cuántos y en cuántos no se entró.
    public func balance(dias: Int, ahora: Date, calendario: Calendar = .current) -> (intentos: Int, parados: Int) {
        let desde = calendario.date(byAdding: .day, value: 1 - dias, to: calendario.startOfDay(for: ahora)) ?? ahora
        let suyos = golpes.filter { $0.fecha >= desde && $0.entro != nil }
        return (suyos.count, suyos.count { $0.entro == false })
    }
}

extension Biblioteca {
    /// Qué lección toca: primero un repaso vencido, luego una nueva del tema menos visto y, si no queda
    /// ninguna, la que antes toque repasar.
    public func siguiente(_ p: Progreso, ahora: Date, saltando: Set<String> = []) -> Leccion? {
        let activas = lecciones.filter { !p.temasFuera.contains($0.tema) }
        let posibles = activas.contains { !saltando.contains($0.id) } ? activas.filter { !saltando.contains($0.id) } : activas
        let vistas = posibles.compactMap { l in p.repasos[l.id].map { (l, $0.toca) } }.sorted { $0.1 < $1.1 }
        if let v = vistas.first, v.1 <= ahora { return v.0 }
        var cuenta: [String: Int] = [:]
        for l in lecciones where p.repasos[l.id] != nil { cuenta[l.tema, default: 0] += 1 }
        let nuevas = posibles.enumerated().filter { p.repasos[$0.element.id] == nil }
        if let n = nuevas.min(by: { (cuenta[$0.element.tema] ?? 0, $0.offset) < (cuenta[$1.element.tema] ?? 0, $1.offset) }) { return n.element }
        return vistas.first?.0
    }

    public func pendientesDeRepaso(_ p: Progreso, ahora: Date) -> Int {
        lecciones.count { !p.temasFuera.contains($0.tema) && (p.repasos[$0.id]?.toca ?? .distantFuture) <= ahora }
    }
}

/// Guarda el progreso en un fichero de la app, entero y de una vez.
public struct Almacen: Sendable {
    public let carpeta: URL
    public init(carpeta: URL) { self.carpeta = carpeta }
    private var fichero: URL { carpeta.appendingPathComponent("progreso.json") }

    public func leer() -> Progreso {
        guard let d = try? Data(contentsOf: fichero) else { return Progreso() }
        if let p = try? JSONDecoder().decode(Progreso.self, from: d) { return p }
        // Ilegible: se aparta en vez de pisarlo, por si se puede recuperar.
        let copia = carpeta.appendingPathComponent("progreso-ilegible.json")
        try? FileManager.default.removeItem(at: copia)
        try? FileManager.default.moveItem(at: fichero, to: copia)
        return Progreso()
    }

    public func guardar(_ p: Progreso) throws {
        try FileManager.default.createDirectory(at: carpeta, withIntermediateDirectories: true)
        try JSONEncoder().encode(p).write(to: fichero, options: .atomic)
    }

    public func borrar() throws {
        if FileManager.default.fileExists(atPath: carpeta.path) { try FileManager.default.removeItem(at: carpeta) }
    }
}
