import Foundation
import Testing
@testable import Nucleo

private let raiz = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Madrid")!; return c }
private let hoy = Date(timeIntervalSince1970: 1_798_632_000)
private func dentro(_ dias: Double) -> Date { hoy.addingTimeInterval(dias * 86_400) }
private func biblioteca() throws -> Biblioteca {
    try .leer(Data(contentsOf: raiz.appendingPathComponent("Contragolpe/Contenido/lecciones.json")))
}

@Test func elContenidoSeLeeYCuadra() throws {
    let b = try biblioteca()
    #expect(b.temas.count >= 8 && b.lecciones.count >= 48)
    for l in b.lecciones {
        #expect(b.tema(l.tema) != nil)
        #expect(!l.fuentes.isEmpty)
        for f in l.fuentes { if let e = f.enlace { #expect(URL(string: e)?.scheme == "https", "\(l.id): \(e)") } }
        #expect(l.pregunta.respuestas(semilla: 7) == l.pregunta.respuestas(semilla: 7))
        #expect(Set(l.pregunta.respuestas(semilla: 7)).count == 3)
    }
}

@Test func acertarAlejaYFallarAcerca() {
    var p = Progreso()
    p.contestar("a", bien: true, ahora: hoy, calendario: cal)
    #expect(p.repasos["a"]?.caja == 0)
    p.contestar("a", bien: true, ahora: hoy, calendario: cal)
    #expect(p.repasos["a"]?.caja == 1)
    for _ in 0..<9 { p.contestar("a", bien: true, ahora: hoy, calendario: cal) }
    #expect(p.repasos["a"]?.caja == Repaso.esperas.count - 1)
    p.contestar("a", bien: false, ahora: hoy, calendario: cal)
    #expect(p.repasos["a"]?.caja == 0)
    #expect(p.hechas(el: hoy, calendario: cal) == 12)
}

@Test func primeroRepasosLuegoNuevasDeTemasDistintos() throws {
    let b = try biblioteca()
    var p = Progreso()
    let una = try #require(b.siguiente(p, ahora: hoy))
    p.contestar(una.id, bien: true, ahora: hoy, calendario: cal)
    let dos = try #require(b.siguiente(p, ahora: hoy))
    #expect(dos.tema != una.tema)
    #expect(b.siguiente(p, ahora: dentro(2))?.id == una.id)
    #expect(b.siguiente(p, ahora: dentro(2), saltando: [una.id])?.id != una.id)
    #expect(b.pendientesDeRepaso(p, ahora: dentro(2)) == 1)
}

@Test func conTodoVistoSiempreHayAlgo() throws {
    let b = try biblioteca()
    var p = Progreso()
    for l in b.lecciones { p.contestar(l.id, bien: true, ahora: hoy, calendario: cal) }
    #expect(b.siguiente(p, ahora: hoy) != nil)
    p.temasFuera = Set(b.temas.map(\.id))
    #expect(b.siguiente(p, ahora: hoy) == nil)
    p.temasFuera.remove("mundo")
    #expect(b.siguiente(p, ahora: hoy)?.tema == "mundo")
}

@Test func elPaseCaducaYSoloValeParaSuApp() {
    var p = Progreso()
    p.recibir(.instagram, ahora: hoy)
    #expect(!p.hayPase(.instagram, ahora: hoy))
    p.decidir(entrar: true, app: .instagram, ahora: hoy)
    #expect(p.hayPase(.instagram, ahora: hoy.addingTimeInterval(599)))
    #expect(!p.hayPase(.instagram, ahora: hoy.addingTimeInterval(601)))
    #expect(!p.hayPase(.tiktok, ahora: hoy))
}

@Test func trasDecidirLaSiguienteVezEsOtroIntento() {
    var p = Progreso()
    #expect(!p.sinDecidir(.instagram))
    p.recibir(.instagram, ahora: hoy)
    #expect(p.sinDecidir(.instagram) && !p.sinDecidir(.tiktok))
    p.recibir(.tiktok, ahora: hoy)
    #expect(p.sinDecidir(.instagram))
    p.decidir(entrar: false, app: .instagram, ahora: hoy)
    #expect(!p.sinDecidir(.instagram) && p.sinDecidir(.tiktok))
    p.recibir(.instagram, ahora: hoy)
    #expect(p.sinDecidir(.instagram))
}

@Test func elBalanceCuentaSoloLoDecidido() {
    var p = Progreso()
    p.recibir(.x, ahora: hoy); p.recibir(.x, ahora: hoy)
    #expect(p.golpes.count == 1)
    do { let b = p.balance(dias: 7, ahora: hoy, calendario: cal); #expect(b.intentos == 0 && b.parados == 0) }
    p.decidir(entrar: false, app: .x, ahora: hoy)
    p.recibir(.x, ahora: hoy); p.decidir(entrar: true, app: .x, ahora: hoy)
    do { let b = p.balance(dias: 7, ahora: hoy, calendario: cal); #expect(b.intentos == 2 && b.parados == 1) }
    do { let b = p.balance(dias: 7, ahora: dentro(8), calendario: cal); #expect(b.intentos == 0 && b.parados == 0) }
}

@Test func elAlmacenGuardaYApartaLoIlegible() throws {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let a = Almacen(carpeta: dir)
    var p = Progreso(); p.contestar("a", bien: true, ahora: hoy, calendario: cal); p.recibir(.reddit, ahora: hoy)
    try a.guardar(p)
    #expect(a.leer() == p)
    try Data("roto".utf8).write(to: dir.appendingPathComponent("progreso.json"))
    #expect(a.leer() == Progreso())
    #expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("progreso-ilegible.json").path))
    try a.borrar()
}
