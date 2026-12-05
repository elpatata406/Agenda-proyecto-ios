import SwiftUI
import Charts

// MARK: - Utilidades

struct PuntoProbabilidad: Identifiable {
    let dia: Int
    let porcentaje: Double
    let nivel: NivelProbabilidad
    var id: Int { dia }
}

struct FechaElegida: Identifiable {
    let fecha: Date
    var id: Date { fecha }
}

extension TipoDia {
    var color: Color {
        switch self {
        case .periodo, .periodoPrevisto: return Theme.rosa
        case .ventanaFertil, .ovulacion: return Theme.turquesa
        case .folicular: return Theme.lila
        case .lutea: return Theme.azulSuave
        case .retraso: return Color.orange
        case .sinDatos: return Color.secondary
        }
    }
}

struct Chip: View {
    let texto: String
    var emoji: String? = nil
    let activo: Bool
    var color: Color = Theme.rosa
    var accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 5) {
                if let emoji = emoji {
                    Text(emoji)
                }
                Text(texto)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .font(.system(.footnote, design: .rounded).weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .foregroundStyle(activo ? Color.white : color)
            .background(activo ? color : color.opacity(0.13), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Anillo del ciclo

struct AnilloCiclo: View {
    let longitud: Int
    let diaActual: Int
    let duracionPeriodo: Int
    let posOvulacion: Int

    private let grosor: CGFloat = 18

    private func fraccion(_ dia: Int) -> CGFloat {
        guard longitud > 0 else { return 0 }
        return min(1, max(0, CGFloat(dia) / CGFloat(longitud)))
    }

    private func arco(_ desde: Int, _ hasta: Int, _ color: Color) -> some View {
        Circle()
            .trim(from: fraccion(desde), to: max(fraccion(desde), fraccion(hasta)))
            .stroke(color, style: StrokeStyle(lineWidth: grosor, lineCap: .butt))
            .rotationEffect(.degrees(-90))
    }

    var body: some View {
        GeometryReader { geo in
            let lado = min(geo.size.width, geo.size.height)
            let radio = (lado - grosor) / 2
            let mitadDia = 0.5 / CGFloat(max(1, longitud))
            let angulo = Double(fraccion(diaActual) - mitadDia) * 2 * Double.pi - Double.pi / 2

            ZStack {
                Circle()
                    .stroke(Theme.azulSuave.opacity(0.25), lineWidth: grosor)
                arco(0, duracionPeriodo, Theme.rosa)
                arco(duracionPeriodo, posOvulacion - 5, Theme.lila.opacity(0.45))
                arco(posOvulacion - 5, posOvulacion + 1, Theme.turquesa)

                Circle()
                    .fill(Color.white)
                    .frame(width: grosor + 8, height: grosor + 8)
                    .overlay(Circle().stroke(Theme.rosa, lineWidth: 4))
                    .shadow(color: Color.black.opacity(0.2), radius: 3, x: 0, y: 1)
                    .offset(x: CGFloat(cos(angulo)) * radio, y: CGFloat(sin(angulo)) * radio)
            }
            .frame(width: lado, height: lado)
        }
    }
}

// MARK: - Celda del calendario del ciclo

struct CeldaCiclo: View {
    let fecha: Date
    let tipo: TipoDia
    let seleccionada: Bool
    let esHoy: Bool
    let marcaSexo: Int
    let tieneRegistro: Bool

    private var colorTexto: Color {
        switch tipo {
        case .periodo, .ovulacion: return Color.white
        case .periodoPrevisto: return Theme.rosa
        default: return Color.primary
        }
    }

    @ViewBuilder
    private var fondo: some View {
        switch tipo {
        case .periodo:
            Circle().fill(Theme.rosa)
        case .periodoPrevisto:
            Circle().stroke(Theme.rosa, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
        case .ventanaFertil:
            Circle().fill(Theme.turquesa.opacity(0.2))
        case .ovulacion:
            Circle().fill(Theme.turquesa)
        case .retraso:
            Circle().fill(Color.orange.opacity(0.2))
        default:
            Color.clear
        }
    }

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                fondo
                Text("\(Calendar.app.component(.day, from: fecha))")
                    .font(.system(.subheadline, design: .rounded).weight(esHoy || seleccionada ? .bold : .medium))
                    .foregroundStyle(colorTexto)
            }
            .frame(width: 34, height: 34)
            .overlay(
                Circle()
                    .stroke(
                        seleccionada ? Theme.accent : (esHoy ? Color.primary.opacity(0.35) : Color.clear),
                        lineWidth: seleccionada ? 2.5 : 1
                    )
                    .frame(width: 38, height: 38)
            )

            HStack(spacing: 3) {
                if marcaSexo == 2 {
                    Circle().fill(Color.red).frame(width: 5, height: 5)
                } else if marcaSexo == 1 {
                    Circle().fill(Color.green).frame(width: 5, height: 5)
                }
                if tieneRegistro && marcaSexo == 0 {
                    Circle().fill(Color.secondary.opacity(0.6)).frame(width: 5, height: 5)
                }
            }
            .frame(height: 6)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .contentShape(Rectangle())
    }
}

// MARK: - Pantalla principal del ciclo

struct CicloView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.scenePhase) private var scenePhase

    @State private var mes: Date = Calendar.app.inicioDeMes(de: Date())
    @State private var seleccionado: Date = Calendar.app.startOfDay(for: Date())
    @State private var diaAEditar: FechaElegida?
    @State private var mostrarAjustes = false
    @State private var mostrarNuevoPeriodo = false

    private let columnas = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    private let diasSemana = ["L", "M", "X", "J", "V", "S", "D"]

    private var hoy: Date { Calendar.app.startOfDay(for: Date()) }

    private var bloqueado: Bool {
        almacen.ajustesCiclo.bloquear && !almacen.cicloDesbloqueado
    }

    var body: some View {
        NavigationStack {
            Group {
                if bloqueado {
                    PantallaBloqueo()
                } else {
                    contenido
                }
            }
            .fondoApp()
            .navigationTitle("Ciclo")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !bloqueado {
                        Button {
                            mostrarAjustes = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                }
            }
            .sheet(item: $diaAEditar) { elegido in
                EditorDiaCiclo(dia: elegido.fecha, existente: almacen.registroCiclo(en: elegido.fecha))
            }
            .sheet(isPresented: $mostrarAjustes) {
                AjustesCicloView(inicial: almacen.ajustesCiclo)
            }
            .sheet(isPresented: $mostrarNuevoPeriodo) {
                NuevoPeriodoSheet()
            }
            .overlay {
                if almacen.ajustesCiclo.bloquear && scenePhase != .active {
                    Rectangle()
                        .fill(.regularMaterial)
                        .ignoresSafeArea()
                }
            }
        }
    }

    // MARK: - Contenido

    private var contenido: some View {
        let motor = almacen.motorCiclo

        return ScrollView {
            VStack(spacing: 18) {
                if motor.hayDatos {
                    heroCiclo(motor)
                    accionesRapidas(motor)
                    tarjetaRiesgo(motor)
                } else {
                    tarjetaInicio
                }
                tarjetaCalendario(motor)
                tarjetaDia(motor)
                if motor.hayDatos {
                    tarjetaGrafica(motor)
                    tarjetaEstadisticas(motor)
                }
                tarjetaAviso
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
    }

    private var tarjetaInicio: some View {
        VStack(spacing: 14) {
            EstadoVacio(
                icono: "drop.circle.fill",
                titulo: "Empieza a seguir tu ciclo",
                subtitulo: "Añade cuándo empezó tu última regla y calcularé tu próxima regla, tu ovulación y tu ventana fértil."
            )
            Button {
                mostrarNuevoPeriodo = true
            } label: {
                Label("Añadir mi última regla", systemImage: "plus")
                    .font(.system(.headline, design: .rounded))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(Color.white)
                    .vidrioTinte(Theme.rosa, en: RoundedRectangle(cornerRadius: 16, style: .continuous), interactivo: true)
            }
            .buttonStyle(.plain)
        }
        .tarjeta()
    }

    // MARK: - Resumen principal

    private func contextoHoy(_ motor: MotorCiclo) -> MotorCiclo.Contexto? {
        if case .ciclo(let c) = motor.ubicar(hoy) {
            return c
        }
        return nil
    }

    private func heroCiclo(_ motor: MotorCiclo) -> some View {
        let retraso = motor.diasDeRetraso

        return VStack(spacing: 16) {
            if retraso > 0 {
                heroRetraso(motor, retraso)
            } else if let c = contextoHoy(motor) {
                heroNormal(motor, c)
            } else {
                Text("Todavía no hay datos suficientes.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .vidrioTinte(Theme.rosa.opacity(0.28), en: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func heroNormal(_ motor: MotorCiclo, _ c: MotorCiclo.Contexto) -> some View {
        let prob = motor.probabilidad(hoy) ?? ProbabilidadDia(fraccion: 0.01)
        let nivel = prob.nivel
        let tipo = motor.tipoDia(hoy)
        let posOvulacion = motor.dias(c.inicio, c.ovulacion)

        return VStack(spacing: 16) {
            ZStack {
                AnilloCiclo(
                    longitud: c.longitud,
                    diaActual: c.diaDelCiclo,
                    duracionPeriodo: motor.duracionPeriodo,
                    posOvulacion: posOvulacion
                )
                VStack(spacing: 4) {
                    Text("Día \(c.diaDelCiclo)")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                    Text(tipo.nombre)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(tipo.color)
                }
            }
            .frame(width: 240, height: 240)

            HStack(spacing: 8) {
                Circle()
                    .fill(nivel.color)
                    .frame(width: 10, height: 10)
                Text("Hoy: \(prob.etiqueta) de probabilidad de embarazo")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(nivel.color.opacity(0.14), in: Capsule())

            Text(nivel.detalle)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 10) {
                datoResumen(titulo: "Próxima regla", valor: textoRegla(motor), icono: "drop.fill", color: Theme.rosa)
                datoResumen(titulo: "Ovulación", valor: textoOvulacion(motor), icono: "sparkles", color: Theme.turquesa)
            }
        }
    }

    private func heroRetraso(_ motor: MotorCiclo, _ dias: Int) -> some View {
        let esperada = Fmt.diaMes.string(from: motor.esperado ?? hoy)

        return VStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color.orange.opacity(0.25), lineWidth: 18)
                VStack(spacing: 4) {
                    Text("\(dias)")
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                    Text(dias == 1 ? "día de retraso" : "días de retraso")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundStyle(Color.orange)
                }
            }
            .frame(width: 200, height: 200)

            Text("Tu regla se esperaba el \(esperada). Los retrasos pueden deberse al estrés, a cambios de rutina u otras causas. Si has tenido relaciones sin protección, puedes hacer una prueba de embarazo. Si el retraso se alarga, consulta con un profesional sanitario.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func datoResumen(titulo: String, valor: String, icono: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(titulo, systemImage: icono)
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundStyle(color)
            Text(valor)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func textoRelativo(_ dias: Int) -> String {
        switch dias {
        case 0: return "Hoy"
        case 1: return "Mañana"
        default: return "En \(dias) días"
        }
    }

    private func textoRegla(_ motor: MotorCiclo) -> String {
        guard let n = motor.diasHastaRegla, let f = motor.proximaRegla else { return "—" }
        return "\(textoRelativo(n)) · \(Fmt.diaMes.string(from: f))"
    }

    private func textoOvulacion(_ motor: MotorCiclo) -> String {
        guard let f = motor.proximaOvulacion else { return "—" }
        return "\(textoRelativo(motor.dias(hoy, f))) · \(Fmt.diaMes.string(from: f))"
    }

    // MARK: - Acciones rápidas

    private func periodoAbiertoHoy(_ motor: MotorCiclo) -> Bool {
        guard let ultimo = motor.periodos.last else { return false }
        return ultimo.fin == nil && motor.esPeriodoRegistrado(hoy)
    }

    private func accionesRapidas(_ motor: MotorCiclo) -> some View {
        let abierto = periodoAbiertoHoy(motor)

        return HStack(spacing: 10) {
            Button {
                if abierto {
                    almacen.terminarPeriodo(en: hoy)
                } else {
                    almacen.agregarPeriodo(inicio: hoy)
                }
            } label: {
                Label(abierto ? "Terminó mi regla" : "Empezó mi regla", systemImage: "drop.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .foregroundStyle(Color.white)
                    .vidrioTinte(Theme.rosa, en: RoundedRectangle(cornerRadius: 14, style: .continuous), interactivo: true)
            }
            .buttonStyle(.plain)

            Button {
                diaAEditar = FechaElegida(fecha: hoy)
            } label: {
                Label("Registrar hoy", systemImage: "square.and.pencil")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .foregroundStyle(Theme.rosa)
                    .background(Theme.rosa.opacity(0.13), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Relaciones sin protección recientes

    private func relacionesRecientes(_ motor: MotorCiclo) -> [(dia: Date, prob: ProbabilidadDia)] {
        var resultado: [(dia: Date, prob: ProbabilidadDia)] = []
        for r in almacen.registrosCiclo where r.sexoSinProteccion {
            let transcurridos = motor.dias(r.dia, hoy)
            let reglaDespues = motor.inicios.contains { $0 > r.dia }
            if transcurridos >= 0 && transcurridos <= 14 && !reglaDespues, let p = motor.probabilidad(r.dia) {
                resultado.append((dia: r.dia, prob: p))
            }
        }
        return resultado.sorted { $0.dia > $1.dia }
    }

    @ViewBuilder
    private func tarjetaRiesgo(_ motor: MotorCiclo) -> some View {
        let relaciones = relacionesRecientes(motor)
        if !relaciones.isEmpty {
            let reciente = motor.dias(relaciones[0].dia, hoy) <= 5

            VStack(alignment: .leading, spacing: 10) {
                Label("Relaciones sin protección recientes", systemImage: "heart.text.square.fill")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(Color.orange)

                ForEach(Array(relaciones.prefix(3).enumerated()), id: \.offset) { _, r in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(r.prob.nivel.color)
                            .frame(width: 9, height: 9)
                            .padding(.top, 5)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(Fmt.diaCorto.string(from: r.dia).primeraMayuscula): \(r.prob.etiqueta) de probabilidad de embarazo")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            Text(r.prob.nivel.detalle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Text("Si tu regla se retrasa, puedes hacer una prueba de embarazo desde el primer día de retraso.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if reciente {
                    Text("Si no buscas un embarazo, la anticoncepción de emergencia es más eficaz cuanto antes. Consulta en una farmacia o con tu médico.")
                        .font(.footnote.weight(.semibold))
                }
            }
            .tarjeta()
        }
    }

    // MARK: - Calendario

    private var celdas: [Date?] {
        let cal = Calendar.app
        guard let intervalo = cal.dateInterval(of: .month, for: mes) else { return [] }
        let primerDiaSemana = cal.component(.weekday, from: intervalo.start)
        let huecos = (primerDiaSemana - cal.firstWeekday + 7) % 7
        let totalDias = cal.range(of: .day, in: .month, for: mes)?.count ?? 30

        var resultado: [Date?] = Array(repeating: nil, count: huecos)
        for d in 0..<totalDias {
            resultado.append(cal.date(byAdding: .day, value: d, to: intervalo.start))
        }
        return resultado
    }

    private func tarjetaCalendario(_ motor: MotorCiclo) -> some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    cambiarMes(-1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                Spacer()
                Text(Fmt.mesAnio.string(from: mes).primeraMayuscula)
                    .font(.system(.title3, design: .rounded).weight(.bold))
                Spacer()
                Button {
                    cambiarMes(1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
            }
            .tint(Theme.rosa)

            HStack(spacing: 0) {
                ForEach(diasSemana.indices, id: \.self) { i in
                    Text(diasSemana[i])
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columnas, spacing: 2) {
                ForEach(Array(celdas.enumerated()), id: \.offset) { _, fecha in
                    if let fecha = fecha {
                        celda(fecha, motor)
                    } else {
                        Color.clear.frame(height: 50)
                    }
                }
            }

            leyenda
        }
        .tarjeta()
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { valor in
                if abs(valor.translation.width) > abs(valor.translation.height) {
                    cambiarMes(valor.translation.width < 0 ? 1 : -1)
                }
            }
        )
    }

    private func celda(_ fecha: Date, _ motor: MotorCiclo) -> some View {
        let cal = Calendar.app
        let registro = almacen.registroCiclo(en: fecha)
        let sexo: Int
        if registro?.sexoSinProteccion == true {
            sexo = 2
        } else if registro?.sexoProtegido == true {
            sexo = 1
        } else {
            sexo = 0
        }

        return Button {
            seleccionado = cal.startOfDay(for: fecha)
        } label: {
            CeldaCiclo(
                fecha: fecha,
                tipo: motor.tipoDia(fecha),
                seleccionada: cal.isDate(fecha, inSameDayAs: seleccionado),
                esHoy: cal.isDateInToday(fecha),
                marcaSexo: sexo,
                tieneRegistro: registro != nil
            )
        }
        .buttonStyle(.plain)
    }

    private func elementoLeyenda(_ texto: String, _ color: Color, relleno: Bool = true) -> some View {
        HStack(spacing: 5) {
            if relleno {
                Circle().fill(color).frame(width: 9, height: 9)
            } else {
                Circle()
                    .stroke(color, style: StrokeStyle(lineWidth: 1.5, dash: [2, 2]))
                    .frame(width: 9, height: 9)
            }
            Text(texto)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var leyenda: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), alignment: .leading)], spacing: 6) {
            elementoLeyenda("Regla", Theme.rosa)
            elementoLeyenda("Regla prevista", Theme.rosa, relleno: false)
            elementoLeyenda("Ventana fértil", Theme.turquesa.opacity(0.5))
            elementoLeyenda("Ovulación", Theme.turquesa)
            elementoLeyenda("Sin protección", Color.red)
            elementoLeyenda("Con protección", Color.green)
        }
        .padding(.top, 4)
    }

    private func cambiarMes(_ delta: Int) {
        let cal = Calendar.app
        guard let nuevo = cal.date(byAdding: .month, value: delta, to: mes) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            mes = cal.inicioDeMes(de: nuevo)
            if cal.isDate(Date(), equalTo: mes, toGranularity: .month) {
                seleccionado = cal.startOfDay(for: Date())
            } else {
                seleccionado = mes
            }
        }
    }

    // MARK: - Detalle del día seleccionado

    private func tarjetaDia(_ motor: MotorCiclo) -> some View {
        let tipo = motor.tipoDia(seleccionado)
        let prob = motor.probabilidad(seleccionado)
        let registro = almacen.registroCiclo(en: seleccionado)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(Fmt.diaLargo.string(from: seleccionado).primeraMayuscula)
                    .font(.system(.headline, design: .rounded))
                Spacer()
                Button {
                    diaAEditar = FechaElegida(fecha: seleccionado)
                } label: {
                    Label("Registrar", systemImage: "square.and.pencil")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                }
                .tint(Theme.rosa)
            }

            if tipo != .sinDatos {
                HStack(spacing: 8) {
                    Etiqueta(texto: tipo.nombre, icono: "circle.fill", color: tipo.color)
                }
                if let p = prob {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(p.etiqueta)
                                .font(.system(size: 32, weight: .bold, design: .rounded))
                                .foregroundStyle(p.nivel.color)
                            Text("de probabilidad de embarazo")
                                .font(.system(.footnote, design: .rounded).weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        Text(p.nivel.detalle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        if tipo == .retraso {
                            Text("Tu regla se esperaba antes de esta fecha, así que este valor es solo orientativo.")
                                .font(.caption)
                                .foregroundStyle(Color.orange)
                        }
                    }
                }
            }

            if let r = registro {
                resumenRegistro(r)
            } else {
                Text("Sin registro este día.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .tarjeta()
    }

    private func resumenRegistro(_ r: RegistroDia) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let f = r.flujo {
                Text("\(String(repeating: "💧", count: f.gotas)) Flujo \(f.nombre.lowercased())")
                    .font(.subheadline)
            }
            if let a = r.animo {
                Text("\(a.emoji) \(a.nombre)")
                    .font(.subheadline)
            }
            if !r.sintomas.isEmpty {
                Text(r.sintomas.map { "\($0.emoji) \($0.nombre)" }.joined(separator: "  "))
                    .font(.subheadline)
            }
            if r.sexoSinProteccion {
                Label("Relaciones sin protección", systemImage: "heart.fill")
                    .font(.subheadline)
                    .foregroundStyle(Color.red)
            }
            if r.sexoProtegido {
                Label("Relaciones con protección", systemImage: "heart.fill")
                    .font(.subheadline)
                    .foregroundStyle(Color.green)
            }
            if !r.notas.isEmpty {
                Text(r.notas)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Gráfica de probabilidad por día

    private func contextoSeleccionado(_ motor: MotorCiclo) -> MotorCiclo.Contexto? {
        if case .ciclo(let c) = motor.ubicar(seleccionado) {
            return c
        }
        return nil
    }

    private func puntosDelCiclo(_ motor: MotorCiclo, _ c: MotorCiclo.Contexto) -> [PuntoProbabilidad] {
        var puntos: [PuntoProbabilidad] = []
        let total = max(1, min(c.longitud, 60))
        for d in 1...total {
            let fecha = motor.sumar(c.inicio, d - 1)
            let p = motor.probabilidad(fecha) ?? ProbabilidadDia(fraccion: 0)
            puntos.append(PuntoProbabilidad(dia: d, porcentaje: p.porcentaje, nivel: p.nivel))
        }
        return puntos
    }

    @ViewBuilder
    private func tarjetaGrafica(_ motor: MotorCiclo) -> some View {
        if let c = contextoSeleccionado(motor) {
            let puntos = puntosDelCiclo(motor, c)
            let diaSel = c.diaDelCiclo
            let tope = max(20.0, (puntos.map { $0.porcentaje }.max() ?? 0) * 1.2)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Probabilidad por día")
                        .font(.system(.headline, design: .rounded))
                    Spacer()
                    Text("Ciclo del \(Fmt.diaMes.string(from: c.inicio))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Chart(puntos) { punto in
                    BarMark(
                        x: .value("Día del ciclo", punto.dia),
                        y: .value("Probabilidad", punto.porcentaje)
                    )
                    .foregroundStyle(punto.nivel.color)
                    .opacity(punto.dia == diaSel ? 1.0 : 0.5)
                }
                .chartYScale(domain: 0.0...tope)
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 7))
                }
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { valor in
                        AxisGridLine()
                        AxisValueLabel {
                            if let v = valor.as(Double.self) {
                                Text("\(Int(v)) %")
                            }
                        }
                    }
                }
                .frame(height: 150)

                Text("Barra resaltada: día \(diaSel) del ciclo. Porcentaje aproximado de embarazo por una relación sin protección ese día. Con la ovulación confirmada (por ejemplo, con test de LH) el pico puede acercarse al 30 %.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .tarjeta()
        }
    }

    // MARK: - Estadísticas

    private func filaCiclo(_ c: CicloPasado) -> some View {
        HStack(spacing: 10) {
            Text(Fmt.diaMes.string(from: c.inicio))
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 58, alignment: .leading)
            GeometryReader { geo in
                Capsule()
                    .fill(Theme.lila.opacity(0.75))
                    .frame(width: geo.size.width * min(1, CGFloat(c.longitud) / 45))
            }
            .frame(height: 10)
            Text("\(c.longitud) d")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .frame(width: 36, alignment: .trailing)
        }
    }

    private func tarjetaEstadisticas(_ motor: MotorCiclo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tu ciclo")
                .font(.system(.headline, design: .rounded))

            HStack(spacing: 10) {
                datoResumen(titulo: "Ciclo medio", valor: "\(motor.cicloMedio) días", icono: "arrow.triangle.2.circlepath", color: Theme.lila)
                datoResumen(titulo: "Regla", valor: "\(motor.duracionPeriodo) días", icono: "drop.fill", color: Theme.rosa)
            }

            if motor.irregular {
                Text("Tus últimos ciclos varían más de una semana entre sí, así que las predicciones son menos fiables. Si es habitual, coméntalo con tu médico.")
                    .font(.footnote)
                    .foregroundStyle(Color.orange)
            } else if motor.longitudesValidas.isEmpty {
                Text("Registra al menos dos reglas para que la app calcule tus promedios. Mientras tanto usa los valores de Ajustes.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            let historial = motor.historial
            if !historial.isEmpty {
                VStack(spacing: 8) {
                    ForEach(historial) { c in
                        filaCiclo(c)
                    }
                }
            }
        }
        .tarjeta()
    }

    // MARK: - Aviso importante

    private var tarjetaAviso: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Importante", systemImage: "info.circle.fill")
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(Color.secondary)
            Text("Las fechas y los porcentajes son estimaciones basadas en la duración de tus ciclos anteriores (método del calendario). El porcentaje de cada día es la probabilidad aproximada de embarazo por una relación sin protección ese día; parte de las cifras del estudio de Wilcox y cols. (NEJM, 1995) ajustadas a la incertidumbre de tu ovulación prevista. La ovulación real puede cambiar de un mes a otro, incluso con ciclos regulares, y es posible quedarse embarazada fuera de la ventana fértil prevista. Esta app no es un método anticonceptivo ni un producto sanitario. El preservativo es el único método que además reduce el riesgo de infecciones de transmisión sexual. Si tienes dudas, retrasos frecuentes, dolor intenso o ciclos muy irregulares, consulta con un profesional sanitario.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .tarjeta()
    }
}

// MARK: - Bloqueo

struct PantallaBloqueo: View {
    @EnvironmentObject var almacen: Almacen

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill")
                .font(.system(size: 46))
                .foregroundStyle(Theme.gradienteCiclo)
            Text("Ciclo protegido")
                .font(.system(.title2, design: .rounded).weight(.bold))
            Text("Usa Face ID o tu código para ver tus datos.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                almacen.desbloquearCiclo()
            } label: {
                Label("Desbloquear", systemImage: "faceid")
                    .font(.system(.headline, design: .rounded))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .foregroundStyle(Color.white)
                    .vidrioTinte(Theme.rosa, en: Capsule(), interactivo: true)
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            almacen.desbloquearCiclo()
        }
    }
}

// MARK: - Registro de un día

struct EditorDiaCiclo: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    let dia: Date
    private let existia: Bool
    @State private var registro: RegistroDia

    private let columnas = [GridItem(.adaptive(minimum: 112), spacing: 8)]

    init(dia: Date, existente: RegistroDia?) {
        self.dia = dia
        self.existia = existente != nil
        var r = existente ?? RegistroDia()
        r.dia = dia
        _registro = State(initialValue: r)
    }

    private func periodoQueCubre(_ motor: MotorCiclo) -> Periodo? {
        let cal = Calendar.app
        let d = cal.startOfDay(for: dia)
        return motor.periodos.last { cal.startOfDay(for: $0.inicio) <= d }
    }

    @ViewBuilder
    private var controlesRegla: some View {
        let motor = almacen.motorCiclo
        if motor.esPeriodoRegistrado(dia) {
            Label("Regla registrada este día", systemImage: "drop.fill")
                .foregroundStyle(Theme.rosa)
            Button("Este fue el último día de mi regla") {
                almacen.terminarPeriodo(en: dia)
            }
            Button("Quitar esta regla", role: .destructive) {
                if let p = periodoQueCubre(motor) {
                    almacen.quitarPeriodo(p.id)
                }
            }
        } else {
            Button {
                almacen.agregarPeriodo(inicio: dia)
            } label: {
                Label("Mi regla empezó este día", systemImage: "drop.fill")
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    controlesRegla
                } header: {
                    Text("Regla")
                } footer: {
                    Text("Estos botones se aplican al momento.")
                }

                Section("Flujo") {
                    LazyVGrid(columns: columnas, spacing: 8) {
                        ForEach(Flujo.allCases) { f in
                            Chip(
                                texto: f.nombre,
                                emoji: String(repeating: "💧", count: f.gotas),
                                activo: registro.flujo == f
                            ) {
                                registro.flujo = (registro.flujo == f) ? nil : f
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section {
                    Toggle("Con protección", isOn: $registro.sexoProtegido)
                    Toggle("Sin protección", isOn: $registro.sexoSinProteccion)
                    if registro.sexoSinProteccion, let p = almacen.motorCiclo.probabilidad(dia) {
                        Text("Según tu ciclo, ese día la probabilidad de embarazo es del \(p.etiqueta). \(p.nivel.detalle)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Relaciones sexuales")
                } footer: {
                    Text("Solo se guarda en tu iPhone.")
                }

                Section("Síntomas") {
                    LazyVGrid(columns: columnas, spacing: 8) {
                        ForEach(Sintoma.allCases) { s in
                            Chip(
                                texto: s.nombre,
                                emoji: s.emoji,
                                activo: registro.sintomas.contains(s),
                                color: Theme.lila
                            ) {
                                if let i = registro.sintomas.firstIndex(of: s) {
                                    registro.sintomas.remove(at: i)
                                } else {
                                    registro.sintomas.append(s)
                                }
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Ánimo") {
                    LazyVGrid(columns: columnas, spacing: 8) {
                        ForEach(Animo.allCases) { a in
                            Chip(
                                texto: a.nombre,
                                emoji: a.emoji,
                                activo: registro.animo == a,
                                color: Theme.turquesa
                            ) {
                                registro.animo = (registro.animo == a) ? nil : a
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Notas") {
                    TextField("Cómo te has sentido…", text: $registro.notas, axis: .vertical)
                        .lineLimit(2...5)
                }

                if existia {
                    Section {
                        Button("Borrar el registro de este día", role: .destructive) {
                            almacen.guardarRegistroCiclo(RegistroDia(dia: dia))
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(Fmt.diaLargo.string(from: dia).primeraMayuscula)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        almacen.guardarRegistroCiclo(registro)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

// MARK: - Añadir una regla

struct NuevoPeriodoSheet: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var inicio = Calendar.app.date(byAdding: .day, value: -3, to: Date()) ?? Date()
    @State private var yaTermino = false
    @State private var fin = Date()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Primer día", selection: $inicio, in: ...Date(), displayedComponents: .date)
                    Toggle("Ya terminó", isOn: $yaTermino.animation())
                    if yaTermino {
                        DatePicker("Último día", selection: $fin, in: inicio...Date(), displayedComponents: .date)
                    }
                } footer: {
                    Text("Cuantas más reglas anteriores añadas, más precisas serán las predicciones.")
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle("Añadir regla")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        almacen.agregarPeriodo(inicio: inicio, fin: yaTermino ? fin : nil)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onChange(of: inicio) { nuevo in
                if fin < nuevo {
                    fin = nuevo
                }
            }
        }
    }
}

// MARK: - Ajustes del ciclo

struct AjustesCicloView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var ajustes: AjustesCiclo
    @State private var mostrarNuevoPeriodo = false
    @State private var confirmarBorrado = false

    init(inicial: AjustesCiclo) {
        _ajustes = State(initialValue: inicial)
    }

    private func textoPeriodo(_ p: Periodo) -> String {
        let desde = Fmt.diaMes.string(from: p.inicio)
        if let f = p.fin {
            return "\(desde) – \(Fmt.diaMes.string(from: f))"
        }
        return "\(desde) – en curso"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Usar mis promedios", isOn: $ajustes.usarPromedios)
                    Stepper(value: $ajustes.duracionCiclo, in: 21...45) {
                        Text("Duración del ciclo: \(ajustes.duracionCiclo) días")
                    }
                    Stepper(value: $ajustes.duracionPeriodo, in: 2...10) {
                        Text("Duración de la regla: \(ajustes.duracionPeriodo) días")
                    }
                    Stepper(value: $ajustes.faseLutea, in: 10...16) {
                        Text("Fase lútea: \(ajustes.faseLutea) días")
                    }
                } header: {
                    Text("Predicción")
                } footer: {
                    Text("Con «Usar mis promedios» la app calcula las duraciones con tus últimos ciclos registrados. Los valores de arriba se usan cuando aún hay pocos datos. La fase lútea suele durar entre 12 y 14 días.")
                }

                Section("Reglas registradas") {
                    Button {
                        mostrarNuevoPeriodo = true
                    } label: {
                        Label("Añadir una regla", systemImage: "plus.circle.fill")
                    }
                    ForEach(Array(almacen.periodos.reversed())) { p in
                        Text(textoPeriodo(p))
                    }
                    .onDelete { posiciones in
                        let lista = Array(almacen.periodos.reversed())
                        for i in posiciones {
                            almacen.quitarPeriodo(lista[i].id)
                        }
                    }
                }

                Section {
                    Toggle("Proteger con Face ID o código", isOn: $ajustes.bloquear)
                } header: {
                    Text("Privacidad")
                } footer: {
                    Text("Pide Face ID o el código del iPhone para abrir esta pestaña. Tus datos no salen del iPhone: no hay cuentas ni servidores.")
                }

                Section {
                    Toggle("Avisar antes de la regla", isOn: $ajustes.avisarRegla)
                    Toggle("Avisar al empezar la ventana fértil", isOn: $ajustes.avisarFertil)
                    Toggle("Avisos discretos", isOn: $ajustes.avisosDiscretos)
                } header: {
                    Text("Avisos")
                } footer: {
                    Text("Los avisos discretos no mencionan el ciclo en la pantalla de bloqueo. La regla se avisa 2 días antes, a las 9:00.")
                }

                Section {
                    Button("Borrar los datos del ciclo", role: .destructive) {
                        confirmarBorrado = true
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle("Ajustes del ciclo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                        .fontWeight(.bold)
                }
            }
            .onChange(of: ajustes) { nuevos in
                almacen.actualizarAjustesCiclo(nuevos)
            }
            .sheet(isPresented: $mostrarNuevoPeriodo) {
                NuevoPeriodoSheet()
            }
            .confirmationDialog("¿Borrar reglas y registros del ciclo?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                Button("Borrar todo el ciclo", role: .destructive) {
                    almacen.borrarDatosCiclo()
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Esta acción no se puede deshacer.")
            }
        }
    }
}
