import SwiftUI

// MARK: - Hoja activa (qué editor se muestra)

enum HojaActiva: Identifiable {
    case nuevoEvento(Date)
    case editarEvento(Evento)
    case nuevaTarea(Date?)
    case editarTarea(Tarea)

    var id: String {
        switch self {
        case .nuevoEvento: return "nuevoEvento"
        case .editarEvento(let e): return "evento-\(e.id.uuidString)"
        case .nuevaTarea: return "nuevaTarea"
        case .editarTarea(let t): return "tarea-\(t.id.uuidString)"
        }
    }
}

struct HojaEditor: ViewModifier {
    @Binding var hoja: HojaActiva?

    func body(content: Content) -> some View {
        content.sheet(item: $hoja) { item in
            switch item {
            case .nuevoEvento(let dia):
                EditorEvento(evento: Evento.nuevo(en: dia), esNuevo: true)
            case .editarEvento(let e):
                EditorEvento(evento: e, esNuevo: false)
            case .nuevaTarea(let dia):
                EditorTarea(tarea: Tarea.nueva(para: dia), esNueva: true)
            case .editarTarea(let t):
                EditorTarea(tarea: t, esNueva: false)
            }
        }
    }
}

extension View {
    func hojaEditor(_ hoja: Binding<HojaActiva?>) -> some View {
        modifier(HojaEditor(hoja: hoja))
    }
}

// MARK: - Editor de evento

struct EditorEvento: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var evento: Evento
    private let esNuevo: Bool

    init(evento: Evento, esNuevo: Bool) {
        _evento = State(initialValue: evento)
        self.esNuevo = esNuevo
    }

    private var tituloVacio: Bool {
        evento.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Título del evento", text: $evento.titulo)
                    TextField("Notas", text: $evento.notas, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section {
                    Toggle("Todo el día", isOn: $evento.todoElDia.animation())
                    DatePicker("Fecha", selection: $evento.inicio, displayedComponents: .date)
                    if !evento.todoElDia {
                        DatePicker("Empieza", selection: $evento.inicio, displayedComponents: .hourAndMinute)
                        DatePicker("Termina", selection: $evento.fin, displayedComponents: .hourAndMinute)
                    }
                }

                Section("Categoría") {
                    SelectorCategoria(seleccion: $evento.categoria)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section {
                    Picker("Repetir", selection: $evento.repeticion) {
                        ForEach(Repeticion.allCases) { r in
                            Text(r.etiqueta).tag(r)
                        }
                    }
                    Picker("Aviso", selection: $evento.aviso) {
                        ForEach(Aviso.allCases) { a in
                            Text(a.etiqueta).tag(a)
                        }
                    }
                }

                if !esNuevo {
                    Section {
                        Button("Eliminar evento", role: .destructive) {
                            almacen.borrar(evento)
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(esNuevo ? "Nuevo evento" : "Editar evento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .fontWeight(.bold)
                        .disabled(tituloVacio)
                }
            }
            .onChange(of: evento.inicio) { nuevoInicio in
                if evento.fin <= nuevoInicio {
                    evento.fin = nuevoInicio.addingTimeInterval(3600)
                }
            }
        }
    }

    private func guardar() {
        let cal = Calendar.app
        var e = evento
        e.titulo = e.titulo.trimmingCharacters(in: .whitespacesAndNewlines)

        // Normaliza: inicio sin segundos y fin el mismo día que el inicio.
        e.inicio = cal.date(from: cal.dateComponents([.year, .month, .day, .hour, .minute], from: e.inicio)) ?? e.inicio
        if e.todoElDia {
            e.inicio = cal.startOfDay(for: e.inicio)
            e.fin = e.inicio.addingTimeInterval(3600)
        } else {
            let horaFin = cal.dateComponents([.hour, .minute], from: e.fin)
            var fin = cal.date(bySettingHour: horaFin.hour ?? 0, minute: horaFin.minute ?? 0, second: 0, of: e.inicio)
                ?? e.inicio.addingTimeInterval(3600)
            if fin <= e.inicio {
                fin = e.inicio.addingTimeInterval(3600)
            }
            e.fin = fin
        }

        almacen.guardar(e)
        dismiss()
    }
}

// MARK: - Editor de tarea

struct EditorTarea: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var tarea: Tarea
    @State private var tieneFecha: Bool
    @State private var fechaElegida: Date
    @State private var nuevaSubtarea = ""
    private let esNueva: Bool

    init(tarea: Tarea, esNueva: Bool) {
        _tarea = State(initialValue: tarea)
        _tieneFecha = State(initialValue: tarea.fecha != nil)
        _fechaElegida = State(initialValue: tarea.fecha ?? Tarea.siguienteHoraRedonda())
        self.esNueva = esNueva
    }

    private var tituloVacio: Bool {
        tarea.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("¿Qué tienes que hacer?", text: $tarea.titulo)
                    TextField("Notas", text: $tarea.notas, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section {
                    Toggle("Fecha límite", isOn: $tieneFecha.animation())
                    if tieneFecha {
                        DatePicker("Día", selection: $fechaElegida, displayedComponents: .date)
                        Toggle("Poner hora", isOn: $tarea.conHora.animation())
                        if tarea.conHora {
                            DatePicker("Hora", selection: $fechaElegida, displayedComponents: .hourAndMinute)
                        }
                        Toggle("Avisarme", isOn: $tarea.avisar)
                    }
                }

                Section("Prioridad") {
                    Picker("Prioridad", selection: $tarea.prioridad) {
                        ForEach(Prioridad.allCases) { p in
                            Text(p.nombre).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Categoría") {
                    SelectorCategoria(seleccion: $tarea.categoria)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Subtareas") {
                    ForEach($tarea.subtareas) { $sub in
                        HStack(spacing: 10) {
                            Button {
                                sub.hecha.toggle()
                            } label: {
                                Image(systemName: sub.hecha ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(sub.hecha ? Color.green : Color.secondary)
                            }
                            .buttonStyle(.plain)
                            TextField("Subtarea", text: $sub.titulo)
                        }
                    }
                    .onDelete { posiciones in
                        tarea.subtareas.remove(atOffsets: posiciones)
                    }

                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundStyle(Theme.accent)
                        TextField("Añadir subtarea", text: $nuevaSubtarea)
                            .onSubmit(agregarSubtarea)
                    }
                }

                if !esNueva {
                    Section {
                        Button("Eliminar tarea", role: .destructive) {
                            almacen.borrar(tarea)
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(esNueva ? "Nueva tarea" : "Editar tarea")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .fontWeight(.bold)
                        .disabled(tituloVacio)
                }
            }
        }
    }

    private func agregarSubtarea() {
        let texto = nuevaSubtarea.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !texto.isEmpty else { return }
        tarea.subtareas.append(Subtarea(titulo: texto))
        nuevaSubtarea = ""
    }

    private func guardar() {
        let cal = Calendar.app
        var t = tarea
        t.titulo = t.titulo.trimmingCharacters(in: .whitespacesAndNewlines)

        let pendiente = nuevaSubtarea.trimmingCharacters(in: .whitespacesAndNewlines)
        if !pendiente.isEmpty {
            t.subtareas.append(Subtarea(titulo: pendiente))
        }
        t.subtareas.removeAll { $0.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if tieneFecha {
            if t.conHora {
                t.fecha = cal.date(from: cal.dateComponents([.year, .month, .day, .hour, .minute], from: fechaElegida)) ?? fechaElegida
            } else {
                t.fecha = cal.startOfDay(for: fechaElegida)
            }
        } else {
            t.fecha = nil
            t.conHora = false
            t.avisar = false
        }

        almacen.guardar(t)
        dismiss()
    }
}
