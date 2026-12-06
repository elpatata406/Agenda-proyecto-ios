import SwiftUI

struct HoyView: View {
    @EnvironmentObject var almacen: Almacen
    @State private var hoja: HojaActiva?
    @State private var mostrarAjustes = false
    @State private var entrenando: RutinaDia?
    @State private var mostrarFotoComida = false

    private var hoy: Date { Calendar.app.startOfDay(for: Date()) }
    private var eventosHoy: [Evento] { almacen.eventosDelDia(hoy) }
    private var tareasHoy: [Tarea] { almacen.tareasDelDia(hoy) }
    private var vencidas: [Tarea] { almacen.tareasVencidas().filter { !$0.venceHoy } }
    private var proximos: [Ocurrencia] { almacen.proximosEventos(dias: 7, limite: 5) }
    private var hechasHoy: Int { tareasHoy.filter { $0.hecha }.count }
    private var rutinaHoy: RutinaDia? {
        almacen.rutina(para: Calendar.app.component(.weekday, from: Date()))
    }
    private var nutricionHoy: ValoresNutricionales { almacen.totalesNutricion(en: hoy) }
    private var resumenMesDinero: (ingresos: Double, gastos: Double, neto: Double) {
        almacen.resumenPeriodoDinero(.mes, referencia: hoy)
    }

    private var saludo: String {
        let hora = Calendar.app.component(.hour, from: Date())
        switch hora {
        case 6..<13: return "Buenos días"
        case 13..<21: return "Buenas tardes"
        default: return "Buenas noches"
        }
    }

    private var resumen: String {
        if eventosHoy.isEmpty && tareasHoy.isEmpty {
            return "Día libre: no hay nada programado."
        }
        return "\(plural(eventosHoy.count, "evento", "eventos")) y \(plural(tareasHoy.count, "tarea", "tareas")) para hoy."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    cabecera
                    if let r = rutinaHoy, !r.descanso, !r.ejercicios.isEmpty {
                        tarjetaGimnasio(r)
                    }
                    tarjetasDineroYNutricion
                    if !vencidas.isEmpty {
                        seccionVencidas
                    }
                    seccionAgenda
                    seccionTareas
                    if !proximos.isEmpty {
                        seccionProximos
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .fondoApp()
            .overlay(alignment: .bottomTrailing) {
                BotonAnadir(
                    onEvento: { hoja = .nuevoEvento(hoy) },
                    onTarea: { hoja = .nuevaTarea(hoy) }
                )
                .padding(.trailing, 20)
                .padding(.bottom, 88)
            }
            .navigationTitle("Hoy")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        mostrarAjustes = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
            .hojaEditor($hoja)
            .sheet(isPresented: $mostrarAjustes) {
                AjustesView()
            }
            .fullScreenCover(item: $entrenando) { r in
                EntrenamientoView(rutina: r)
            }
            .sheet(isPresented: $mostrarFotoComida) {
                AnalizadorFotoSheet(fechaInicial: hoy)
            }
        }
    }

    // MARK: - Secciones

    private var tarjetasDineroYNutricion: some View {
        HStack(spacing: 12) {
            Button {
                almacen.pestana = .dinero
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "eurosign.circle.fill")
                            .foregroundStyle(Theme.dinero)
                        Text("Dinero")
                            .font(.system(.caption, design: .rounded).weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    Text(Fmt.moneda(almacen.saldoTotalDinero, simbolo: almacen.ajustesDinero.moneda.simbolo, ocultar: almacen.ajustesDinero.ocultarSaldos))
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text("Gastos mes: \(Fmt.moneda(resumenMesDinero.gastos, simbolo: almacen.ajustesDinero.moneda.simbolo, ocultar: almacen.ajustesDinero.ocultarSaldos))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .tarjeta()
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Button {
                        almacen.pestana = .nutricion
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "fork.knife")
                                .foregroundStyle(Theme.nutricion)
                            Text("Nutrición")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    Button {
                        mostrarFotoComida = true
                    } label: {
                        Image(systemName: "camera.fill")
                            .font(.caption)
                            .foregroundStyle(Color.white)
                            .padding(5)
                            .vidrioTinte(Theme.nutricion, en: Circle(), interactivo: true)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    almacen.pestana = .nutricion
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Int(nutricionHoy.calorias.rounded())) kcal")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(.primary)
                        Text("Prot: \(Fmt.numero(nutricionHoy.proteinas))/\(Int(almacen.ajustesNutricion.proteinasObjetivoG)) g")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            .tarjeta()
        }
    }

    private func tarjetaGimnasio(_ r: RutinaDia) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "dumbbell.fill")
                .font(.system(size: 22))
                .foregroundStyle(Color.white)
                .frame(width: 48, height: 48)
                .vidrioTinte(Theme.naranja, en: RoundedRectangle(cornerRadius: 14, style: .continuous), interactivo: true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Hoy toca: \(r.nombre.isEmpty ? "entrenamiento" : r.nombre)")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                Text("\(plural(r.ejercicios.count, "ejercicio", "ejercicios")) · ~\(r.minutosEstimados) min")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button {
                entrenando = r
            } label: {
                Text("Empezar")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .foregroundStyle(Color.white)
                    .vidrioTinte(Theme.naranja, en: Capsule(), interactivo: true)
            }
            .buttonStyle(.plain)
        }
        .tarjeta()
    }

    private var cabecera: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(saludo)
                    .font(.system(.title2, design: .rounded).weight(.bold))
                Text(Fmt.diaLargo.string(from: Date()).primeraMayuscula)
                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                    .opacity(0.9)
                Text(resumen)
                    .font(.footnote)
                    .opacity(0.85)
            }
            Spacer(minLength: 0)
            ZStack {
                AnilloProgreso(
                    progreso: tareasHoy.isEmpty ? 0 : Double(hechasHoy) / Double(tareasHoy.count),
                    fondo: Color.white.opacity(0.25),
                    relleno: Color.white,
                    grosor: 9
                )
                Text(tareasHoy.isEmpty ? "–" : "\(hechasHoy)/\(tareasHoy.count)")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
            }
            .frame(width: 74, height: 74)
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .frame(maxWidth: .infinity)
        .vidrioTinte(Theme.accent, en: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.accent.opacity(0.35), radius: 14, x: 0, y: 8)
    }

    private var seccionVencidas: some View {
        VStack(spacing: 10) {
            TituloSeccion(texto: "Vencidas · \(vencidas.count)", icono: "exclamationmark.triangle.fill", color: Color.red)
            ForEach(vencidas) { t in
                FilaTarea(tarea: t) { hoja = .editarTarea(t) }
            }
        }
    }

    private var seccionAgenda: some View {
        VStack(spacing: 10) {
            TituloSeccion(texto: "Agenda de hoy", icono: "calendar")
            if eventosHoy.isEmpty {
                Text("No hay eventos para hoy.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .tarjeta()
            } else {
                ForEach(eventosHoy) { e in
                    Button {
                        hoja = .editarEvento(e)
                    } label: {
                        TarjetaEvento(evento: e, dia: hoy)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var seccionTareas: some View {
        VStack(spacing: 10) {
            TituloSeccion(texto: "Tareas de hoy", icono: "checklist")
            if tareasHoy.isEmpty {
                Text("No tienes tareas con fecha de hoy.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .tarjeta()
            } else {
                ForEach(tareasHoy) { t in
                    FilaTarea(tarea: t) { hoja = .editarTarea(t) }
                }
            }
        }
    }

    private var seccionProximos: some View {
        VStack(spacing: 10) {
            TituloSeccion(texto: "Próximos días", icono: "arrow.forward.circle")
            ForEach(proximos) { o in
                VStack(alignment: .leading, spacing: 4) {
                    Text(Fmt.diaCorto.string(from: o.dia).primeraMayuscula)
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                    Button {
                        hoja = .editarEvento(o.evento)
                    } label: {
                        TarjetaEvento(evento: o.evento, dia: o.dia)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
