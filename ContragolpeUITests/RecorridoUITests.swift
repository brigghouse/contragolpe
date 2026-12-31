import XCTest

@MainActor
final class RecorridoUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }

    private func lanzar(_ extra: String...) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-limpio", "-AppleLanguages", "(es)", "-AppleLocale", "es_ES"] + extra
        app.launch()
        return app
    }
    private func foto(_ nombre: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = nombre; a.lifetime = .keepAlways; add(a)
    }
    private func que(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func toca(_ app: XCUIApplication, _ id: String, bajando: Int = 0) {
        let e = que(app, id)
        // En una lista larga, lo de abajo no existe hasta que se baja.
        if bajando == 0 { XCTAssertTrue(e.waitForExistence(timeout: 20), "No sale \(id)") }
        for _ in 0..<bajando where !(e.exists && e.isHittable) { app.swipeUp() }
        XCTAssertTrue(e.waitForExistence(timeout: 5), "No sale \(id) al bajar")
        e.tap()
    }
    private func leer(_ app: XCUIApplication, _ nombre: String? = nil) {
        var n = 0
        while !que(app, "respuesta.buena").exists, n < 7 {
            if let nombre { foto("\(nombre) \(n)") }
            toca(app, "leccion.seguir"); n += 1
        }
        XCTAssertTrue(que(app, "respuesta.buena").waitForExistence(timeout: 5))
    }

    func testBienvenidaYUnaLeccion() {
        let app = lanzar()
        XCTAssertTrue(que(app, "bienvenida.ver").waitForExistence(timeout: 30))
        foto("bienvenida")
        toca(app, "bienvenida.ver")
        XCTAssertTrue(que(app, "hoy.empezar").waitForExistence(timeout: 10))
        foto("hoy vacio")
        toca(app, "hoy.empezar")
        leer(app, "leccion")
        foto("pregunta")
        toca(app, "respuesta.buena")
        XCTAssertTrue(que(app, "leccion.terminar").waitForExistence(timeout: 5))
        foto("respondida")
        toca(app, "leccion.terminar")
        XCTAssertTrue(app.staticTexts["1 de 5 lecciones"].waitForExistence(timeout: 10) || app.otherElements["Hoy llevas 1 lecciones de 5"].exists)
    }

    func testGolpeYNoEntrar() {
        let app = lanzar("-sinBienvenida", "-golpe", "instagram")
        XCTAssertTrue(que(app, "golpe.app").waitForExistence(timeout: 30))
        foto("golpe")
        leer(app)
        toca(app, "respuesta.otra")
        foto("golpe fallada")
        toca(app, "golpe.no")
        XCTAssertTrue(que(app, "golpe.cierre").waitForExistence(timeout: 5))
        foto("golpe parado")
        toca(app, "golpe.cerrar")
        XCTAssertTrue(que(app, "hoy.balance").waitForExistence(timeout: 10))
    }

    func testEntrarSinLeer() {
        let app = lanzar("-sinBienvenida", "-golpe", "tiktok")
        toca(app, "golpe.si")
        XCTAssertTrue(que(app, "golpe.cierre").waitForExistence(timeout: 10))
        foto("golpe dentro")
    }

    func testPantallas() {
        let app = lanzar("-sinBienvenida", "-ejemplo")
        XCTAssertTrue(que(app, "hoy.balance").waitForExistence(timeout: 30))
        foto("hoy")
        app.tabBars.buttons["Temas"].tap(); foto("temas")
        toca(app, "tema.dinero")
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 5)); sleep(1); foto("tema")
        app.tabBars.buttons["Guardia"].tap(); foto("guardia")
        toca(app, "guardia.probar", bajando: 3)
        XCTAssertTrue(que(app, "golpe.app").waitForExistence(timeout: 10))
    }

    func testOscuroYAjustes() {
        let app = lanzar("-sinBienvenida", "-ejemplo", "-oscuro")
        XCTAssertTrue(que(app, "hoy.balance").waitForExistence(timeout: 30))
        foto("oscuro hoy")
        toca(app, "hoy.ajustes")
        XCTAssertTrue(app.navigationBars["Ajustes"].waitForExistence(timeout: 10))
        foto("oscuro ajustes")
        // Es la última fila: hasta que se baja, no existe.
        toca(app, "ajustes.borrar", bajando: 4)
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
    }

    func testLetraEnorme() {
        let app = lanzar("-sinBienvenida", "-golpe", "youtube", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(que(app, "golpe.app").waitForExistence(timeout: 30))
        leer(app, "grande")
        foto("grande pregunta")
        toca(app, "respuesta.buena", bajando: 5)
        toca(app, "golpe.no")
        foto("grande cierre")
    }

    /// Las capturas de la ficha. Solo las hace el flujo `capturas`.
    func testTienda() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURAS_TIENDA"] == "1")
        let golpe = lanzar("-sinBienvenida", "-golpe", "otra")
        XCTAssertTrue(que(golpe, "golpe.app").waitForExistence(timeout: 60))
        foto("tienda-1-golpe")
        toca(golpe, "leccion.seguir"); toca(golpe, "leccion.seguir")
        sleep(1); foto("tienda-2-leccion")
        leer(golpe)
        toca(golpe, "respuesta.buena")
        XCTAssertTrue(que(golpe, "golpe.no").waitForExistence(timeout: 5))
        sleep(1); foto("tienda-3-pregunta")
        golpe.terminate()

        let app = lanzar("-sinBienvenida", "-ejemplo")
        XCTAssertTrue(que(app, "hoy.balance").waitForExistence(timeout: 60))
        foto("tienda-5-hoy")
        app.tabBars.buttons["Temas"].tap()
        XCTAssertTrue(que(app, "tema.dinero").waitForExistence(timeout: 10))
        sleep(1); foto("tienda-4-temas")
        app.tabBars.buttons["Guardia"].tap()
        sleep(1); foto("tienda-6-guardia")
    }
}
