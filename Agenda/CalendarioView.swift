import SwiftUI

struct CeldaDia: View {
    let fecha: Date
    let seleccionada: Bool
    let esHoy: Bool
    let colores: [Color]
    let tareas: Int

    var body: some View {
        VStack(spacing: 4) {
            Text("\(Calendar.app.component(.day, from: fecha))")
                .font(.system(.subheadline, design: .rounded).weight(seleccionada || esHoy ? .bold : .medium))
                .foregroundStyle(seleccionada ? Color.white : (esHoy ? Theme.accent : Color.primary))
                .frame(width: 34, height: 34)
                .background(fondoNumero)

            HStack(spacing: 3) {
                ForEach(Array(colores.prefix(3).enumerated()), id: \.offset) { _, color in
                    Circle()
                        .fill(color)
                        .frame(width: 5, height: 5)
                }
                if tareas > 0 && colores.count < 4 {
                    Circle()
                        .stroke(Theme.accent, lineWidth: 1.5)
                        .frame(width: 5, height: 5)
                }
            }
            .frame(height: 6)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .contentShape(Rectangle())
    }

    private var fondoNumero: some View {
        Circle()
            .fill(seleccionada ? AnyShapeStyle(Theme.gradiente) : AnyShapeStyle(esHoy ? Theme.accent.opacity(0.15) : Color.clear))
    }
}

struct CalendarioView: View {
    @EnvironmentObject var almacen: Almacen
    @State private var mes: Date = Calendar.app.inicioDeMes(de: Date())
    @State private var seleccionado: Date = Calendar.app.startOfDay(for: Date())
    @State private var hoja: HojaActiva?

    private let columnas = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    private let diasSemana = ["L", "M", "X", "J", "V", "S", "D"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    tarjetaMes
                    detalleDia
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .fondoApp()
            .overlay(alignment: .bottomTrailing) {
                BotonAnadir(
                    onEvento: { hoja = .nuevoEvento(seleccionado) },
                    onTarea: { hoja = .nuevaTarea(seleccionado) }
                )
                .padding(.trailing, 20)
                .padding(.bottom, 88)
            }
            .navigationTitle("Calendario")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Hoy") { irAHoy() }
                }
            }
            .hojaEditor($hoja)
        }
    }

    // MARK: - Mes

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

    private var tarjetaMes: some View {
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

            HStack(spacing: 0) {
                ForEach(diasSemana.indices, id: \.self) { i in
                    Text(diasSemana[i])
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columnas, spacing: 4) {
                ForEach(Array(celdas.enumerated()), id: \.offset) { _, fecha in
                    if let fecha = fecha {
                        celda(fecha)
                    } else {
                        Color.clear.frame(height: 48)
                    }
                }
            }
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

    private func celda(_ fecha: Date) -> some View {
        let cal = Calendar.app
        let marcas = almacen.marcasDelDia(fecha)
        return Button {
            seleccionado = cal.startOfDay(for: fecha)
        } label: {
            CeldaDia(
                fecha: fecha,
                seleccionada: cal.isDate(fecha, inSameDayAs: seleccionado),
                esHoy: cal.isDateInToday(fecha),
                colores: marcas.colores,
                tareas: marcas.tareas
            )
        }
        .buttonStyle(.plain)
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

    private func irAHoy() {
        let cal = Calendar.app
        withAnimation(.easeInOut(duration: 0.2)) {
            mes = cal.inicioDeMes(de: Date())
            seleccionado = cal.startOfDay(for: Date())
        }
    }

    // MARK: - Detalle del día seleccionado

    private var detalleDia: some View {
        let eventos = almacen.eventosDelDia(seleccionado)
        let tareas = almacen.tareasDelDia(seleccionado)
        let resumen = "\(plural(eventos.count, "evento", "eventos")) · \(plural(tareas.count, "tarea", "tareas"))"

        return VStack(spacing: 10) {
            HStack {
                Text(Fmt.diaLargo.string(from: seleccionado).primeraMayuscula)
                    .font(.system(.headline, design: .rounded))
                Spacer()
                Text(resumen)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            if eventos.isEmpty && tareas.isEmpty {
                Text("Nada para este día. Pulsa + para añadir un evento o una tarea.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .tarjeta()
            }

            ForEach(eventos) { e in
                Button {
                    hoja = .editarEvento(e)
                } label: {
                    TarjetaEvento(evento: e, dia: seleccionado)
                }
                .buttonStyle(.plain)
            }

            ForEach(tareas) { t in
                FilaTarea(tarea: t) { hoja = .editarTarea(t) }
            }
        }
    }
}
