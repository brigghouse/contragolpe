import SwiftUI

@main
struct ContragolpeApp: App {
    @State private var estado = Estado.compartido

    var body: some Scene {
        WindowGroup {
            RaizVista()
                .environment(estado)
                .tint(.primary)
                #if DEBUG
                .preferredColorScheme(ProcessInfo.processInfo.arguments.contains("-oscuro") ? .dark : nil)
                #endif
        }
    }
}

struct RaizVista: View {
    @Environment(Estado.self) private var estado
    @AppStorage("bienvenida") private var bienvenida = false
    @State private var pestana = Pestana.hoy

    enum Pestana: Hashable { case hoy, temas, guardia }

    private var sinBienvenida: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-sinBienvenida")
        #else
        false
        #endif
    }

    var body: some View {
        @Bindable var estado = estado
        TabView(selection: $pestana) {
            Tab("Hoy", systemImage: "arrow.uturn.right", value: Pestana.hoy) { HoyVista(irAGuardia: { pestana = .guardia }) }
            Tab("Temas", systemImage: "square.stack", value: Pestana.temas) { TemasVista() }
            Tab("Guardia", systemImage: "shield", value: Pestana.guardia) { GuardiaVista() }
        }
        .fullScreenCover(item: $estado.sesion) { s in LeccionVista(sesion: s).id(s.id) }
        .sheet(isPresented: Binding(get: { !bienvenida && !sinBienvenida && estado.sesion == nil }, set: { if !$0 { bienvenida = true } })) {
            BienvenidaVista { ir in
                bienvenida = true
                if ir { pestana = .guardia }
            }
            .interactiveDismissDisabled()
        }
        .alert("No se ha podido guardar", isPresented: $estado.falloAlGuardar) {
            Button("Vale", role: .cancel) {}
        } message: {
            Text("Puede que el iPhone esté sin espacio. Lo último que has hecho podría perderse.")
        }
    }
}
