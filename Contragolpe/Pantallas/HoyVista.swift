import Nucleo
import SwiftUI

struct HoyVista: View {
    let irAGuardia: () -> Void
    @Environment(Estado.self) private var estado
    @State private var ajustes = false

    private var hechas: Int { estado.progreso.hechas(el: .now) }
    private var meta: Int { estado.progreso.meta }
    private var siguiente: Leccion? { estado.biblioteca.siguiente(estado.progreso, ahora: .now) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    if hechas >= meta { basta } else if let l = siguiente { portada(l) } else { sinTemas }
                    marcador
                    semana
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .navigationTitle("Hoy")
            .toolbar {
                Button("Ajustes", systemImage: "gearshape") { ajustes = true }.accessibilityIdentifier("hoy.ajustes")
            }
            .sheet(isPresented: $ajustes) { AjustesVista() }
        }
    }

    private func portada(_ l: Leccion) -> some View {
        let c = Cartel.de(l.tema)
        return Button { estado.empezar(l) } label: {
            VStack(alignment: .leading, spacing: 20) {
                Text(estado.progreso.repasos[l.id] == nil ? (estado.biblioteca.tema(l.tema)?.nombre ?? "") : "Repaso").font(.headline)
                TextoCartel(l.titulo, 50).multilineTextAlignment(.leading)
                Spacer(minLength: 24)
                HStack {
                    Text("Un minuto").font(.headline)
                    Spacer()
                    Image(systemName: "arrow.right").font(.title2.weight(.heavy))
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, minHeight: 340, alignment: .leading)
            .background(c.fondo, in: .rect(cornerRadius: 24))
            .foregroundStyle(c.tinta)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("hoy.empezar")
    }

    /// Lo contrario de un muro sin fin: aquí se acaba.
    private var basta: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextoCartel("Por hoy, ya está.", 50)
            Text("Has hecho \(hechas) lecciones. Mañana habrá más.").font(.title3.weight(.semibold))
            Spacer(minLength: 24)
            Button { estado.empezar() } label: { Text("Hacer una más").font(.headline).frame(minHeight: 44).contentShape(.rect) }
                .accessibilityIdentifier("hoy.unaMas")
        }
        .padding(22)
        .frame(maxWidth: .infinity, minHeight: 300, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 24))
        .accessibilityIdentifier("hoy.basta")
    }

    private var sinTemas: some View {
        ContentUnavailableView("No hay temas elegidos", systemImage: "square.stack", description: Text("Activa alguno en la pestaña Temas."))
    }

    private var marcador: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(min(hechas, meta)) de \(meta) lecciones").font(.headline)
            HStack(spacing: 6) {
                ForEach(0..<meta, id: \.self) { i in
                    Capsule().fill(i < hechas ? Color.primary : Color.primary.opacity(0.15)).frame(height: 10)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hoy llevas \(hechas) lecciones de \(meta)")
    }

    @ViewBuilder private var semana: some View {
        let b = estado.progreso.balance(dias: 7, ahora: .now)
        if b.intentos == 0 {
            Button(action: irAGuardia) {
                HStack(spacing: 14) {
                    Image(systemName: "shield").font(.title2)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Pon una app en guardia").font(.headline)
                        Text("Al abrirla, saldrá antes una lección.").font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("hoy.guardia")
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("Últimos siete días").font(.headline)
                TextoCartel("\(b.parados) de \(b.intentos)", 56)
                Text("Veces que ibas a abrir una app en guardia y lo dejaste.").foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("hoy.balance")
        }
    }
}
