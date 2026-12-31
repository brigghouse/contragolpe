import Nucleo
import SwiftUI

/// Cómo poner una red social en guardia con Atajos. La app no puede hacerlo sola: iOS pide que lo haga la persona.
struct GuardiaVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.openURL) private var abrir

    // Nombres comprobados en un iPhone 13 con iOS 26.6. El botón abre ya la lista de «Automatización personal».
    private let pasos = [
        "Toca «Abrir Atajos», aquí debajo. Si no sale la lista, toca «Nueva automatización» o «+». Baja hasta «App» y tócala.",
        "En «Seleccionar», marca una sola red social. Deja marcado «Se abre».",
        "Marca «Ejecutar inmediatamente» y toca «Siguiente».",
        "Toca «Crear nuevo atajo», busca «contragolpe» y elige «Dar un contragolpe».",
        "Toca «App» en la acción y elige la misma red social, u «Otra app» si no sale. Guarda con el tic azul.",
        "Abre la red social. Debería salir una lección.",
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Cuando vayas a abrir una red social, saldrá antes una lección de un minuto. Al acabar decides si entras o no.")
                }
                let vistas = ultimas
                if !vistas.isEmpty {
                    Section("En guardia") {
                        ForEach(vistas, id: \.app) { v in
                            LabeledContent(v.app == .otra ? "Otra app" : v.app.nombre) {
                                Text(v.fecha, format: .relative(presentation: .named))
                            }
                        }
                    }
                }
                Section {
                    ForEach(Array(pasos.enumerated()), id: \.offset) { i, p in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text("\(i + 1)").font(.cartel(.title2)).frame(minWidth: 22, alignment: .leading)
                            Text(p)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    Button("Abrir Atajos", systemImage: "arrow.up.forward.app") {
                        guard let directa = URL(string: "shortcuts://create-automation"), let atajos = URL(string: "shortcuts://") else { return }
                        abrir(directa) { bien in if !bien { abrir(atajos) } }
                    }
                    .accessibilityIdentifier("guardia.atajos")
                } header: {
                    Text("Cómo se pone")
                } footer: {
                    Text("Hay que repetirlo con cada app. Salta al tocar su icono o un enlace; si vuelves a ella desde el selector de apps, iOS no avisa. Los nombres pueden cambiar un poco según tu versión de iOS. Para quitarla, borra la automatización en Atajos.")
                }
                Section {
                    Button("Probar cómo queda") { estado.recibir(.otra) }.accessibilityIdentifier("guardia.probar")
                } footer: {
                    Text("Contragolpe no bloquea nada ni sabe qué haces en otras apps. Solo sabe que ha saltado la automatización que tú has creado.")
                }
            }
            .navigationTitle("Guardia")
        }
    }

    /// La última vez que saltó cada app.
    private var ultimas: [Golpe] {
        var u: [AppVigilada: Golpe] = [:]
        for g in estado.progreso.golpes { u[g.app] = g }
        return u.values.sorted { $0.fecha > $1.fecha }
    }
}
