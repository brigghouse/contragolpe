import SwiftUI

struct AjustesVista: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var cerrar
    @State private var preguntar = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Lecciones al día", selection: Binding(get: { estado.progreso.meta }, set: { estado.ponerMeta($0) })) {
                        ForEach([3, 5, 8], id: \.self) { Text("\($0)") }
                    }
                    Picker("Tiempo dentro", selection: Binding(get: { estado.progreso.minutosDePase }, set: { estado.ponerPase($0) })) {
                        ForEach([5, 10, 15, 30], id: \.self) { Text("\($0) min") }
                    }
                } footer: {
                    Text("Después de entrar en una app en guardia, durante ese tiempo no saldrá otra lección. No te echa al acabar.")
                }
                Section("Sobre el contenido") {
                    Text("Cada lección cita su fuente al final. Son resúmenes para despertar la curiosidad, no consejos de salud, legales ni de inversión.")
                    if let u = URL(string: "mailto:ian@brighousesec.com?subject=Contragolpe") { Link("Avisar de un error", destination: u) }
                }
                Section("Privacidad") {
                    Text("Sin cuenta, sin anuncios y sin conexión. Lo que haces se guarda solo en este iPhone.")
                    if let u = URL(string: "https://brigghouse.github.io/contragolpe/privacidad.html") { Link("Política de privacidad", destination: u) }
                    Text("Contragolpe es una app independiente. Los nombres de otras apps son de sus dueños y solo sirven para que elijas cuál poner en guardia.")
                }
                Section {
                    Button("Borrar mi progreso", role: .destructive) { preguntar = true }.accessibilityIdentifier("ajustes.borrar")
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Listo") { cerrar() } } }
            .alert("¿Borrar todo?", isPresented: $preguntar) {
                Button("Borrar", role: .destructive) { estado.borrarTodo() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se borran las lecciones vistas, los repasos y el recuento. No se puede deshacer.")
            }
        }
    }
}

struct BienvenidaVista: View {
    /// `true` si quiere poner ya una app en guardia.
    let seguir: (Bool) -> Void
    private let c = Cartel.de("redes")

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    TextoCartel("Las redes atacan. Tú, contragolpe.", 60).accessibilityAddTraits(.isHeader)
                    Text("Vas a abrir una red social sin pensarlo. Antes sale una lección de un minuto. Luego decides si entras.")
                    Text("Cinco al día y se acaba. Aquí no hay nada infinito.")
                }
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
                .padding(.top, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 10) {
                Button("Poner una app en guardia") { seguir(true) }.buttonStyle(BotonLleno(fondo: c.tinta, tinta: c.fondo))
                Button("Ver primero las lecciones") { seguir(false) }
                    .buttonStyle(BotonLleno(fondo: c.tinta.opacity(0.12), tinta: c.tinta)).accessibilityIdentifier("bienvenida.ver")
            }
            .padding(24)
        }
        .background(c.fondo.ignoresSafeArea())
        .foregroundStyle(c.tinta)
    }
}
