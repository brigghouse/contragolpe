import Nucleo
import SwiftUI

/// Una lección a pantalla completa: cartas, pregunta y salida. Si venía de una red social, al final se decide.
struct LeccionVista: View {
    let sesion: Sesion
    @Environment(Estado.self) private var estado
    @Environment(\.openURL) private var abrir
    @Environment(\.dismiss) private var cerrar
    @State private var paso = 0
    @State private var elegida: String?
    @State private var cierre: Cierre?
    @State private var semilla = UInt64.random(in: 0 ... .max)

    enum Cierre { case fuera, dentro }

    private var l: Leccion { sesion.leccion }
    private var cartel: Cartel { .de(l.tema) }
    /// La portada, las cartas y la pregunta.
    private var pasos: Int { l.cartas.count + 2 }

    var body: some View {
        VStack(spacing: 0) {
            cabecera
            ScrollView {
                contenido
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.top, 28)
                    .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .id(cierre == nil ? paso : -1)
            pie
        }
        .background(cartel.fondo.ignoresSafeArea())
        .foregroundStyle(cartel.tinta)
        .tint(cartel.tinta)
        .sensoryFeedback(trigger: elegida) { _, n in n.map { $0 == l.pregunta.correcta ? .success : .error } }
    }

    private var nombreDeLaApp: String {
        guard let a = sesion.app, a != .otra else { return "la app" }
        return a.nombre
    }

    // MARK: Cabecera

    private var cabecera: some View {
        HStack(spacing: 14) {
            HStack(spacing: 4) {
                ForEach(0..<pasos, id: \.self) { i in
                    Capsule().fill(cartel.tinta.opacity(i <= paso ? 1 : 0.25)).frame(height: 5)
                }
            }
            .opacity(cierre == nil ? 1 : 0)
            .accessibilityElement()
            .accessibilityHidden(cierre != nil)
            .accessibilityLabel("Paso \(paso + 1) de \(pasos)")
            if sesion.app == nil {
                Button { cerrar() } label: { Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44) }
                    .accessibilityLabel("Cerrar la lección")
                    .accessibilityIdentifier("leccion.cerrar")
            } else {
                Color.clear.frame(width: 1, height: 44)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 4)
    }

    // MARK: Contenido

    @ViewBuilder private var contenido: some View {
        if let cierre {
            despedida(cierre)
        } else if paso == 0 {
            VStack(alignment: .leading, spacing: 18) {
                if let app = sesion.app {
                    Text(app == .otra ? "Ibas a abrir una app" : "Ibas a abrir \(app.nombre)").font(.headline)
                        .accessibilityIdentifier("golpe.app")
                } else if let t = estado.biblioteca.tema(l.tema) {
                    Label(t.nombre, systemImage: t.simbolo).font(.headline)
                }
                TextoCartel(l.titulo, 62).accessibilityAddTraits(.isHeader)
            }
        } else if paso <= l.cartas.count {
            let c = l.cartas[paso - 1]
            VStack(alignment: .leading, spacing: 14) {
                if let d = c.dato { TextoCartel(d, 84) }
                Text(c.texto).font(.title.weight(.semibold)).lineSpacing(3)
            }
            .accessibilityElement(children: .combine)
        } else {
            pregunta
        }
    }

    private var pregunta: some View {
        VStack(alignment: .leading, spacing: 20) {
            TextoCartel(l.pregunta.texto, 38).accessibilityAddTraits(.isHeader)
            VStack(spacing: 10) {
                ForEach(l.pregunta.respuestas(semilla: semilla), id: \.self) { r in respuesta(r) }
            }
            if elegida != nil {
                VStack(alignment: .leading, spacing: 10) {
                    Text(elegida == l.pregunta.correcta ? "Bien visto." : "La buena era otra. Volverá mañana.").font(.headline)
                    Text(l.pregunta.porque)
                    ForEach(l.fuentes, id: \.self) { f in
                        if let e = f.enlace, let u = URL(string: e) {
                            Link(destination: u) { Text("Fuente: \(f.texto)").underline().multilineTextAlignment(.leading) }
                        } else {
                            Text("Fuente: \(f.texto)")
                        }
                    }
                    .font(.footnote)
                }
                .accessibilityIdentifier("leccion.porque")
            }
        }
    }

    private func respuesta(_ r: String) -> some View {
        let buena = elegida != nil && r == l.pregunta.correcta
        let mala = elegida == r && !buena
        return Button {
            // VoiceOver puede pulsarla aunque no reciba toques: se contesta una sola vez.
            guard elegida == nil else { return }
            elegida = r
            estado.contestar(l, bien: r == l.pregunta.correcta)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(r).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                if buena { Image(systemName: "checkmark").fontWeight(.heavy).accessibilityHidden(true) }
                if mala { Image(systemName: "xmark").fontWeight(.heavy).accessibilityHidden(true) }
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(buena ? cartel.tinta : .clear, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(cartel.tinta, lineWidth: 2) }
            .foregroundStyle(buena ? cartel.fondo : cartel.tinta)
            .opacity(elegida == nil || buena || mala ? 1 : 0.55)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Sin `disabled`: apagaría los colores justo cuando hay que ver cuál era la buena.
        .allowsHitTesting(elegida == nil)
        .accessibilityRemoveTraits(elegida == nil ? [] : .isButton)
        .accessibilityIdentifier(r == l.pregunta.correcta ? "respuesta.buena" : "respuesta.otra")
        .accessibilityValue(buena ? "Correcta" : mala ? "Tu respuesta, incorrecta" : "")
    }

    @ViewBuilder private func despedida(_ f: Cierre) -> some View {
        let n = estado.progreso.balance(dias: 1, ahora: .now).parados
        VStack(alignment: .leading, spacing: 18) {
            switch f {
            case .fuera:
                TextoCartel("Esta la has ganado tú.", 62)
                Text(n == 1 ? "Es la primera de hoy. Bloquea el iPhone o vuelve a la pantalla de inicio."
                            : "Hoy ya van \(n). Bloquea el iPhone o vuelve a la pantalla de inicio.").font(.title3.weight(.semibold))
            case .dentro:
                TextoCartel("Ya puedes entrar.", 62)
                Text("Abre \(nombreDeLaApp) desde la pantalla de inicio. Durante \(estado.progreso.minutosDePase) minutos no saldrá otra lección.")
                    .font(.title3.weight(.semibold))
            }
        }
        .accessibilityIdentifier("golpe.cierre")
    }

    // MARK: Pie

    @ViewBuilder private var pie: some View {
        VStack(spacing: 10) {
            if cierre != nil {
                Button("Otra lección") { estado.otra(tras: l) }.buttonStyle(borde)
                Button("Cerrar") { cerrar() }.buttonStyle(lleno).accessibilityIdentifier("golpe.cerrar")
            } else if paso < pasos - 1 {
                Button("Seguir") { paso += 1 }.buttonStyle(lleno).accessibilityIdentifier("leccion.seguir")
                if sesion.app != nil { salidaRapida }
            } else if let app = sesion.app {
                if elegida != nil {
                    Button("No entrar") { salir(app) }.buttonStyle(lleno).accessibilityIdentifier("golpe.no")
                    Button(app == .otra ? "Entrar" : "Abrir \(app.nombre)") { entrar(app) }.buttonStyle(borde).accessibilityIdentifier("golpe.si")
                } else { salidaRapida }
            } else if elegida != nil {
                Button("Otra lección") { estado.otra(tras: l) }.buttonStyle(borde).accessibilityIdentifier("leccion.otra")
                Button("Terminar") { cerrar() }.buttonStyle(lleno).accessibilityIdentifier("leccion.terminar")
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    /// Nadie queda atrapado: se puede decidir sin acabar la lección.
    private var salidaRapida: some View {
        ViewThatFits(in: .horizontal) {
            HStack { botonesRapidos }
            VStack(spacing: 4) { botonesRapidos }
        }
        .font(.subheadline.weight(.semibold))
    }

    @ViewBuilder private var botonesRapidos: some View {
        if let app = sesion.app {
            // El marco va dentro del botón: fuera, solo responde el texto.
            Button { salir(app) } label: { Text("No entrar").frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect) }
                .accessibilityIdentifier("golpe.no")
            Button { entrar(app) } label: { Text("Entrar sin leer").frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect) }
                .accessibilityIdentifier("golpe.si")
        }
    }

    private var lleno: BotonLleno { BotonLleno(fondo: cartel.tinta, tinta: cartel.fondo) }
    private var borde: BotonLleno { BotonLleno(fondo: cartel.tinta.opacity(0.12), tinta: cartel.tinta) }

    private func salir(_ app: AppVigilada) {
        estado.decidir(entrar: false, app: app)
        cierre = .fuera
    }

    private func entrar(_ app: AppVigilada) {
        estado.decidir(entrar: true, app: app)
        cierre = .dentro
        // Si no se puede abrir desde aquí, la pantalla explica cómo seguir.
        if let u = app.esquema { abrir(u) }
    }
}
