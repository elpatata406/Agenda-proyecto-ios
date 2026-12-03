import SwiftUI
import Charts
import PhotosUI

// MARK: - Subpestañas y hojas activas de Dinero

enum SubVistaDinero: String, CaseIterable, Identifiable {
    case movimientos, carteras, presupuestos, analisis

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .movimientos: return "Movimientos"
        case .carteras: return "Carteras"
        case .presupuestos: return "Presupuestos"
        case .analisis: return "Análisis"
        }
    }
}

enum HojaDinero: Identifiable {
    case nuevoMovimiento(TipoMovimiento)
    case editarMovimiento(MovimientoDinero)
    case arqueoEfectivo(UUID?)
    case nuevaCartera
    case editarCartera(Cartera)
    case nuevoPresupuesto
    case editarPresupuesto(PresupuestoDinero)
    case ajustes

    var id: String {
        switch self {
        case .nuevoMovimiento(let t): return "nuevoMov-\(t.rawValue)"
        case .editarMovimiento(let m): return "editMov-\(m.id.uuidString)"
        case .arqueoEfectivo(let c): return "arqueo-\(c?.uuidString ?? "all")"
        case .nuevaCartera: return "nuevaCartera"
        case .editarCartera(let c): return "editCartera-\(c.id.uuidString)"
        case .nuevoPresupuesto: return "nuevoPresup"
        case .editarPresupuesto(let p): return "editPresup-\(p.id.uuidString)"
        case .ajustes: return "ajustesDinero"
        }
    }
}

// MARK: - Vista principal Dinero (estilo Soldi + Arqueo de efectivo)

struct DineroView: View {
    @EnvironmentObject var almacen: Almacen

    @State private var subvista: SubVistaDinero = .movimientos
    @State private var periodo: PeriodoDinero = .mes
    @State private var fechaReferencia = Date()
    @State private var filtroTipo: TipoMovimiento? = nil
    @State private var filtroCarteraId: UUID? = nil
    @State private var busqueda = ""
    @State private var tipoGraficoDonut: TipoMovimiento = .gasto
    @State private var categoriaResaltadaId: String? = nil
    @State private var hoja: HojaDinero? = nil

    private var simbolo: String { almacen.ajustesDinero.moneda.simbolo }
    private var ocultar: Bool { almacen.ajustesDinero.ocultarSaldos }

    private var tituloPeriodo: String {
        let cal = Calendar.app
        switch periodo {
        case .semana:
            guard let intervalo = cal.dateInterval(of: .weekOfYear, for: fechaReferencia) else { return "Semana" }
            let fin = cal.date(byAdding: .day, value: -1, to: intervalo.end) ?? intervalo.end
            return "\(Fmt.diaMes.string(from: intervalo.start)) – \(Fmt.diaMes.string(from: fin))"
        case .mes:
            return Fmt.mesAnio.string(from: fechaReferencia).primeraMayuscula
        case .anio:
            return String(cal.component(.year, from: fechaReferencia))
        case .todo:
            return "Histórico completo"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    bannerPrincipal
                    botonesAccionRapida
                    selectorSubvista

                    switch subvista {
                    case .movimientos:
                        seccionMovimientos
                    case .carteras:
                        seccionCarteras
                    case .presupuestos:
                        seccionPresupuestos
                    case .analisis:
                        seccionAnalisis
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .fondoApp()
            .navigationTitle("Dinero")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        almacen.alternarOcultarSaldos()
                    } label: {
                        Image(systemName: ocultar ? "eye.slash.fill" : "eye.fill")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            hoja = .ajustes
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                        Menu {
                            Button {
                                hoja = .nuevoMovimiento(.gasto)
                            } label: {
                                Label("Nuevo gasto", systemImage: "minus.circle.fill")
                            }
                            Button {
                                hoja = .nuevoMovimiento(.ingreso)
                            } label: {
                                Label("Nuevo ingreso", systemImage: "plus.circle.fill")
                            }
                            Button {
                                hoja = .nuevoMovimiento(.transferencia)
                            } label: {
                                Label("Transferir entre carteras", systemImage: "arrow.left.arrow.right")
                            }
                            Divider()
                            Button {
                                let idEfectivo = almacen.carteras.first(where: { $0.esEfectivo && !$0.archivada })?.id
                                hoja = .arqueoEfectivo(idEfectivo)
                            } label: {
                                Label("Contar efectivo (billetes y monedas)", systemImage: "banknote.fill")
                            }
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                        }
                    }
                }
            }
            .sheet(item: $hoja) { item in
                switch item {
                case .nuevoMovimiento(let tipo):
                    let activas = almacen.carteras.filter { !$0.archivada }
                    EditorMovimientoDineroView(
                        movimiento: MovimientoDinero(
                            tipo: tipo,
                            categoriaId: tipo == .ingreso ? "i-nomina" : "g-comida",
                            carteraId: activas.first?.id ?? UUID(),
                            carteraDestinoId: tipo == .transferencia ? activas.dropFirst().first?.id : nil
                        ),
                        esNuevo: true
                    )
                case .editarMovimiento(let mov):
                    EditorMovimientoDineroView(movimiento: mov, esNuevo: false)
                case .arqueoEfectivo(let carteraId):
                    ArqueoEfectivoView(carteraInicialId: carteraId)
                case .nuevaCartera:
                    EditorCarteraView(cartera: Cartera(), esNueva: true)
                case .editarCartera(let c):
                    EditorCarteraView(cartera: c, esNueva: false)
                case .nuevoPresupuesto:
                    EditorPresupuestoView(presupuesto: PresupuestoDinero(), esNuevo: true)
                case .editarPresupuesto(let p):
                    EditorPresupuestoView(presupuesto: p, esNuevo: false)
                case .ajustes:
                    AjustesDineroView()
                }
            }
            .onAppear {
                almacen.materializarMovimientosRecurrentes()
            }
        }
    }

    // MARK: - Banner Soldi-style

    private var bannerPrincipal: some View {
        let resumen = almacen.resumenPeriodoDinero(periodo, referencia: fechaReferencia)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Saldo total")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .opacity(0.85)
                    Text(Fmt.moneda(almacen.saldoTotalDinero, simbolo: simbolo, ocultar: ocultar))
                        .font(.system(.title, design: .rounded).weight(.bold))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                }
                Spacer()
                Picker("Periodo", selection: $periodo) {
                    ForEach(PeriodoDinero.allCases) { p in
                        Text(p.titulo).tag(p)
                    }
                }
                .pickerStyle(.menu)
                .tint(Color.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.18), in: Capsule())
            }

            if periodo != .todo {
                HStack {
                    Button {
                        moverPeriodo(-1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.caption.bold())
                            .padding(6)
                            .background(Color.white.opacity(0.18), in: Circle())
                    }
                    Spacer()
                    Text(tituloPeriodo)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    Spacer()
                    Button {
                        moverPeriodo(1)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .padding(6)
                            .background(Color.white.opacity(0.18), in: Circle())
                    }
                }
            }

            HStack(spacing: 10) {
                cajaMetrica(titulo: "Ingresos", valor: Fmt.moneda(resumen.ingresos, simbolo: simbolo, ocultar: ocultar))
                cajaMetrica(titulo: "Gastos", valor: Fmt.moneda(resumen.gastos, simbolo: simbolo, ocultar: ocultar))
                cajaMetrica(titulo: "Balance", valor: Fmt.moneda(resumen.neto, simbolo: simbolo, ocultar: ocultar, conSigno: true))
            }
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.gradienteDinero, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.dinero.opacity(0.32), radius: 14, x: 0, y: 8)
    }

    private func cajaMetrica(titulo: String, valor: String) -> some View {
        VStack(spacing: 3) {
            Text(titulo)
                .font(.caption2)
                .opacity(0.85)
            Text(valor)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .minimumScaleFactor(0.65)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, 6)
        .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func moverPeriodo(_ delta: Int) {
        let cal = Calendar.app
        let componente: Calendar.Component
        switch periodo {
        case .semana: componente = .weekOfYear
        case .mes: componente = .month
        case .anio: componente = .year
        case .todo: return
        }
        if let nueva = cal.date(byAdding: componente, value: delta, to: fechaReferencia) {
            withAnimation(.easeInOut(duration: 0.2)) {
                fechaReferencia = nueva
            }
        }
    }

    // MARK: - Botones de acción rápida

    private var botonesAccionRapida: some View {
        HStack(spacing: 8) {
            botonRapido(titulo: "Gasto", icono: "minus.circle.fill", color: Color(hex: 0xEF4444)) {
                hoja = .nuevoMovimiento(.gasto)
            }
            botonRapido(titulo: "Ingreso", icono: "plus.circle.fill", color: Color(hex: 0x10B981)) {
                hoja = .nuevoMovimiento(.ingreso)
            }
            botonRapido(titulo: "Mover", icono: "arrow.left.arrow.right.circle.fill", color: Theme.dinero) {
                hoja = .nuevoMovimiento(.transferencia)
            }
            botonRapido(titulo: "Efectivo", icono: "banknote.fill", color: Color(hex: 0x0D9488)) {
                let idEfectivo = almacen.carteras.first(where: { $0.esEfectivo && !$0.archivada })?.id
                hoja = .arqueoEfectivo(idEfectivo)
            }
        }
    }

    private func botonRapido(titulo: String, icono: String, color: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            VStack(spacing: 6) {
                Image(systemName: icono)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(color)
                Text(titulo)
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    private var selectorSubvista: some View {
        Picker("Sección", selection: $subvista) {
            ForEach(SubVistaDinero.allCases) { s in
                Text(s.titulo).tag(s)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Subvista 1: Movimientos

    private var movimientosFiltrados: [MovimientoDinero] {
        let base = almacen.movimientosEnPeriodo(periodo, referencia: fechaReferencia)
        return base.filter { mov in
            if let tipo = filtroTipo, mov.tipo != tipo { return false }
            if let cid = filtroCarteraId, mov.carteraId != cid && mov.carteraDestinoId != cid { return false }
            if !busqueda.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let cat = almacen.categoriaDinero(por: mov.categoriaId)
                let q = busqueda
                let coincide = mov.titulo.localizedCaseInsensitiveContains(q)
                    || mov.notas.localizedCaseInsensitiveContains(q)
                    || mov.subcategoria.localizedCaseInsensitiveContains(q)
                    || cat.nombre.localizedCaseInsensitiveContains(q)
                if !coincide { return false }
            }
            return true
        }
    }

    private var gruposPorDia: [(dia: Date, movimientos: [MovimientoDinero])] {
        let cal = Calendar.app
        let agrupados = Dictionary(grouping: movimientosFiltrados) { cal.startOfDay(for: $0.fecha) }
        return agrupados
            .map { (dia: $0.key, movimientos: $0.value.sorted { $0.fecha > $1.fecha }) }
            .sorted { $0.dia > $1.dia }
    }

    private var seccionMovimientos: some View {
        VStack(spacing: 12) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Buscar concepto, categoría o nota", text: $busqueda)
                        .textFieldStyle(.plain)
                    if !busqueda.isEmpty {
                        Button {
                            busqueda = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        chipFiltro("Todos", activo: filtroTipo == nil, color: Theme.dinero) {
                            filtroTipo = nil
                        }
                        ForEach(TipoMovimiento.allCases) { t in
                            chipFiltro(t.nombre, activo: filtroTipo == t, color: t.color) {
                                filtroTipo = (filtroTipo == t) ? nil : t
                            }
                        }
                        Menu {
                            Button("Todas las carteras") { filtroCarteraId = nil }
                            ForEach(almacen.carteras.filter { !$0.archivada }) { c in
                                Button(c.nombre) { filtroCarteraId = c.id }
                            }
                        } label: {
                            let nombreCartera = almacen.carteras.first { $0.id == filtroCarteraId }?.nombre ?? "Cartera"
                            Label(nombreCartera, systemImage: "wallet.pass")
                                .font(.system(.footnote, design: .rounded).weight(.semibold))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .foregroundStyle(filtroCarteraId == nil ? Color.secondary : Theme.dinero)
                                .background(
                                    (filtroCarteraId == nil ? Color.secondary.opacity(0.12) : Theme.dinero.opacity(0.14)),
                                    in: Capsule()
                                )
                        }
                    }
                }
            }
            .tarjeta()

            if gruposPorDia.isEmpty {
                EstadoVacio(
                    icono: "eurosign.circle",
                    titulo: "Sin movimientos en este periodo",
                    subtitulo: "Registra un gasto, ingreso o haz un conteo de efectivo para empezar."
                )
                .tarjeta()
            } else {
                ForEach(gruposPorDia, id: \.dia) { grupo in
                    VStack(spacing: 8) {
                        HStack {
                            Text(Fmt.diaRelativo(grupo.dia))
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            let netoDia = grupo.movimientos.reduce(0.0) { acc, m in
                                switch m.tipo {
                                case .ingreso: return acc + m.importe
                                case .gasto: return acc - m.importe
                                case .transferencia: return acc
                                }
                            }
                            Text(Fmt.moneda(netoDia, simbolo: simbolo, ocultar: ocultar, conSigno: true))
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .foregroundStyle(netoDia >= 0 ? Color(hex: 0x10B981) : Color.secondary)
                        }
                        .padding(.horizontal, 4)

                        VStack(spacing: 0) {
                            ForEach(Array(grupo.movimientos.enumerated()), id: \.element.id) { idx, mov in
                                filaMovimiento(mov)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        hoja = .editarMovimiento(mov)
                                    }
                                    .contextMenu {
                                        Button {
                                            hoja = .editarMovimiento(mov)
                                        } label: {
                                            Label("Editar", systemImage: "pencil")
                                        }
                                        Button {
                                            var copia = mov
                                            copia.id = UUID()
                                            copia.fecha = Date()
                                            copia.frecuencia = .nunca
                                            copia.proximaRepeticion = nil
                                            copia.origenRecurrenteId = nil
                                            almacen.guardarMovimiento(copia)
                                        } label: {
                                            Label("Duplicar hoy", systemImage: "plus.square.on.square")
                                        }
                                        Button(role: .destructive) {
                                            almacen.borrarMovimiento(mov)
                                        } label: {
                                            Label("Eliminar", systemImage: "trash")
                                        }
                                    }
                                if idx < grupo.movimientos.count - 1 {
                                    Divider().padding(.leading, 56)
                                }
                            }
                        }
                        .tarjeta()
                    }
                }
            }
        }
    }

    private func filaMovimiento(_ mov: MovimientoDinero) -> some View {
        let cat = almacen.categoriaDinero(por: mov.categoriaId)
        let origen = almacen.carteras.first { $0.id == mov.carteraId }
        let destino = mov.carteraDestinoId.flatMap { id in almacen.carteras.first { $0.id == id } }

        let icono = mov.tipo == .transferencia ? "arrow.left.arrow.right" : cat.icono
        let color = mov.tipo == .transferencia ? Theme.dinero : cat.color
        let tituloMostrar: String = {
            if !mov.titulo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return mov.titulo
            }
            if mov.tipo == .transferencia {
                return "Transferencia"
            }
            return mov.subcategoria.isEmpty ? cat.nombre : mov.subcategoria
        }()

        let importeFormateado: String = {
            switch mov.tipo {
            case .gasto: return Fmt.moneda(-mov.importe, simbolo: simbolo, ocultar: ocultar)
            case .ingreso: return Fmt.moneda(mov.importe, simbolo: simbolo, ocultar: ocultar, conSigno: true)
            case .transferencia: return Fmt.moneda(mov.importe, simbolo: simbolo, ocultar: ocultar)
            }
        }()

        return HStack(spacing: 12) {
            Image(systemName: icono)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.white)
                .frame(width: 40, height: 40)
                .background(color, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(tituloMostrar)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    if mov.tipo == .transferencia {
                        Text("\(origen?.nombre ?? "Origen") → \(destino?.nombre ?? "Destino")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(mov.subcategoria.isEmpty ? cat.nombre : "\(cat.nombre) · \(mov.subcategoria)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        if let origen = origen {
                            Text("· \(origen.nombre)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    if mov.fotoRecibo != nil {
                        Image(systemName: "photo.fill")
                            .font(.caption2)
                            .foregroundStyle(Theme.dinero)
                    }
                    if mov.frecuencia != .nunca {
                        Image(systemName: "repeat")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer(minLength: 8)

            Text(importeFormateado)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(mov.tipo == .ingreso ? Color(hex: 0x10B981) : (mov.tipo == .transferencia ? Theme.dinero : .primary))
        }
        .padding(.vertical, 8)
    }

    private func chipFiltro(_ texto: String, activo: Bool, color: Color, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Text(texto)
                .font(.system(.footnote, design: .rounded).weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(activo ? Color.white : color)
                .background(activo ? color : color.opacity(0.13), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Subvista 2: Carteras y Arqueo

    private var seccionCarteras: some View {
        let activas = almacen.carteras.filter { !$0.archivada }
        let archivadas = almacen.carteras.filter { $0.archivada }

        return VStack(spacing: 14) {
            HStack {
                TituloSeccion(texto: "Mis carteras", icono: "wallet.pass.fill")
                Button {
                    hoja = .nuevaCartera
                } label: {
                    Label("Nueva", systemImage: "plus")
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .foregroundStyle(Color.white)
                        .background(Theme.gradienteDinero, in: Capsule())
                }
            }

            ForEach(activas) { cartera in
                let saldo = almacen.saldoCartera(cartera)
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: cartera.icono)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 44, height: 44)
                            .background(cartera.color, in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(cartera.nombre)
                                    .font(.system(.headline, design: .rounded))
                                if !cartera.incluirEnTotal {
                                    Etiqueta(texto: "Excluida", icono: "eye.slash", color: .secondary)
                                }
                            }
                            Text(cartera.esEfectivo ? "Efectivo físico · arqueo disponible" : "Cuenta / tarjeta")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(Fmt.moneda(saldo, simbolo: simbolo, ocultar: ocultar))
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(saldo < 0 ? Color(hex: 0xEF4444) : .primary)
                    }

                    HStack(spacing: 8) {
                        if cartera.esEfectivo {
                            Button {
                                hoja = .arqueoEfectivo(cartera.id)
                            } label: {
                                Label("Contar billetes/monedas", systemImage: "banknote.fill")
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(Color(hex: 0x0D9488))
                                    .background(Color(hex: 0x0D9488).opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        Button {
                            hoja = .editarCartera(cartera)
                        } label: {
                            Label("Editar", systemImage: "pencil")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .foregroundStyle(.secondary)
                                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .tarjeta()
            }

            if !archivadas.isEmpty {
                TituloSeccion(texto: "Archivadas", icono: "archivebox")
                ForEach(archivadas) { cartera in
                    HStack {
                        Label(cartera.nombre, systemImage: cartera.icono)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Reactivar") {
                            var c = cartera
                            c.archivada = false
                            almacen.guardarCartera(c)
                        }
                        .font(.caption.bold())
                    }
                    .tarjeta()
                }
            }

            if !almacen.arqueosCaja.isEmpty {
                TituloSeccion(texto: "Últimos conteos de efectivo", icono: "banknote")
                ForEach(almacen.arqueosCaja.prefix(5)) { arq in
                    HStack(spacing: 12) {
                        Image(systemName: "banknote.fill")
                            .foregroundStyle(Color(hex: 0x0D9488))
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Fmt.moneda(arq.totalContado, simbolo: arq.moneda.simbolo, ocultar: ocultar))
                                .font(.system(.subheadline, design: .rounded).weight(.bold))
                            Text(Fmt.diaCorto.string(from: arq.fecha).primeraMayuscula + (arq.nota.isEmpty ? "" : " · \(arq.nota)"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let diff = arq.diferencia {
                            Text(abs(diff) < 0.01 ? "Cuadra" : Fmt.moneda(diff, simbolo: arq.moneda.simbolo, ocultar: ocultar, conSigno: true))
                                .font(.system(.caption, design: .rounded).weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .foregroundStyle(abs(diff) < 0.01 ? Color(hex: 0x10B981) : (diff > 0 ? Theme.dinero : Color(hex: 0xEF4444)))
                                .background(Color.secondary.opacity(0.1), in: Capsule())
                        }
                    }
                    .tarjeta()
                }
            }
        }
    }

    // MARK: - Subvista 3: Presupuestos (estilo Soldi)

    private var seccionPresupuestos: some View {
        VStack(spacing: 14) {
            HStack {
                TituloSeccion(texto: "Presupuestos", icono: "chart.bar.doc.horizontal")
                Button {
                    hoja = .nuevoPresupuesto
                } label: {
                    Label("Nuevo", systemImage: "plus")
                        .font(.system(.footnote, design: .rounded).weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .foregroundStyle(Color.white)
                        .background(Theme.gradienteDinero, in: Capsule())
                }
            }

            if almacen.presupuestosDinero.isEmpty {
                EstadoVacio(
                    icono: "target",
                    titulo: "Sin presupuestos configurados",
                    subtitulo: "Fija límites mensuales o semanales por categoría o globales para controlar tus gastos como en Soldi."
                )
                .tarjeta()
            } else {
                ForEach(almacen.presupuestosDinero) { pres in
                    tarjetaPresupuesto(pres)
                        .onTapGesture {
                            hoja = .editarPresupuesto(pres)
                        }
                }
            }
        }
    }

    private func tarjetaPresupuesto(_ pres: PresupuestoDinero) -> some View {
        let gastado = almacen.gastadoEnPresupuesto(pres)
        let ratio = pres.limite > 0 ? gastado / pres.limite : 0
        let restante = pres.limite - gastado
        let categoria = pres.categoriaId.map { almacen.categoriaDinero(por: $0) }
        let colorBarra: Color = ratio >= 1.0 ? Color(hex: 0xEF4444) : (ratio >= 0.8 ? Color(hex: 0xF59E0B) : (categoria?.color ?? Color(hex: 0x10B981)))

        let intervalo = pres.periodo.intervaloActual()
        let diasRestantes = max(1, (Calendar.app.dateComponents([.day], from: Calendar.app.startOfDay(for: Date()), to: intervalo.end).day ?? 1))
        let diarioSugerido = max(0, restante) / Double(diasRestantes)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                if let cat = categoria {
                    Image(systemName: cat.icono)
                        .foregroundStyle(cat.color)
                } else {
                    Image(systemName: "globe.europe.africa.fill")
                        .foregroundStyle(Theme.dinero)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(pres.nombre.isEmpty ? (categoria?.nombre ?? "Presupuesto global") : pres.nombre)
                        .font(.system(.headline, design: .rounded))
                    Text("\(pres.periodo.nombre) · \(categoria?.nombre ?? "Todas las categorías")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(Int((ratio * 100).rounded()))%")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(colorBarra)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(colorBarra)
                        .frame(width: max(6, geo.size.width * CGFloat(min(1, max(0, ratio)))))
                }
            }
            .frame(height: 10)

            HStack {
                Text("Gastado: \(Fmt.moneda(gastado, simbolo: simbolo, ocultar: ocultar))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if restante >= 0 {
                    Text("Quedan \(Fmt.moneda(restante, simbolo: simbolo, ocultar: ocultar)) (\(Fmt.moneda(diarioSugerido, simbolo: simbolo, ocultar: ocultar))/día)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(colorBarra)
                } else {
                    Text("Excedido en \(Fmt.moneda(abs(restante), simbolo: simbolo, ocultar: ocultar))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(hex: 0xEF4444))
                }
            }
        }
        .tarjeta()
    }

    // MARK: - Subvista 4: Análisis (Gráficos iOS 16+)

    private struct BarraMensual: Identifiable {
        let id = UUID()
        let etiqueta: String
        let tipo: String
        let valor: Double
    }

    private struct SliceCategoria: Identifiable {
        let id: String
        let categoria: CategoriaDinero
        let total: Double
        let fraccion: Double
        let inicio: Double
        let fin: Double
    }

    private var barrasUltimosMeses: [BarraMensual] {
        let cal = Calendar.app
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "es_ES")
        fmt.dateFormat = "MMM"

        var resultado: [BarraMensual] = []
        let mesBase = cal.inicioDeMes(de: fechaReferencia)
        for desfase in (-5...0) {
            guard let mes = cal.date(byAdding: .month, value: desfase, to: mesBase) else { continue }
            let nombreMes = fmt.string(from: mes).primeraMayuscula
            let res = almacen.resumenPeriodoDinero(.mes, referencia: mes)
            resultado.append(BarraMensual(etiqueta: nombreMes, tipo: "Ingresos", valor: res.ingresos))
            resultado.append(BarraMensual(etiqueta: nombreMes, tipo: "Gastos", valor: res.gastos))
        }
        return resultado
    }

    private var slicesDonut: [SliceCategoria] {
        let movs = almacen.movimientosEnPeriodo(periodo, referencia: fechaReferencia)
            .filter { $0.tipo == tipoGraficoDonut }
        let totalGeneral = movs.reduce(0.0) { $0 + $1.importe }
        guard totalGeneral > 0 else { return [] }

        let porCat = Dictionary(grouping: movs) { $0.categoriaId }
            .map { (catId: $0.key, suma: $0.value.reduce(0.0) { $0 + $1.importe }) }
            .sorted { $0.suma > $1.suma }

        var acumulado = 0.0
        return porCat.map { item in
            let frac = item.suma / totalGeneral
            let slice = SliceCategoria(
                id: item.catId,
                categoria: almacen.categoriaDinero(por: item.catId),
                total: item.suma,
                fraccion: frac,
                inicio: acumulado,
                fin: acumulado + frac
            )
            acumulado += frac
            return slice
        }
    }

    private var seccionAnalisis: some View {
        let slices = slicesDonut
        let totalDonut = slices.reduce(0.0) { $0 + $1.total }

        return VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                TituloSeccion(texto: "Evolución 6 meses (Ingresos vs Gastos)", icono: "chart.bar.fill")
                Chart(barrasUltimosMeses) { barra in
                    BarMark(
                        x: .value("Mes", barra.etiqueta),
                        y: .value("Importe", barra.valor)
                    )
                    .foregroundStyle(by: .value("Tipo", barra.tipo))
                    .position(by: .value("Tipo", barra.tipo))
                    .cornerRadius(4)
                }
                .chartForegroundStyleScale([
                    "Ingresos": Color(hex: 0x10B981),
                    "Gastos": Color(hex: 0xEF4444)
                ])
                .frame(height: 200)
            }
            .tarjeta()

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    TituloSeccion(texto: "Por categoría", icono: "chart.pie.fill")
                    Picker("Tipo", selection: $tipoGraficoDonut) {
                        Text("Gastos").tag(TipoMovimiento.gasto)
                        Text("Ingresos").tag(TipoMovimiento.ingreso)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 170)
                }

                if slices.isEmpty {
                    Text("No hay \(tipoGraficoDonut == .gasto ? "gastos" : "ingresos") registrados en este periodo.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 20)
                } else {
                    ZStack {
                        ForEach(slices) { s in
                            Circle()
                                .trim(from: s.inicio, to: max(s.inicio + 0.004, s.fin - 0.004))
                                .stroke(
                                    s.categoria.color,
                                    style: StrokeStyle(
                                        lineWidth: categoriaResaltadaId == s.id ? 26 : 20,
                                        lineCap: .butt
                                    )
                                )
                                .rotationEffect(.degrees(-90))
                        }

                        VStack(spacing: 2) {
                            if let selId = categoriaResaltadaId, let sel = slices.first(where: { $0.id == selId }) {
                                Text(sel.categoria.nombre)
                                    .font(.system(.caption, design: .rounded).weight(.bold))
                                    .foregroundStyle(sel.categoria.color)
                                Text(Fmt.moneda(sel.total, simbolo: simbolo, ocultar: ocultar))
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                                Text("\(Int((sel.fraccion * 100).rounded()))%")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(tipoGraficoDonut == .gasto ? "Total gastado" : "Total ingresado")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(Fmt.moneda(totalDonut, simbolo: simbolo, ocultar: ocultar))
                                    .font(.system(.headline, design: .rounded).weight(.bold))
                            }
                        }
                    }
                    .frame(width: 180, height: 180)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)

                    ForEach(slices) { s in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                categoriaResaltadaId = (categoriaResaltadaId == s.id) ? nil : s.id
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(s.categoria.color)
                                    .frame(width: 10, height: 10)
                                Image(systemName: s.categoria.icono)
                                    .font(.caption)
                                    .foregroundStyle(s.categoria.color)
                                Text(s.categoria.nombre)
                                    .font(.system(.subheadline, design: .rounded).weight(.medium))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("\(Int((s.fraccion * 100).rounded()))%")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(Fmt.moneda(s.total, simbolo: simbolo, ocultar: ocultar))
                                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                                    .foregroundStyle(.primary)
                            }
                            .padding(.vertical, 4)
                            .padding(.horizontal, 6)
                            .background(
                                categoriaResaltadaId == s.id ? s.categoria.color.opacity(0.1) : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .tarjeta()

            if let csvURL = almacen.exportarMovimientosCSV() {
                ShareLink(item: csvURL) {
                    Label("Exportar movimientos a CSV", systemImage: "square.and.arrow.up")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(Theme.dinero)
                }
                .tarjeta()
            }
        }
    }
}

// MARK: - Conteo de Efectivo (Arqueo de billetes y monedas)

struct ArqueoEfectivoView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var moneda: MonedaDinero = .eur
    @State private var conteo: [String: Int] = [:]
    @State private var carteraSeleccionadaId: UUID?
    @State private var ajustarSaldoCartera = true
    @State private var nota = ""

    init(carteraInicialId: UUID?) {
        _carteraSeleccionadaId = State(initialValue: carteraInicialId)
    }

    private var denominaciones: [DenominacionEfectivo] { moneda.denominaciones }
    private var billetes: [DenominacionEfectivo] { denominaciones.filter { $0.esBillete } }
    private var monedas: [DenominacionEfectivo] { denominaciones.filter { !$0.esBillete } }

    private var totalContado: Double {
        denominaciones.reduce(0.0) { acc, d in
            acc + Double(conteo[d.id] ?? 0) * d.valor
        }
    }

    private var totalPiezas: Int {
        conteo.values.reduce(0, +)
    }

    private var carteraSeleccionada: Cartera? {
        almacen.carteras.first { $0.id == carteraSeleccionadaId }
    }

    private var saldoEsperado: Double? {
        carteraSeleccionada.map { almacen.saldoCartera($0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    cabeceraTotal
                    bloqueConfiguracion
                    seccionDenominaciones(titulo: "Billetes", icono: "banknote.fill", items: billetes, color: Color(hex: 0x10B981))
                    seccionDenominaciones(titulo: "Monedas", icono: "circle.grid.2x2.fill", items: monedas, color: Color(hex: 0xF59E0B))
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 110)
            }
            .fondoApp()
            .safeAreaInset(edge: .bottom) {
                barraGuardar
            }
            .navigationTitle("Recuento de efectivo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Limpiar") {
                        withAnimation { conteo = [:] }
                    }
                    .disabled(totalPiezas == 0)
                }
            }
            .onAppear {
                moneda = almacen.ajustesDinero.moneda
                if carteraSeleccionadaId == nil {
                    carteraSeleccionadaId = almacen.carteras.first(where: { $0.esEfectivo && !$0.archivada })?.id
                }
            }
        }
    }

    private var cabeceraTotal: some View {
        VStack(spacing: 8) {
            Text("Total contado")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .opacity(0.85)
            Text(Fmt.moneda(totalContado, simbolo: moneda.simbolo))
                .font(.system(size: 36, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(plural(totalPiezas, "unidad contada", "unidades contadas"))
                .font(.caption)
                .opacity(0.85)

            if let esperado = saldoEsperado {
                let dif = totalContado - esperado
                Divider().background(Color.white.opacity(0.25))
                HStack {
                    Text("En \(carteraSeleccionada?.nombre ?? "cartera"): \(Fmt.moneda(esperado, simbolo: moneda.simbolo))")
                    Spacer()
                    if abs(dif) < 0.01 {
                        Text("Cuadra exacto")
                            .fontWeight(.bold)
                    } else {
                        Text(dif > 0 ? "Sobra \(Fmt.moneda(dif, simbolo: moneda.simbolo))" : "Falta \(Fmt.moneda(abs(dif), simbolo: moneda.simbolo))")
                            .fontWeight(.bold)
                    }
                }
                .font(.caption)
            }
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [Color(hex: 0x0D9488), Color(hex: 0x10B981)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .shadow(color: Color(hex: 0x0D9488).opacity(0.32), radius: 12, x: 0, y: 6)
    }

    private var bloqueConfiguracion: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Moneda")
                    .font(.subheadline)
                Spacer()
                Picker("Moneda", selection: $moneda) {
                    ForEach(MonedaDinero.allCases) { m in
                        Text(m.nombre).tag(m)
                    }
                }
                .onChange(of: moneda) { _ in
                    conteo = [:]
                }
            }
            Divider()
            HStack {
                Text("Cartera asociada")
                    .font(.subheadline)
                Spacer()
                Picker("Cartera", selection: $carteraSeleccionadaId) {
                    Text("Ninguna (solo contar)").tag(UUID?.none)
                    ForEach(almacen.carteras.filter { !$0.archivada }) { c in
                        Text(c.nombre).tag(UUID?.some(c.id))
                    }
                }
            }
            if carteraSeleccionada != nil {
                Divider()
                Toggle("Ajustar saldo de cartera al guardar", isOn: $ajustarSaldoCartera)
                    .font(.subheadline)
            }
            Divider()
            TextField("Nota opcional (ej. Caja del viernes)", text: $nota)
                .font(.subheadline)
        }
        .tarjeta()
    }

    private func seccionDenominaciones(titulo: String, icono: String, items: [DenominacionEfectivo], color: Color) -> some View {
        VStack(spacing: 8) {
            let subtotal = items.reduce(0.0) { $0 + Double(conteo[$1.id] ?? 0) * $1.valor }
            HStack {
                TituloSeccion(texto: titulo, icono: icono, color: color)
                Text(Fmt.moneda(subtotal, simbolo: moneda.simbolo))
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(color)
            }

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                    filaDenominacion(item, color: color)
                    if idx < items.count - 1 {
                        Divider()
                    }
                }
            }
            .tarjeta()
        }
    }

    private func filaDenominacion(_ item: DenominacionEfectivo, color: Color) -> some View {
        let cantidad = conteo[item.id] ?? 0
        let subtotal = Double(cantidad) * item.valor

        return HStack(spacing: 10) {
            Text(item.etiqueta)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(item.esBillete ? color : .primary)
                .frame(width: 78, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(color.opacity(item.esBillete ? 0.12 : 0.08), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 1) {
                Text(Fmt.moneda(subtotal, simbolo: moneda.simbolo))
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(cantidad > 0 ? .primary : .secondary)
                if cantidad > 0 {
                    Text("\(cantidad) × \(item.etiqueta)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    if cantidad > 0 {
                        conteo[item.id] = cantidad - 1
                    }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(cantidad > 0 ? Color.secondary : Color.secondary.opacity(0.3))
                }
                .buttonStyle(.plain)
                .disabled(cantidad == 0)

                TextField("0", value: Binding(
                    get: { conteo[item.id] ?? 0 },
                    set: { nuevo in conteo[item.id] = max(0, nuevo) }
                ), format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .font(.system(.body, design: .rounded).weight(.bold))
                .frame(width: 44)
                .padding(.vertical, 4)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8))

                Button {
                    conteo[item.id] = cantidad + 1
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(color)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 7)
    }

    private var barraGuardar: some View {
        VStack(spacing: 0) {
            Divider()
            Button {
                let arqueo = ArqueoCaja(
                    fecha: Date(),
                    moneda: moneda,
                    conteo: conteo.filter { $0.value > 0 },
                    totalContado: totalContado,
                    carteraId: carteraSeleccionadaId,
                    saldoEsperado: saldoEsperado,
                    nota: nota.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                almacen.guardarArqueo(arqueo, ajustarSaldo: ajustarSaldoCartera, cartera: carteraSeleccionada)
                dismiss()
            } label: {
                Text(ajustarSaldoCartera && carteraSeleccionada != nil ? "Guardar arqueo y actualizar cartera" : "Guardar conteo")
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.gradienteDinero, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(.ultraThinMaterial)
    }
}

// MARK: - Editor de Movimiento (Soldi-style)

struct EditorMovimientoDineroView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var movimiento: MovimientoDinero
    @State private var textoImporte: String
    @State private var itemFoto: PhotosPickerItem? = nil
    @State private var mostrarCamara = false
    @State private var imagenPreview: UIImage? = nil
    @State private var mostrarNuevaCategoria = false
    @State private var nuevoNombreCat = ""
    @State private var nuevaSubcat = ""
    private let esNuevo: Bool

    init(movimiento: MovimientoDinero, esNuevo: Bool) {
        _movimiento = State(initialValue: movimiento)
        _textoImporte = State(initialValue: movimiento.importe > 0 ? String(format: "%.2f", movimiento.importe).replacingOccurrences(of: ".", with: ",") : "")
        _imagenPreview = State(initialValue: AlmacenFotos.cargar(movimiento.fotoRecibo))
        self.esNuevo = esNuevo
    }

    private var importeNumerico: Double {
        let limpio = textoImporte
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        return max(0, Double(limpio) ?? 0)
    }

    private var categoriasDisponibles: [CategoriaDinero] {
        almacen.categoriasDinero(para: movimiento.tipo)
    }

    private var categoriaActual: CategoriaDinero {
        almacen.categoriaDinero(por: movimiento.categoriaId)
    }

    private var esValido: Bool {
        guard importeNumerico > 0 else { return false }
        if movimiento.tipo == .transferencia {
            return movimiento.carteraDestinoId != nil && movimiento.carteraDestinoId != movimiento.carteraId
        }
        return true
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tipo", selection: $movimiento.tipo) {
                        ForEach(TipoMovimiento.allCases) { t in
                            Text(t.nombre).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: movimiento.tipo) { nuevoTipo in
                        if nuevoTipo != .transferencia {
                            let cats = almacen.categoriasDinero(para: nuevoTipo)
                            if !cats.contains(where: { $0.id == movimiento.categoriaId }), let primera = cats.first {
                                movimiento.categoriaId = primera.id
                                movimiento.subcategoria = ""
                            }
                        } else if movimiento.carteraDestinoId == nil {
                            movimiento.carteraDestinoId = almacen.carteras.first { $0.id != movimiento.carteraId && !$0.archivada }?.id
                        }
                    }

                    HStack(alignment: .firstTextBaseline) {
                        TextField("0,00", text: $textoImporte)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(movimiento.tipo.color)
                        Text(almacen.ajustesDinero.moneda.simbolo)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)

                    TextField("Concepto (ej. Compra semanal, Café...)", text: $movimiento.titulo)
                }

                Section(movimiento.tipo == .transferencia ? "Carteras" : "Cartera") {
                    Picker(movimiento.tipo == .transferencia ? "Desde cartera" : "Cartera", selection: $movimiento.carteraId) {
                        ForEach(almacen.carteras.filter { !$0.archivada }) { c in
                            Text(c.nombre).tag(c.id)
                        }
                    }
                    if movimiento.tipo == .transferencia {
                        Picker("Hacia cartera", selection: $movimiento.carteraDestinoId) {
                            Text("Selecciona destino").tag(UUID?.none)
                            ForEach(almacen.carteras.filter { !$0.archivada && $0.id != movimiento.carteraId }) { c in
                                Text(c.nombre).tag(UUID?.some(c.id))
                            }
                        }
                    }
                }

                if movimiento.tipo != .transferencia {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(categoriasDisponibles) { cat in
                                    Button {
                                        movimiento.categoriaId = cat.id
                                        movimiento.subcategoria = ""
                                    } label: {
                                        Label(cat.nombre, systemImage: cat.icono)
                                            .font(.system(.footnote, design: .rounded).weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .foregroundStyle(movimiento.categoriaId == cat.id ? Color.white : cat.color)
                                            .background(
                                                movimiento.categoriaId == cat.id ? cat.color : cat.color.opacity(0.14),
                                                in: Capsule()
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))

                        if !categoriaActual.subcategorias.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(categoriaActual.subcategorias, id: \.self) { sub in
                                        let activo = movimiento.subcategoria == sub
                                        Button {
                                            movimiento.subcategoria = activo ? "" : sub
                                        } label: {
                                            Text(sub)
                                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .foregroundStyle(activo ? Color.white : Color.primary)
                                                .background(
                                                    activo ? categoriaActual.color : Color(.tertiarySystemGroupedBackground),
                                                    in: Capsule()
                                                )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 6, trailing: 16))
                        }

                        Button {
                            mostrarNuevaCategoria = true
                        } label: {
                            Label("Añadir categoría personalizada", systemImage: "plus.circle")
                                .font(.footnote)
                        }
                    } header: {
                        Text("Categoría y subcategoría")
                    }
                }

                Section("Fecha y recurrencia") {
                    DatePicker("Fecha", selection: $movimiento.fecha, displayedComponents: [.date, .hourAndMinute])
                    Picker("Repetir", selection: $movimiento.frecuencia) {
                        ForEach(FrecuenciaMovimiento.allCases) { f in
                            Text(f.etiqueta).tag(f)
                        }
                    }
                }

                Section("Notas y ticket") {
                    TextField("Notas adicionales", text: $movimiento.notas, axis: .vertical)
                        .lineLimit(2...4)

                    if let img = imagenPreview {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            Button("Quitar foto", role: .destructive) {
                                AlmacenFotos.borrar(movimiento.fotoRecibo)
                                movimiento.fotoRecibo = nil
                                imagenPreview = nil
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        if CamaraPicker.disponible {
                            Button {
                                mostrarCamara = true
                            } label: {
                                Label("Foto ticket", systemImage: "camera.fill")
                            }
                            .buttonStyle(.bordered)
                        }
                        PhotosPicker(selection: $itemFoto, matching: .images) {
                            Label("Galería", systemImage: "photo.on.rectangle")
                        }
                        .buttonStyle(.bordered)
                    }
                }

                if !esNuevo {
                    Section {
                        Button("Eliminar movimiento", role: .destructive) {
                            almacen.borrarMovimiento(movimiento)
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(esNuevo ? "Nuevo movimiento" : "Editar movimiento")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { guardar() }
                        .fontWeight(.bold)
                        .disabled(!esValido)
                }
            }
            .sheet(isPresented: $mostrarCamara) {
                CamaraPicker { img in
                    aplicarFoto(img)
                }
            }
            .onChange(of: itemFoto) { nuevoItem in
                guard let nuevoItem = nuevoItem else { return }
                Task {
                    if let data = try? await nuevoItem.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        aplicarFoto(img)
                    }
                }
            }
            .alert("Nueva categoría", isPresented: $mostrarNuevaCategoria) {
                TextField("Nombre (ej. Mascota)", text: $nuevoNombreCat)
                TextField("Subcategoría opcional", text: $nuevaSubcat)
                Button("Crear") {
                    let nombre = nuevoNombreCat.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !nombre.isEmpty else { return }
                    let tipoCat: TipoMovimiento = movimiento.tipo == .ingreso ? .ingreso : .gasto
                    let subs = nuevaSubcat.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? [] : [nuevaSubcat.trimmingCharacters(in: .whitespacesAndNewlines)]
                    let nueva = CategoriaDinero(
                        nombre: nombre,
                        tipo: tipoCat,
                        icono: "tag.fill",
                        colorHex: tipoCat == .ingreso ? 0x10B981 : 0x6C5CE7,
                        subcategorias: subs
                    )
                    almacen.guardarCategoriaDinero(nueva)
                    movimiento.categoriaId = nueva.id
                    movimiento.subcategoria = subs.first ?? ""
                    nuevoNombreCat = ""
                    nuevaSubcat = ""
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
    }

    private func aplicarFoto(_ img: UIImage) {
        AlmacenFotos.borrar(movimiento.fotoRecibo)
        if let nombre = AlmacenFotos.guardar(img) {
            movimiento.fotoRecibo = nombre
            imagenPreview = AlmacenFotos.cargar(nombre)
        }
    }

    private func guardar() {
        var m = movimiento
        m.importe = importeNumerico
        m.titulo = m.titulo.trimmingCharacters(in: .whitespacesAndNewlines)
        if m.frecuencia != .nunca && m.proximaRepeticion == nil {
            m.proximaRepeticion = m.frecuencia.siguienteFecha(desde: m.fecha)
        } else if m.frecuencia == .nunca {
            m.proximaRepeticion = nil
        }
        almacen.guardarMovimiento(m)
        dismiss()
    }
}

// MARK: - Editores de Cartera, Presupuesto y Ajustes Dinero

struct EditorCarteraView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var cartera: Cartera
    @State private var textoSaldo: String
    private let esNueva: Bool

    init(cartera: Cartera, esNueva: Bool) {
        _cartera = State(initialValue: cartera)
        _textoSaldo = State(initialValue: String(format: "%.2f", cartera.saldoInicial).replacingOccurrences(of: ".", with: ","))
        self.esNueva = esNueva
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre (ej. Efectivo, Banco)", text: $cartera.nombre)
                    HStack {
                        Text("Saldo inicial")
                        Spacer()
                        TextField("0,00", text: $textoSaldo)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text(almacen.ajustesDinero.moneda.simbolo)
                            .foregroundStyle(.secondary)
                    }
                    Toggle("Es dinero en efectivo", isOn: $cartera.esEfectivo)
                    Toggle("Incluir en saldo total", isOn: $cartera.incluirEnTotal)
                }

                Section("Icono y color") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Cartera.iconosDisponibles, id: \.self) { ico in
                                Button {
                                    cartera.icono = ico
                                } label: {
                                    Image(systemName: ico)
                                        .font(.title3)
                                        .frame(width: 40, height: 40)
                                        .foregroundStyle(cartera.icono == ico ? Color.white : cartera.color)
                                        .background(cartera.icono == ico ? cartera.color : cartera.color.opacity(0.14), in: Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(Cartera.coloresDisponibles, id: \.self) { hex in
                                Button {
                                    cartera.colorHex = hex
                                } label: {
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.primary, lineWidth: cartera.colorHex == hex ? 2.5 : 0)
                                                .padding(-3)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                if !esNueva {
                    Section {
                        Button(cartera.archivada ? "Reactivar cartera" : "Archivar cartera") {
                            var c = cartera
                            c.archivada.toggle()
                            almacen.guardarCartera(c)
                            dismiss()
                        }
                        if almacen.carteras.count > 1 {
                            Button("Eliminar cartera", role: .destructive) {
                                almacen.borrarCartera(cartera)
                                dismiss()
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(esNueva ? "Nueva cartera" : "Editar cartera")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        var c = cartera
                        c.nombre = c.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                        let limpio = textoSaldo.replacingOccurrences(of: ",", with: ".")
                        c.saldoInicial = Double(limpio) ?? 0
                        almacen.guardarCartera(c)
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .disabled(cartera.nombre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

struct EditorPresupuestoView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var presupuesto: PresupuestoDinero
    @State private var textoLimite: String
    private let esNuevo: Bool

    init(presupuesto: PresupuestoDinero, esNuevo: Bool) {
        _presupuesto = State(initialValue: presupuesto)
        _textoLimite = State(initialValue: String(format: "%.0f", presupuesto.limite))
        self.esNuevo = esNuevo
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre (opcional)", text: $presupuesto.nombre)
                    HStack {
                        Text("Límite")
                        Spacer()
                        TextField("300", text: $textoLimite)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                        Text(almacen.ajustesDinero.moneda.simbolo)
                            .foregroundStyle(.secondary)
                    }
                    Picker("Periodo", selection: $presupuesto.periodo) {
                        ForEach(PeriodoPresupuesto.allCases) { p in
                            Text(p.nombre).tag(p)
                        }
                    }
                    Picker("Categoría", selection: $presupuesto.categoriaId) {
                        Text("Todas las categorías (global)").tag(String?.none)
                        ForEach(almacen.categoriasDinero(para: .gasto)) { cat in
                            Text(cat.nombre).tag(String?.some(cat.id))
                        }
                    }
                }

                if !esNuevo {
                    Section {
                        Button("Eliminar presupuesto", role: .destructive) {
                            almacen.borrarPresupuesto(presupuesto)
                            dismiss()
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle(esNuevo ? "Nuevo presupuesto" : "Editar presupuesto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        var p = presupuesto
                        p.nombre = p.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                        p.limite = max(1, Double(textoLimite.replacingOccurrences(of: ",", with: ".")) ?? 300)
                        almacen.guardarPresupuesto(p)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}

struct AjustesDineroView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss
    @State private var moneda: MonedaDinero = .eur
    @State private var ocultarSaldos = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Divisa y privacidad") {
                    Picker("Moneda principal", selection: $moneda) {
                        ForEach(MonedaDinero.allCases) { m in
                            Text(m.nombre).tag(m)
                        }
                    }
                    Toggle("Ocultar saldos por defecto", isOn: $ocultarSaldos)
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle("Ajustes de dinero")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") {
                        almacen.actualizarAjustesDinero(AjustesDinero(moneda: moneda, ocultarSaldos: ocultarSaldos))
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                moneda = almacen.ajustesDinero.moneda
                ocultarSaldos = almacen.ajustesDinero.ocultarSaldos
            }
        }
    }
}
