import Nucleo
import SwiftUI

struct TemasVista: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(estado.biblioteca.temas) { t in
                        NavigationLink(value: t) { fila(t) }.buttonStyle(.plain).accessibilityIdentifier("tema.\(t.id)")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .navigationTitle("Temas")
            .navigationDestination(for: Tema.self) { TemaVista(tema: $0) }
        }
    }

    private func fila(_ t: Tema) -> some View {
        let c = Cartel.de(t.id)
        let todas = estado.biblioteca.lecciones(de: t.id)
        let vistas = todas.count { estado.progreso.repasos[$0.id] != nil }
        let fuera = estado.progreso.temasFuera.contains(t.id)
        return VStack(alignment: .leading, spacing: 18) {
            Image(systemName: t.simbolo).font(.title2.weight(.bold))
            HStack(alignment: .firstTextBaseline) {
                Text(t.nombre).font(.cartel(.title))
                Spacer(minLength: 8)
                Text(fuera ? "Desactivado" : "\(vistas)/\(todas.count)").font(.headline)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(c.fondo, in: .rect(cornerRadius: 18))
        .foregroundStyle(c.tinta)
        .opacity(fuera ? 0.5 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(t.nombre)
        .accessibilityValue(fuera ? "Desactivado" : "\(vistas) vistas de \(todas.count)")
    }
}

struct TemaVista: View {
    let tema: Tema
    @Environment(Estado.self) private var estado

    var body: some View {
        List {
            Section {
                Toggle("Incluir en mis lecciones", isOn: Binding(
                    get: { !estado.progreso.temasFuera.contains(tema.id) }, set: { estado.activar(tema, $0) }))
                    .tint(.green)
            }
            Section {
                ForEach(estado.biblioteca.lecciones(de: tema.id)) { l in
                    Button { estado.empezar(l) } label: {
                        HStack {
                            Text(l.titulo).multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            if estado.progreso.repasos[l.id] != nil {
                                Image(systemName: "checkmark").foregroundStyle(.secondary).accessibilityLabel("Vista")
                            }
                        }
                        .contentShape(.rect)
                    }
                    .accessibilityIdentifier("leccion.\(l.id)")
                }
            }
        }
        .navigationTitle(tema.nombre)
        .navigationBarTitleDisplayMode(.large)
    }
}
