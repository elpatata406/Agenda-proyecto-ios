import SwiftUI
import UIKit

// MARK: - Pantalla principal del gimnasio

struct GimnasioView: View {
    @EnvironmentObject var almacen: Almacen
    @State private var diaSeleccionado: Int = Calendar.app.component(.weekday, from: Date())
    @State private var editando: RutinaDia?
    @State private var entrenando: RutinaDia?
    @State private var plantillaElegida: Plantilla?

    private var hoySemana: Int { Calendar.app.component(.weekday, from: Date()) }
    private var rutinaSeleccionada: RutinaDia? { almacen.rutina(para: diaSeleccionado) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    banner
                    selectorDias
                    tarjetaRutina
                    historial
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .fondoApp()
            .navigationTitle("Gimnasio")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Section("Plantillas de semana") {
                            ForEach(Plantilla.allCases) { p in
                                Button(p.nombre) { plantillaElegida = p }
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(item: $editando) { r in
                EditorRutina(rutina: r)
            }
            .fullScreenCover(item: $entrenando) { r in
                EntrenamientoView(rutina: r)
            }
            .confirmationDialog(
                "¿Usar esta plantilla?",
                isPresented: Binding(
                    get: { plantillaElegida != nil },
                    set: { nuevo in
                        if !nuevo { plantillaElegida = nil }
                    }
                ),
                titleVisibility: .visible
            ) {
                Button("Reemplazar mi semana", role: .destructive) {
                    if let p = plantillaElegida {
                        almacen.reemplazarRutinas(p.rutinas())
                    }
                    plantillaElegida = nil
                }
                Button("Cancelar", role: .cancel) {
                    plantillaElegida = nil
                }
            } message: {
                Text("Se sustituirá tu plan semanal por «\(plantillaElegida?.nombre ?? "")». Tu historial de entrenos se conserva.")
            }
        }
    }

    // MARK: - Resumen de la semana

    private func volumenTexto(_ kg: Double) -> String {
        if kg >= 1000 {
            return String(format: "%.1f t", kg / 1000).replacingOccurrences(of: ".", with: ",")
        }
        return "\(Int(kg)) kg"
    }

    private func estadistica(valor: String, titulo: String) -> some View {
        VStack(spacing: 2) {
            Text(valor)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(titulo)
                .font(.caption)
                .opacity(0.85)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var banner: some View {
        let semana = almacen.entrenosDeLaSemana()
        let planificados = almacen.rutinas.filter { !$0.descanso && !$0.ejercicios.isEmpty }.count
        let series = semana.reduce(0) { $0 + $1.seriesHechas }
        let volumen = semana.reduce(0.0) { $0 + $1.volumenKg }
        let subtitulo = planificados == 0
            ? "Aún no tienes rutina planificada"
            : "\(semana.count) de \(planificados) entrenos hechos"

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Esta semana")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                    Text(subtitulo)
                        .font(.subheadline)
                        .opacity(0.9)
                }
                Spacer()
                Image(systemName: "dumbbell.fill")
                    .font(.system(size: 32))
                    .opacity(0.9)
            }
            HStack(spacing: 10) {
                estadistica(valor: "\(semana.count)", titulo: "Entrenos")
                estadistica(valor: "\(series)", titulo: "Series")
                estadistica(valor: volumenTexto(volumen), titulo: "Volumen")
            }
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .vidrioTinte(Theme.naranja, en: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.naranja.opacity(0.35), radius: 14, x: 0, y: 8)
    }

    // MARK: - Selector de días

    private var selectorDias: some View {
        HStack(spacing: 4) {
            ForEach(DiasSemana.orden, id: \.self) { dia in
                botonDia(dia)
            }
        }
        .tarjeta()
    }

    private func botonDia(_ dia: Int) -> some View {
        let rutina = almacen.rutina(para: dia)
        let seleccionado = dia == diaSeleccionado
        let esHoy = dia == hoySemana
        let hecho = almacen.entrenosDeLaSemana().contains {
            Calendar.app.component(.weekday, from: $0.fecha) == dia
        }

        let marca: (String, Color)
        if hecho {
            marca = ("checkmark.circle.fill", Color.green)
        } else if let r = rutina, r.descanso {
            marca = ("moon.zzz.fill", Color.secondary)
        } else if rutina != nil {
            marca = ("circle.fill", Theme.naranja)
        } else {
            marca = ("circle", Color.secondary.opacity(0.4))
        }

        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                diaSeleccionado = dia
            }
        } label: {
            VStack(spacing: 6) {
                Text(DiasSemana.inicial(dia))
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(seleccionado ? Color.white : (esHoy ? Theme.naranja : Color.primary))
                    .frame(width: 36, height: 36)
                    .background(
                        Circle().fill(
                            seleccionado
                                ? AnyShapeStyle(Theme.gradienteGym)
                                : AnyShapeStyle(esHoy ? Theme.naranja.opacity(0.15) : Color.clear)
                        )
                    )
                Image(systemName: marca.0)
                    .font(.system(size: 11))
                    .foregroundStyle(marca.1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Rutina del día seleccionado

    @ViewBuilder
    private var tarjetaRutina: some View {
        if let rutina = rutinaSeleccionada {
            if rutina.descanso {
                tarjetaDescanso(rutina)
            } else {
                tarjetaConEjercicios(rutina)
            }
        } else {
            tarjetaVacia
        }
    }

    private func tarjetaDescanso(_ rutina: RutinaDia) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 30))
                .foregroundStyle(Theme.lila)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(DiasSemana.nombre(rutina.diaSemana)): descanso")
                    .font(.system(.headline, design: .rounded))
                Text("Recuperar también es entrenar.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                editando = rutina
            } label: {
                Image(systemName: "pencil.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.naranja)
            }
            .buttonStyle(.plain)
        }
        .tarjeta()
    }

    private var tarjetaVacia: some View {
        VStack(spacing: 14) {
            EstadoVacio(
                icono: "figure.strengthtraining.traditional",
                titulo: "\(DiasSemana.nombre(diaSeleccionado)) sin plan",
                subtitulo: "Crea una rutina con tus ejercicios, series y repeticiones, o marca el día como descanso."
            )
            HStack(spacing: 10) {
                Button {
                    var r = RutinaDia()
                    r.diaSemana = diaSeleccionado
                    editando = r
                } label: {
                    Label("Crear rutina", systemImage: "plus")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(Color.white)
                        .vidrioTinte(Theme.naranja, en: RoundedRectangle(cornerRadius: 14, style: .continuous), interactivo: true)
                }
                .buttonStyle(.plain)

                Button {
                    var r = RutinaDia()
                    r.diaSemana = diaSeleccionado
                    r.descanso = true
                    r.nombre = "Descanso"
                    almacen.guardar(r)
                } label: {
                    Label("Descanso", systemImage: "moon.zzz.fill")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(Theme.lila)
                        .background(Theme.lila.opacity(0.15), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .tarjeta()
    }

    private func tarjetaConEjercicios(_ rutina: RutinaDia) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(DiasSemana.nombre(rutina.diaSemana))
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.naranja)
                    Text(rutina.nombre.isEmpty ? "Entrenamiento" : rutina.nombre)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                    Text("\(plural(rutina.ejercicios.count, "ejercicio", "ejercicios")) · \(rutina.totalSeries) series · ~\(rutina.minutosEstimados) min")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    editando = rutina
                } label: {
                    Image(systemName: "pencil.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Theme.naranja)
                }
                .buttonStyle(.plain)
            }

            if rutina.ejercicios.isEmpty {
                Text("Esta rutina aún no tiene ejercicios. Pulsa el lápiz para añadirlos.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Button {
                    entrenando = rutina
                } label: {
                    Label("Empezar entrenamiento", systemImage: "play.fill")
                        .font(.system(.headline, design: .rounded))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .foregroundStyle(Color.white)
                        .vidrioTinte(Theme.naranja, en: RoundedRectangle(cornerRadius: 16, style: .continuous), interactivo: true)
                }
                .buttonStyle(.plain)

                VStack(spacing: 0) {
                    ForEach(Array(rutina.ejercicios.enumerated()), id: \.element.id) { indice, ejercicio in
                        filaEjercicio(indice + 1, ejercicio)
                        if indice < rutina.ejercicios.count - 1 {
                            Divider().padding(.leading, 44)
                        }
                    }
                }
            }
        }
        .tarjeta()
    }

    private func filaEjercicio(_ numero: Int, _ ejercicio: Ejercicio) -> some View {
        HStack(spacing: 12) {
            Text("\(numero)")
                .font(.system(.footnote, design: .rounded).weight(.bold))
                .foregroundStyle(Theme.naranja)
                .frame(width: 30, height: 30)
                .background(Theme.naranja.opacity(0.14), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(ejercicio.nombre.isEmpty ? "Ejercicio" : ejercicio.nombre)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                Text(ejercicio.resumen)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            if ejercicio.descansoSeg > 0 {
                Label("\(ejercicio.descansoSeg) s", systemImage: "timer")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 9)
    }

    // MARK: - Historial

    private var historial: some View {
        VStack(spacing: 10) {
            TituloSeccion(texto: "Últimos entrenos", icono: "clock.arrow.circlepath")
            if almacen.entrenos.isEmpty {
                Text("Cuando termines un entrenamiento aparecerá aquí.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .tarjeta()
            } else {
                ForEach(Array(almacen.entrenos.prefix(6))) { e in
                    filaHistorial(e)
                }
            }
        }
    }

    private func filaHistorial(_ e: RegistroEntreno) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 0) {
                Text("\(Calendar.app.component(.day, from: e.fecha))")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                Text(Fmt.diaCorto.string(from: e.fecha).primeraMayuscula.prefix(3))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(e.nombreRutina.isEmpty ? "Entrenamiento" : e.nombreRutina)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                Text("\(formatoDuracion(TimeInterval(e.duracionSeg))) · \(e.seriesHechas)/\(e.seriesTotales) series · \(volumenTexto(e.volumenKg))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .tarjeta()
        .contextMenu {
            Button(role: .destructive) {
                almacen.borrar(e)
            } label: {
                Label("Borrar entreno", systemImage: "trash")
            }
        }
    }
}

// MARK: - Modo entrenamiento

struct EntrenamientoView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    let rutina: RutinaDia

    @State private var inicio = Date()
    @State private var hechas: [UUID: Set<Int>] = [:]
    @State private var pesos: [UUID: Double] = [:]
    @State private var descansoRestante = 0
    @State private var descansoTotal = 0
    @State private var guardarPesos = true
    @State private var confirmarSalir = false

    private let reloj = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var seriesHechas: Int {
        hechas.values.reduce(0) { $0 + $1.count }
    }

    private var seriesTotales: Int { rutina.totalSeries }

    private var progreso: CGFloat {
        seriesTotales == 0 ? 0 : CGFloat(seriesHechas) / CGFloat(seriesTotales)
    }

    private func peso(_ e: Ejercicio) -> Double {
        pesos[e.id] ?? e.pesoKg
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    cabecera
                    if descansoRestante > 0 {
                        tarjetaDescanso
                    }
                    ForEach(rutina.ejercicios) { e in
                        tarjetaEjercicio(e)
                    }
                    Toggle("Guardar los pesos en mi rutina", isOn: $guardarPesos)
                        .tint(Theme.naranja)
                        .tarjeta()
                    Button {
                        terminar()
                    } label: {
                        Label("Terminar entrenamiento", systemImage: "flag.checkered")
                            .font(.system(.headline, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(Color.white)
                            .vidrioTinte(Theme.naranja, en: RoundedRectangle(cornerRadius: 16, style: .continuous), interactivo: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(seriesHechas == 0)
                    .opacity(seriesHechas == 0 ? 0.5 : 1)
                }
                .padding(16)
            }
            .fondoApp()
            .navigationTitle(rutina.nombre.isEmpty ? "Entrenamiento" : rutina.nombre)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Salir") { confirmarSalir = true }
                }
            }
            .confirmationDialog("¿Salir del entrenamiento?", isPresented: $confirmarSalir, titleVisibility: .visible) {
                Button("Salir sin guardar", role: .destructive) { dismiss() }
                Button("Seguir entrenando", role: .cancel) {}
            }
        }
        .onReceive(reloj) { _ in
            if descansoRestante > 0 {
                descansoRestante -= 1
                if descansoRestante == 0 {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Piezas

    private var cabecera: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tiempo")
                        .font(.caption)
                        .opacity(0.85)
                    TimelineView(.periodic(from: inicio, by: 1)) { contexto in
                        Text(formatoDuracion(contexto.date.timeIntervalSince(inicio)))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Series")
                        .font(.caption)
                        .opacity(0.85)
                    Text("\(seriesHechas)/\(seriesTotales)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .monospacedDigit()
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.25))
                    Capsule()
                        .fill(Color.white)
                        .frame(width: geo.size.width * progreso)
                }
            }
            .frame(height: 8)
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .vidrioTinte(Theme.naranja, en: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.naranja.opacity(0.35), radius: 14, x: 0, y: 8)
    }

    private var tarjetaDescanso: some View {
        HStack(spacing: 14) {
            ZStack {
                AnilloProgreso(
                    progreso: descansoTotal == 0 ? 0 : Double(descansoRestante) / Double(descansoTotal),
                    relleno: Theme.naranja,
                    grosor: 7
                )
                Text("\(descansoRestante)")
                    .font(.system(.headline, design: .rounded).weight(.bold))
                    .monospacedDigit()
            }
            .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 2) {
                Text("Descansa")
                    .font(.system(.headline, design: .rounded))
                Text("Siguiente serie en \(descansoRestante) s")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Saltar") {
                descansoRestante = 0
            }
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundStyle(Theme.naranja)
        }
        .tarjeta()
    }

    private func tarjetaEjercicio(_ e: Ejercicio) -> some View {
        let completadas = hechas[e.id] ?? []
        let terminado = completadas.count >= e.series

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(e.nombre.isEmpty ? "Ejercicio" : e.nombre)
                        .font(.system(.headline, design: .rounded))
                    Text("\(e.series) × \(e.repeticiones) · descanso \(e.descansoSeg) s")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if terminado {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title3)
                        .foregroundStyle(Color.green)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 46), spacing: 8)], spacing: 8) {
                ForEach(0..<max(1, e.series), id: \.self) { i in
                    botonSerie(e, indice: i, hecha: completadas.contains(i))
                }
            }

            HStack(spacing: 10) {
                Image(systemName: "scalemass.fill")
                    .foregroundStyle(Theme.naranja)
                Text("\(formatoPeso(peso(e))) kg")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                Spacer()
                Button {
                    cambiarPeso(e, -2.5)
                } label: {
                    Image(systemName: "minus.circle.fill").font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.naranja)
                Button {
                    cambiarPeso(e, 2.5)
                } label: {
                    Image(systemName: "plus.circle.fill").font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.naranja)
            }

            if !e.notas.isEmpty {
                Text(e.notas)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .tarjeta()
    }

    private func botonSerie(_ e: Ejercicio, indice: Int, hecha: Bool) -> some View {
        Button {
            alternarSerie(e, indice)
        } label: {
            ZStack {
                Circle()
                    .fill(hecha ? AnyShapeStyle(Theme.gradienteGym) : AnyShapeStyle(Theme.naranja.opacity(0.12)))
                if hecha {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color.white)
                } else {
                    Text("\(indice + 1)")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.naranja)
                }
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Acciones

    private func alternarSerie(_ e: Ejercicio, _ indice: Int) {
        var conjunto = hechas[e.id] ?? []
        if conjunto.contains(indice) {
            conjunto.remove(indice)
        } else {
            conjunto.insert(indice)
            if e.descansoSeg > 0 {
                descansoTotal = e.descansoSeg
                descansoRestante = e.descansoSeg
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        hechas[e.id] = conjunto
    }

    private func cambiarPeso(_ e: Ejercicio, _ delta: Double) {
        pesos[e.id] = max(0, peso(e) + delta)
    }

    private func terminar() {
        var volumen = 0.0
        for e in rutina.ejercicios {
            let n = hechas[e.id]?.count ?? 0
            volumen += Double(n * e.repeticiones) * peso(e)
        }

        var registro = RegistroEntreno()
        registro.fecha = Date()
        registro.nombreRutina = rutina.nombre.isEmpty ? "Entrenamiento" : rutina.nombre
        registro.duracionSeg = Int(Date().timeIntervalSince(inicio))
        registro.seriesHechas = seriesHechas
        registro.seriesTotales = seriesTotales
        registro.volumenKg = volumen
        almacen.registrar(registro)

        if guardarPesos {
            var actualizada = rutina
            for i in actualizada.ejercicios.indices {
                if let p = pesos[actualizada.ejercicios[i].id] {
                    actualizada.ejercicios[i].pesoKg = p
                }
            }
            almacen.guardar(actualizada)
        }

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}

// MARK: - Editor de rutina

struct EditorRutina: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var rutina: RutinaDia
    @State private var nuevoEjercicio: Ejercicio?

    init(rutina: RutinaDia) {
        _rutina = State(initialValue: rutina)
    }

    private var existeEnAlmacen: Bool {
        almacen.rutinas.contains { $0.id == rutina.id }
    }

    private var sePuedeGuardar: Bool {
        rutina.descanso || !rutina.ejercicios.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Día", selection: $rutina.diaSemana) {
                        ForEach(DiasSemana.orden, id: \.self) { d in
                            Text(DiasSemana.nombre(d)).tag(d)
                        }
                    }
                    TextField("Nombre (p. ej. Pecho y tríceps)", text: $rutina.nombre)
                    Toggle("Día de descanso", isOn: $rutina.descanso.animation())
                } footer: {
                    Text("Si eliges un día que ya tiene rutina, esta la sustituirá.")
                }

                if !rutina.descanso {
                    Section("Ejercicios") {
                        ForEach($rutina.ejercicios) { $ej in
                            NavigationLink {
                                FormularioEjercicio(ejercicio: $ej)
                                    .navigationTitle("Ejercicio")
                                    .navigationBarTitleDisplayMode(.inline)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ej.nombre.isEmpty ? "Sin nombre" : ej.nombre)
                                        .font(.system(.body, design: .rounded).weight(.semibold))
                                    Text("\(ej.resumen) · descanso \(ej.descansoSeg) s")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { posiciones in
                            rutina.ejercicios.remove(atOffsets: posiciones)
                        }
                        .onMove { origen, destino in
                            rutina.ejercicios.move(fromOffsets: origen, toOffset: destino)
                        }

                        Button {
                            nuevoEjercicio = Ejercicio()
                        } label: {
                            Label("Añadir ejercicio", systemImage: "plus.circle.fill")
                        }
                    }
                }

                if existeEnAlmacen {
                    Section {
                        Button("Eliminar la rutina de este día", role: .destructive) {
                            almacen.borrar(rutina)
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(existeEnAlmacen ? "Editar rutina" : "Nueva rutina")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItemGroup(placement: .confirmationAction) {
                    if !rutina.descanso && !rutina.ejercicios.isEmpty {
                        EditButton()
                    }
                    Button("Guardar") { guardar() }
                        .fontWeight(.bold)
                        .disabled(!sePuedeGuardar)
                }
            }
            .sheet(item: $nuevoEjercicio) { _ in
                NuevoEjercicioSheet { ejercicio in
                    rutina.ejercicios.append(ejercicio)
                }
            }
        }
    }

    private func guardar() {
        var r = rutina
        let nombre = r.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
        if r.descanso {
            r.ejercicios = []
            r.nombre = nombre.isEmpty ? "Descanso" : nombre
        } else {
            r.nombre = nombre.isEmpty ? "Entrenamiento" : nombre
        }
        almacen.guardar(r)
        dismiss()
    }
}

struct FormularioEjercicio: View {
    @Binding var ejercicio: Ejercicio

    var body: some View {
        Form {
            Section("Ejercicio") {
                TextField("Nombre", text: $ejercicio.nombre)
                Menu {
                    ForEach(CatalogoEjercicios.grupos) { grupo in
                        Menu(grupo.nombre) {
                            ForEach(grupo.ejercicios, id: \.self) { nombre in
                                Button(nombre) {
                                    ejercicio.nombre = nombre
                                }
                            }
                        }
                    }
                } label: {
                    Label("Elegir de la lista", systemImage: "list.bullet")
                }
            }

            Section("Series y repeticiones") {
                Stepper(value: $ejercicio.series, in: 1...10) {
                    Text("Series: \(ejercicio.series)")
                }
                Stepper(value: $ejercicio.repeticiones, in: 1...100) {
                    Text("Repeticiones: \(ejercicio.repeticiones)")
                }
                Stepper(value: $ejercicio.pesoKg, in: 0...500, step: 2.5) {
                    Text(ejercicio.pesoKg > 0 ? "Peso: \(formatoPeso(ejercicio.pesoKg)) kg" : "Peso: sin peso")
                }
                Stepper(value: $ejercicio.descansoSeg, in: 0...300, step: 15) {
                    Text("Descanso: \(ejercicio.descansoSeg) s")
                }
            }

            Section("Notas") {
                TextField("Técnica, tempo, agarre…", text: $ejercicio.notas, axis: .vertical)
                    .lineLimit(1...4)
            }
        }
        .scrollContentBackground(.hidden)
        .fondoApp()
    }
}

struct NuevoEjercicioSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var ejercicio = Ejercicio()
    var alGuardar: (Ejercicio) -> Void

    private var nombreVacio: Bool {
        ejercicio.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            FormularioEjercicio(ejercicio: $ejercicio)
                .navigationTitle("Nuevo ejercicio")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Añadir") {
                            var e = ejercicio
                            e.nombre = e.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                            alGuardar(e)
                            dismiss()
                        }
                        .fontWeight(.bold)
                        .disabled(nombreVacio)
                    }
                }
        }
    }
}
