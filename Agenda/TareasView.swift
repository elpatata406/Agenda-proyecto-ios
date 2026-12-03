import SwiftUI

enum FiltroTareas: String, CaseIterable, Identifiable {
    case pendientes, hoy, hechas

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .pendientes: return "Pendientes"
        case .hoy: return "Hoy"
        case .hechas: return "Hechas"
        }
    }
}

struct SeccionTareas: Identifiable {
    let id: String
    let titulo: String
    let icono: String
    let color: Color
    let tareas: [Tarea]
}

struct TareasView: View {
    @EnvironmentObject var almacen: Almacen
    @State private var filtro: FiltroTareas = .pendientes
    @State private var categoria: Categoria? = nil
    @State private var busqueda = ""
    @State private var hoja: HojaActiva?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                barraFiltros
                lista
            }
            .fondoApp()
            .navigationTitle("Tareas")
            .searchable(text: $busqueda, prompt: "Buscar tareas")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if filtro == .hechas && almacen.tareas.contains(where: { $0.hecha }) {
                        Button("Limpiar") { almacen.borrarCompletadas() }
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        hoja = .nuevaTarea(nil)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .hojaEditor($hoja)
        }
    }

    // MARK: - Filtros

    private var barraFiltros: some View {
        VStack(spacing: 10) {
            Picker("Filtro", selection: $filtro) {
                ForEach(FiltroTareas.allCases) { f in
                    Text(f.titulo).tag(f)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(nombre: "Todas", icono: "square.grid.2x2.fill", color: Theme.accent, activo: categoria == nil) {
                        categoria = nil
                    }
                    ForEach(Categoria.allCases) { c in
                        chip(nombre: c.nombre, icono: c.icono, color: c.color, activo: categoria == c) {
                            categoria = (categoria == c) ? nil : c
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 8)
    }

    private func chip(nombre: String, icono: String, color: Color, activo: Bool, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Label(nombre, systemImage: icono)
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .foregroundStyle(activo ? Color.white : color)
                .background(activo ? color : color.opacity(0.14), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Lista

    private var filtradas: [Tarea] {
        almacen.tareas.filter { t in
            let coincideCategoria = (categoria == nil) || (t.categoria == categoria)
            let coincideBusqueda = busqueda.isEmpty || t.titulo.localizedCaseInsensitiveContains(busqueda)
            return coincideCategoria && coincideBusqueda
        }
    }

    private var secciones: [SeccionTareas] {
        let ahora = Date()
        let lista = filtradas

        switch filtro {
        case .hechas:
            let hechas = lista
                .filter { $0.hecha }
                .sorted { ($0.completadaEl ?? Date.distantPast) > ($1.completadaEl ?? Date.distantPast) }
            if hechas.isEmpty { return [] }
            return [SeccionTareas(id: "hechas", titulo: "Completadas", icono: "checkmark.circle.fill", color: Color.green, tareas: hechas)]

        case .hoy:
            let deHoy = lista
                .filter { !$0.hecha && $0.venceHoy }
                .sorted(by: ordenarPorFecha)
            if deHoy.isEmpty { return [] }
            return [SeccionTareas(id: "hoy", titulo: "Para hoy", icono: "sun.max.fill", color: Theme.accent, tareas: deHoy)]

        case .pendientes:
            let pendientes = lista.filter { !$0.hecha }
            let vencidas = pendientes.filter { $0.estaVencida(ahora: ahora) }.sorted(by: ordenarPorFecha)
            let deHoy = pendientes.filter { !$0.estaVencida(ahora: ahora) && $0.venceHoy }.sorted(by: ordenarPorFecha)
            let proximas = pendientes
                .filter { !$0.estaVencida(ahora: ahora) && !$0.venceHoy && $0.fecha != nil }
                .sorted(by: ordenarPorFecha)
            let sinFecha = pendientes
                .filter { $0.fecha == nil }
                .sorted { $0.prioridad.orden < $1.prioridad.orden }

            var resultado: [SeccionTareas] = []
            if !vencidas.isEmpty {
                resultado.append(SeccionTareas(id: "vencidas", titulo: "Vencidas", icono: "exclamationmark.triangle.fill", color: Color.red, tareas: vencidas))
            }
            if !deHoy.isEmpty {
                resultado.append(SeccionTareas(id: "hoy", titulo: "Hoy", icono: "sun.max.fill", color: Theme.accent, tareas: deHoy))
            }
            if !proximas.isEmpty {
                resultado.append(SeccionTareas(id: "proximas", titulo: "Próximas", icono: "calendar", color: Theme.cielo, tareas: proximas))
            }
            if !sinFecha.isEmpty {
                resultado.append(SeccionTareas(id: "sinfecha", titulo: "Sin fecha", icono: "tray.fill", color: Color.secondary, tareas: sinFecha))
            }
            return resultado
        }
    }

    private var lista: some View {
        List {
            ForEach(secciones) { seccion in
                TituloSeccion(
                    texto: "\(seccion.titulo) · \(seccion.tareas.count)",
                    icono: seccion.icono,
                    color: seccion.color
                )
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 2, trailing: 16))

                ForEach(seccion.tareas) { t in
                    FilaTarea(tarea: t) { hoja = .editarTarea(t) }
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                almacen.borrar(t)
                            } label: {
                                Label("Borrar", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                almacen.alternar(t)
                            } label: {
                                Label(t.hecha ? "Reabrir" : "Hecha", systemImage: "checkmark")
                            }
                            .tint(Color.green)
                        }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .overlay {
            if secciones.isEmpty {
                EstadoVacio(
                    icono: filtro == .hechas ? "checkmark.seal" : "sparkles",
                    titulo: filtro == .hechas ? "Aún no hay tareas completadas" : "Todo en orden",
                    subtitulo: filtro == .hechas
                        ? "Las tareas que marques como hechas aparecerán aquí."
                        : "No tienes tareas pendientes con este filtro. Pulsa + para añadir una."
                )
            }
        }
    }
}
