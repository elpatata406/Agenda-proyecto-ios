import SwiftUI
import UIKit
import Charts
import PhotosUI

// MARK: - Subpestañas y hojas de Nutrición

enum SubVistaNutricion: String, CaseIterable, Identifiable {
    case comidas, vitaminas, tendencia

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .comidas: return "Comidas"
        case .vitaminas: return "Vitaminas"
        case .tendencia: return "Tendencia"
        }
    }
}

enum HojaNutricion: Identifiable {
    case analizarFoto(Date)
    case nuevaComidaManual(Date)
    case escanearBarras(Date)
    case editarComida(ComidaRegistrada)
    case ajustes

    var id: String {
        switch self {
        case .analizarFoto: return "analizarFoto"
        case .nuevaComidaManual: return "nuevaManual"
        case .escanearBarras: return "escanerBarras"
        case .editarComida(let c): return "editarComida-\(c.id.uuidString)"
        case .ajustes: return "ajustesNutri"
        }
    }
}

// MARK: - Vista principal Nutrición

struct NutricionView: View {
    @EnvironmentObject var almacen: Almacen

    @State private var dia = Calendar.app.startOfDay(for: Date())
    @State private var subvista: SubVistaNutricion = .comidas
    @State private var hoja: HojaNutricion? = nil
    @State private var micronutrienteExpandido: Micronutriente? = nil
    @State private var filtroMicro: Int = 0 // 0 = Todos, 1 = Vitaminas, 2 = Minerales
    @State private var buscandoBarras = false
    @State private var alertaMensaje: String? = nil

    private var comidasHoy: [ComidaRegistrada] { almacen.comidasDelDia(dia) }
    private var totales: ValoresNutricionales { almacen.totalesNutricion(en: dia) }
    private var meta: AjustesNutricion { almacen.ajustesNutricion }
    private var tieneGemini: Bool { !meta.claveGemini.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    selectorDia
                    bannerMacros
                    accionesRapidas
                    avisoModoAnalisis
                    selectorSubvista

                    switch subvista {
                    case .comidas:
                        seccionComidas
                    case .vitaminas:
                        seccionMicronutrientes
                    case .tendencia:
                        seccionTendencia
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .fondoApp()
            .navigationTitle("Nutrición")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            hoja = .ajustes
                        } label: {
                            Image(systemName: "gearshape.fill")
                        }
                        Button {
                            hoja = .analizarFoto(dia)
                        } label: {
                            Image(systemName: "camera.circle.fill")
                                .font(.title3)
                        }
                    }
                }
            }
            .sheet(item: $hoja) { item in
                switch item {
                case .analizarFoto(let fecha):
                    AnalizadorFotoSheet(fechaInicial: fecha)
                case .nuevaComidaManual(let fecha):
                    EditorComidaView(
                        comida: ComidaRegistrada(
                            fecha: fechaAlMediodiaSiNoHoy(fecha),
                            tipo: TipoComida.sugeridoPorHora(),
                            nombre: "Comida",
                            origen: .manual
                        ),
                        esNueva: true,
                        abrirBuscadorAlInicio: true
                    )
                case .escanearBarras(let fecha):
                    EscanerCodigoBarrasView { codigo in
                        Task {
                            await buscarProductoBarras(codigo: codigo, fecha: fecha)
                        }
                    }
                case .editarComida(let comida):
                    EditorComidaView(comida: comida, esNueva: false, abrirBuscadorAlInicio: false)
                case .ajustes:
                    AjustesNutricionSheet(inicial: almacen.ajustesNutricion)
                }
            }
            .overlay {
                if buscandoBarras {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                                .scaleEffect(1.2)
                            Text("Consultando Open Food Facts...")
                                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        }
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
            .alert(
                "Nutrición",
                isPresented: Binding(
                    get: { alertaMensaje != nil },
                    set: { if !$0 { alertaMensaje = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertaMensaje ?? "")
            }
        }
    }

    private func fechaAlMediodiaSiNoHoy(_ diaSeleccionado: Date) -> Date {
        let cal = Calendar.app
        if cal.isDateInToday(diaSeleccionado) { return Date() }
        return cal.date(bySettingHour: 14, minute: 0, second: 0, of: diaSeleccionado) ?? diaSeleccionado
    }

    private func buscarProductoBarras(codigo: String, fecha: Date) async {
        buscandoBarras = true
        defer { buscandoBarras = false }
        do {
            if let ing = try await AnalizadorFotoComida.buscarPorCodigoBarras(codigo) {
                let comida = ComidaRegistrada(
                    fecha: fechaAlMediodiaSiNoHoy(fecha),
                    tipo: TipoComida.sugeridoPorHora(),
                    nombre: ing.nombre,
                    origen: .codigoBarras,
                    ingredientes: [ing]
                )
                hoja = .editarComida(comida)
            } else {
                alertaMensaje = "No se encontró el código \(codigo) en Open Food Facts. Puedes añadir el alimento desde la tabla USDA."
            }
        } catch {
            alertaMensaje = "No se pudo consultar el código de barras (\(error.localizedDescription))."
        }
    }

    // MARK: - Selector de día

    private var selectorDia: some View {
        HStack {
            Button {
                cambiarDia(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 36, height: 36)
            }
            Spacer()
            Button {
                withAnimation { dia = Calendar.app.startOfDay(for: Date()) }
            } label: {
                Text(Fmt.diaRelativo(dia))
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(.primary)
            }
            Spacer()
            Button {
                cambiarDia(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .frame(width: 36, height: 36)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .tarjeta()
    }

    private func cambiarDia(_ delta: Int) {
        if let nuevo = Calendar.app.date(byAdding: .day, value: delta, to: dia) {
            withAnimation(.easeInOut(duration: 0.15)) {
                dia = Calendar.app.startOfDay(for: nuevo)
            }
        }
    }

    // MARK: - Banner de Calorías y Macros

    private var bannerMacros: some View {
        let kcal = totales.calorias
        let metaKcal = meta.caloriasObjetivo
        let progreso = metaKcal > 0 ? kcal / metaKcal : 0
        let restantes = metaKcal - kcal

        return VStack(spacing: 16) {
            HStack(spacing: 16) {
                ZStack {
                    AnilloProgreso(
                        progreso: progreso,
                        fondo: Color.white.opacity(0.24),
                        relleno: Color.white,
                        grosor: 10
                    )
                    VStack(spacing: 1) {
                        Text("\(Int(kcal.rounded()))")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                        Text("de \(Int(metaKcal.rounded()))")
                            .font(.caption2)
                            .opacity(0.85)
                    }
                }
                .frame(width: 92, height: 92)

                VStack(alignment: .leading, spacing: 6) {
                    Text(restantes >= 0 ? "Quedan \(Int(restantes.rounded())) kcal" : "+\(Int(abs(restantes).rounded())) kcal sobre meta")
                        .font(.system(.headline, design: .rounded))
                    Text("Fibra: \(Fmt.numero(totales.fibra)) / \(Int(meta.fibraObjetivoG)) g · Azúcar: \(Fmt.numero(totales.azucares)) g")
                        .font(.caption)
                        .opacity(0.9)
                    let totalGramos = comidasHoy.reduce(0.0) { $0 + $1.gramosTotales }
                    Text("\(plural(comidasHoy.count, "comida", "comidas")) · \(Fmt.numero(totalGramos, decimales: 0)) g registrados")
                        .font(.caption)
                        .opacity(0.85)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                barraMacroBanner(
                    titulo: "Proteínas",
                    actual: totales.proteinas,
                    objetivo: meta.proteinasObjetivoG
                )
                barraMacroBanner(
                    titulo: "Carbos",
                    actual: totales.carbohidratos,
                    objetivo: meta.carbohidratosObjetivoG
                )
                barraMacroBanner(
                    titulo: "Grasas",
                    actual: totales.grasas,
                    objetivo: meta.grasasObjetivoG
                )
            }
        }
        .foregroundStyle(Color.white)
        .padding(18)
        .vidrioTinte(Theme.nutricion, en: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Theme.nutricion.opacity(0.32), radius: 14, x: 0, y: 8)
    }

    private func barraMacroBanner(titulo: String, actual: Double, objetivo: Double) -> some View {
        let frac = objetivo > 0 ? min(1, max(0, actual / objetivo)) : 0
        return VStack(alignment: .leading, spacing: 5) {
            Text(titulo)
                .font(.caption2)
                .opacity(0.9)
            Text("\(Fmt.numero(actual))/\(Int(objetivo.rounded()))g")
                .font(.system(.caption, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.25))
                    Capsule()
                        .fill(Color.white)
                        .frame(width: max(4, geo.size.width * CGFloat(frac)))
                }
            }
            .frame(height: 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Acciones rápidas

    private var accionesRapidas: some View {
        VStack(spacing: 10) {
            Button {
                hoja = .analizarFoto(dia)
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .frame(width: 48, height: 48)
                        .vidrioTinte(Theme.nutricion, en: RoundedRectangle(cornerRadius: 14, style: .continuous), interactivo: true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Analizar comida con foto")
                            .font(.system(.headline, design: .rounded))
                            .foregroundStyle(.primary)
                        Text("Estima gramos reales, proteínas, calorías y 17 vitaminas/minerales")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
                .tarjeta()
            }
            .buttonStyle(.plain)

            HStack(spacing: 10) {
                Button {
                    hoja = .nuevaComidaManual(dia)
                } label: {
                    Label("Tabla USDA", systemImage: "list.bullet.rectangle")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .foregroundStyle(Theme.nutricion)
                }
                .tarjeta()
                .buttonStyle(.plain)

                Button {
                    hoja = .escanearBarras(dia)
                } label: {
                    Label("Código barras", systemImage: "barcode.viewfinder")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .foregroundStyle(Theme.dinero)
                }
                .tarjeta()
                .buttonStyle(.plain)
            }
        }
    }

    private var avisoModoAnalisis: some View {
        Button {
            hoja = .ajustes
        } label: {
            HStack(spacing: 10) {
                Image(systemName: tieneGemini ? "sparkles" : "iphone")
                    .foregroundStyle(tieneGemini ? Theme.nutricion : Color.orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tieneGemini ? "IA Visión activa (\(ModeloGemini.nombreCorto(meta.modeloGemini)))" : "Modo local offline (Apple Vision + USDA)")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .foregroundStyle(.primary)
                    Text(tieneGemini
                         ? "Estimación volumétrica avanzada por foto y ajuste automático con datos reales USDA."
                         : "Toca aquí para añadir tu clave gratuita de Gemini y estimar platos complejos y gramos exactos.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .tarjeta()
        }
        .buttonStyle(.plain)
    }

    private var selectorSubvista: some View {
        Picker("Sección", selection: $subvista) {
            ForEach(SubVistaNutricion.allCases) { s in
                Text(s.titulo).tag(s)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Subvista 1: Comidas del día

    private var seccionComidas: some View {
        VStack(spacing: 12) {
            if comidasHoy.isEmpty {
                EstadoVacio(
                    icono: "camera.fill",
                    titulo: "Aún no hay comidas registradas hoy",
                    subtitulo: "Haz una foto a tu plato o añade alimentos desde el catálogo real USDA para calcular proteínas, calorías y vitaminas."
                )
                .tarjeta()
            } else {
                ForEach(comidasHoy) { comida in
                    tarjetaComida(comida)
                        .onTapGesture {
                            hoja = .editarComida(comida)
                        }
                        .contextMenu {
                            Button {
                                hoja = .editarComida(comida)
                            } label: {
                                Label("Ver / editar gramos", systemImage: "pencil")
                            }
                            Button {
                                var copia = comida
                                copia.id = UUID()
                                copia.fecha = Date()
                                copia.fotoNombre = nil
                                copia.ingredientes = comida.ingredientes.map {
                                    var ing = $0
                                    ing.id = UUID()
                                    return ing
                                }
                                almacen.guardarComida(copia)
                            } label: {
                                Label("Repetir hoy", systemImage: "plus.square.on.square")
                            }
                            Button(role: .destructive) {
                                almacen.borrarComida(comida)
                            } label: {
                                Label("Eliminar", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }

    private func tarjetaComida(_ comida: ComidaRegistrada) -> some View {
        let n = comida.nutrientes
        return HStack(spacing: 12) {
            if let img = AlmacenFotos.cargar(comida.fotoNombre) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                Image(systemName: comida.tipo.icono)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: 64, height: 64)
                    .background(comida.tipo.color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Etiqueta(texto: comida.tipo.nombre, icono: comida.tipo.icono, color: comida.tipo.color)
                    Text(Fmt.hora.string(from: comida.fecha))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(n.calorias.rounded())) kcal")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                }

                Text(comida.nombre.isEmpty ? "Comida" : comida.nombre)
                    .font(.system(.headline, design: .rounded))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text("\(Fmt.numero(comida.gramosTotales, decimales: 0)) g")
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.nutricion)
                    Text("· P: \(Fmt.numero(n.proteinas))g")
                    Text("· C: \(Fmt.numero(n.carbohidratos))g")
                    Text("· G: \(Fmt.numero(n.grasas))g")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        }
        .tarjeta()
    }

    // MARK: - Subvista 2: Vitaminas y Minerales

    private var micronutrientesFiltrados: [Micronutriente] {
        switch filtroMicro {
        case 1: return Micronutriente.allCases.filter { $0.esVitamina }
        case 2: return Micronutriente.allCases.filter { !$0.esVitamina }
        default: return Micronutriente.allCases
        }
    }

    private var seccionMicronutrientes: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    TituloSeccion(texto: "Valores de referencia (EFSA)", icono: "pills.fill")
                    Picker("Filtro", selection: $filtroMicro) {
                        Text("Todos").tag(0)
                        Text("Vitaminas").tag(1)
                        Text("Minerales").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 215)
                }
                Text("Calculado con datos reales por 100 g (USDA FoodData Central / BEDCA) según tu sexo (\(meta.sexo.nombre.lowercased())). Toca un nutriente para ver qué comida lo aportó.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .tarjeta()

            ForEach(micronutrientesFiltrados) { micro in
                tarjetaMicronutriente(micro)
            }
        }
    }

    private func tarjetaMicronutriente(_ micro: Micronutriente) -> some View {
        let actual = micro.valor(en: totales)
        let objetivo = micro.metaDiaria(para: meta)
        let ratio = objetivo > 0 ? actual / objetivo : 0
        let porcentaje = Int((ratio * 100).rounded())
        let expandido = micronutrienteExpandido == micro

        let colorEstado: Color = {
            if micro.esLimiteMaximo {
                return ratio > 1.0 ? Color(hex: 0xEF4444) : Color(hex: 0x10B981)
            }
            if ratio >= 0.85 { return Color(hex: 0x10B981) }
            if ratio >= 0.40 { return micro.color }
            return Color(hex: 0xF59E0B)
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Circle()
                    .fill(micro.color)
                    .frame(width: 10, height: 10)
                Text(micro.nombre)
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                Spacer()
                Text("\(Fmt.numero(actual)) / \(Fmt.numero(objetivo, decimales: 0)) \(micro.unidad)")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                Text("\(porcentaje)%")
                    .font(.system(.caption2, design: .rounded).weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .foregroundStyle(colorEstado)
                    .background(colorEstado.opacity(0.14), in: Capsule())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(colorEstado)
                        .frame(width: max(4, geo.size.width * CGFloat(min(1, max(0, ratio)))))
                }
            }
            .frame(height: 7)

            if expandido {
                Text(micro.funcionBreve)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                let fuentes = comidasHoy
                    .map { (nombre: $0.nombre, aporte: micro.valor(en: $0.nutrientes)) }
                    .filter { $0.aporte > 0.01 }
                    .sorted { $0.aporte > $1.aporte }

                if fuentes.isEmpty {
                    Text("Sin aporte registrado en las comidas de hoy.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(fuentes.prefix(3).enumerated()), id: \.offset) { _, f in
                        HStack {
                            Text("• \(f.nombre)")
                            Spacer()
                            Text("+\(Fmt.numero(f.aporte)) \(micro.unidad)")
                                .fontWeight(.semibold)
                        }
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .tarjeta()
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.18)) {
                micronutrienteExpandido = expandido ? nil : micro
            }
        }
    }

    // MARK: - Subvista 3: Tendencia 7 días

    private struct PuntoNutriDia: Identifiable {
        let id = UUID()
        let diaEtiqueta: String
        let calorias: Double
        let proteinas: Double
    }

    private var puntos7Dias: [PuntoNutriDia] {
        let cal = Calendar.app
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "es_ES")
        fmt.dateFormat = "EEE"
        let hoy = cal.startOfDay(for: Date())

        return (-6...0).compactMap { desfase in
            guard let fecha = cal.date(byAdding: .day, value: desfase, to: hoy) else { return nil }
            let t = almacen.totalesNutricion(en: fecha)
            return PuntoNutriDia(
                diaEtiqueta: fmt.string(from: fecha).primeraMayuscula,
                calorias: t.calorias,
                proteinas: t.proteinas
            )
        }
    }

    private var seccionTendencia: some View {
        let puntos = puntos7Dias
        let diasConDatos = max(1, puntos.filter { $0.calorias > 0 }.count)
        let mediaKcal = puntos.reduce(0.0) { $0 + $1.calorias } / Double(diasConDatos)
        let mediaProt = puntos.reduce(0.0) { $0 + $1.proteinas } / Double(diasConDatos)

        return VStack(spacing: 14) {
            HStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text("\(Int(mediaKcal.rounded())) kcal")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.nutricion)
                    Text("Media diaria (7d)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .tarjeta()

                VStack(spacing: 2) {
                    Text("\(Fmt.numero(mediaProt)) g")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.dinero)
                    Text("Proteína media")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .tarjeta()
            }

            VStack(alignment: .leading, spacing: 10) {
                TituloSeccion(texto: "Calorías últimos 7 días", icono: "flame.fill")
                Chart {
                    ForEach(puntos) { p in
                        BarMark(
                            x: .value("Día", p.diaEtiqueta),
                            y: .value("kcal", p.calorias)
                        )
                        .foregroundStyle(Theme.gradienteNutricion)
                        .cornerRadius(6)
                    }
                    RuleMark(y: .value("Meta", meta.caloriasObjetivo))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .foregroundStyle(Color.secondary)
                }
                .frame(height: 175)
            }
            .tarjeta()

            VStack(alignment: .leading, spacing: 10) {
                TituloSeccion(texto: "Proteínas últimos 7 días (g)", icono: "bolt.fill")
                Chart {
                    ForEach(puntos) { p in
                        BarMark(
                            x: .value("Día", p.diaEtiqueta),
                            y: .value("Proteína (g)", p.proteinas)
                        )
                        .foregroundStyle(Theme.dinero)
                        .cornerRadius(6)
                    }
                    RuleMark(y: .value("Meta", meta.proteinasObjetivoG))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .foregroundStyle(Color.secondary)
                }
                .frame(height: 175)
            }
            .tarjeta()
        }
    }
}

// MARK: - Flujo de Análisis de Comida por Foto

struct AnalizadorFotoSheet: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    let fechaInicial: Date

    @State private var itemFoto: PhotosPickerItem? = nil
    @State private var mostrarCamara = false
    @State private var imagenSeleccionada: UIImage? = nil
    @State private var referencia: ReferenciaFotoPlato = .auto
    @State private var notaUsuario = ""
    @State private var tipoComida: TipoComida = TipoComida.sugeridoPorHora()
    @State private var analizando = false
    @State private var comidaResultado: ComidaRegistrada? = nil

    var body: some View {
        Group {
            if let comida = comidaResultado {
                EditorComidaView(
                    comida: comida,
                    esNueva: true,
                    abrirBuscadorAlInicio: false,
                    imagenEnMemoria: imagenSeleccionada,
                    onFinalizar: { dismiss() }
                )
            } else {
                NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        zonaFoto
                        calibracion
                        botonAnalizar
                    }
                    .padding(16)
                }
                .fondoApp()
                .navigationTitle("Foto de comida")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { dismiss() }
                    }
                }
                .sheet(isPresented: $mostrarCamara) {
                    CamaraPicker { img in
                        imagenSeleccionada = img
                    }
                }
                .onChange(of: itemFoto) { nuevo in
                    guard let nuevo = nuevo else { return }
                    Task {
                        if let data = try? await nuevo.loadTransferable(type: Data.self),
                           let img = UIImage(data: data) {
                            imagenSeleccionada = img
                        }
                    }
                }
                .overlay {
                    if analizando {
                        ZStack {
                            Color.black.opacity(0.42).ignoresSafeArea()
                            VStack(spacing: 14) {
                                ProgressView()
                                    .scaleEffect(1.3)
                                    .tint(.white)
                                Text("Estimando gramos y micronutrientes...")
                                    .font(.system(.headline, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("Analizando porción, densidad y datos USDA")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            .padding(24)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                    }
                }
            }
        }
        }
    }

    private var zonaFoto: some View {
        VStack(spacing: 14) {
            if let img = imagenSeleccionada {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "camera.viewfinder")
                        .font(.system(size: 46))
                        .foregroundStyle(Theme.gradienteNutricion)
                    Text("Fotografía tu plato desde arriba o en ángulo de 45°")
                        .font(.system(.headline, design: .rounded))
                        .multilineTextAlignment(.center)
                    Text("Si se ven cubiertos o el borde del plato, la estimación de gramos es mucho más exacta.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 200)
                .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            HStack(spacing: 10) {
                if CamaraPicker.disponible {
                    Button {
                        mostrarCamara = true
                    } label: {
                        Label("Cámara", systemImage: "camera.fill")
                            .font(.system(.subheadline, design: .rounded).weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .foregroundStyle(Color.white)
                            .vidrioTinte(Theme.nutricion, en: RoundedRectangle(cornerRadius: 12, style: .continuous), interactivo: true)
                    }
                    .buttonStyle(.plain)
                }

                PhotosPicker(selection: $itemFoto, matching: .images) {
                    Label(imagenSeleccionada == nil ? "Elegir de galería" : "Cambiar foto", systemImage: "photo.on.rectangle")
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .foregroundStyle(Theme.nutricion)
                        .background(Theme.nutricion.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .tarjeta()
    }

    private var calibracion: some View {
        VStack(alignment: .leading, spacing: 12) {
            TituloSeccion(texto: "Calibración para máxima precisión", icono: "ruler.fill")

            Picker("Momento", selection: $tipoComida) {
                ForEach(TipoComida.allCases) { t in
                    Text(t.nombre).tag(t)
                }
            }
            .pickerStyle(.segmented)

            HStack {
                Text("Referencia en foto")
                    .font(.subheadline)
                Spacer()
                Picker("Referencia", selection: $referencia) {
                    ForEach(ReferenciaFotoPlato.allCases) { r in
                        Text(r.nombre).tag(r)
                    }
                }
            }

            TextField("Detalle opcional (ej. con 1 cda de aceite, arroz integral)", text: $notaUsuario, axis: .vertical)
                .lineLimit(1...3)
                .padding(10)
                .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 10))
        }
        .tarjeta()
    }

    private var botonAnalizar: some View {
        Button {
            ejecutarAnalisis()
        } label: {
            Label("Calcular gramos, proteínas y vitaminas", systemImage: "sparkles")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    imagenSeleccionada == nil ? AnyShapeStyle(Color.secondary.opacity(0.4)) : AnyShapeStyle(Theme.gradienteNutricion),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
        }
        .disabled(imagenSeleccionada == nil || analizando)
    }

    private func ejecutarAnalisis() {
        guard let img = imagenSeleccionada else { return }
        analizando = true
        Task {
            let res = await AnalizadorFotoComida.analizar(
                imagen: img,
                referencia: referencia,
                notaUsuario: notaUsuario,
                ajustes: almacen.ajustesNutricion
            )
            let cal = Calendar.app
            let fecha = cal.isDateInToday(fechaInicial)
                ? Date()
                : (cal.date(bySettingHour: 14, minute: 0, second: 0, of: fechaInicial) ?? fechaInicial)
            let nombreFoto = AlmacenFotos.guardar(img)
            comidaResultado = ComidaRegistrada(
                fecha: fecha,
                tipo: tipoComida,
                nombre: res.nombrePlato,
                fotoNombre: nombreFoto,
                referenciaPlato: referencia,
                notaUsuario: res.notasGenerales,
                origen: res.origen,
                ingredientes: res.ingredientes
            )
            analizando = false
        }
    }
}

// MARK: - Editor / Verificador interactivo de Comida y Gramos

struct EditorComidaView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var comida: ComidaRegistrada
    @State private var mostrarBuscador = false
    @State private var mostrarEscaner = false
    @State private var mostrarMicros = false
    @State private var ingredienteDetalleId: UUID? = nil
    @State private var imagenEnMemoria: UIImage? = nil
    @State private var buscandoBarras = false
    @State private var mensajeError: String? = nil

    private let esNueva: Bool
    private let abrirBuscadorAlInicio: Bool
    private var onFinalizar: (() -> Void)?

    init(
        comida: ComidaRegistrada,
        esNueva: Bool,
        abrirBuscadorAlInicio: Bool,
        imagenEnMemoria: UIImage? = nil,
        onFinalizar: (() -> Void)? = nil
    ) {
        _comida = State(initialValue: comida)
        _imagenEnMemoria = State(initialValue: imagenEnMemoria ?? AlmacenFotos.cargar(comida.fotoNombre))
        self.esNueva = esNueva
        self.abrirBuscadorAlInicio = abrirBuscadorAlInicio
        self.onFinalizar = onFinalizar
    }

    private var totales: ValoresNutricionales { comida.nutrientes }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let img = imagenEnMemoria {
                        ZStack(alignment: .bottomLeading) {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                            HStack(spacing: 8) {
                                Etiqueta(texto: comida.origen.etiqueta, icono: comida.origen.icono, color: Color.white)
                                    .background(Color.black.opacity(0.55), in: Capsule())
                                if comida.confianzaMedia > 0 {
                                    Etiqueta(texto: "Fiabilidad \(Int((comida.confianzaMedia * 100).rounded()))%", icono: "checkmark.seal.fill", color: Color.white)
                                        .background(Theme.nutricion.opacity(0.85), in: Capsule())
                                }
                            }
                            .padding(10)
                        }
                    }

                    resumenVivo
                    datosGenerales
                    listaIngredientes
                    bloqueMicronutrientes

                    if !esNueva {
                        Button("Eliminar comida", role: .destructive) {
                            almacen.borrarComida(comida)
                            cerrarTodo()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .tarjeta()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 100)
            }
            .fondoApp()
            .navigationTitle(esNueva ? "Confirmar comida" : "Detalle nutricional")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        if esNueva { AlmacenFotos.borrar(comida.fotoNombre) }
                        cerrarTodo()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        var guardar = comida
                        guardar.nombre = guardar.nombre.trimmingCharacters(in: .whitespacesAndNewlines)
                        if guardar.nombre.isEmpty {
                            guardar.nombre = guardar.ingredientes.first?.nombre ?? "Comida"
                        }
                        almacen.guardarComida(guardar)
                        cerrarTodo()
                    }
                    .fontWeight(.bold)
                    .disabled(comida.ingredientes.isEmpty)
                }
            }
            .sheet(isPresented: $mostrarBuscador) {
                BuscadorAlimentosSheet { nuevoIngrediente in
                    comida.ingredientes.append(nuevoIngrediente)
                    if comida.nombre == "Comida" || comida.nombre.isEmpty {
                        comida.nombre = nuevoIngrediente.nombre
                    }
                }
            }
            .sheet(isPresented: $mostrarEscaner) {
                EscanerCodigoBarrasView { codigo in
                    Task {
                        buscandoBarras = true
                        defer { buscandoBarras = false }
                        if let ing = try? await AnalizadorFotoComida.buscarPorCodigoBarras(codigo) {
                            comida.ingredientes.append(ing)
                        } else {
                            mensajeError = "No se encontró el producto \(codigo) en Open Food Facts."
                        }
                    }
                }
            }
            .onAppear {
                if abrirBuscadorAlInicio && comida.ingredientes.isEmpty {
                    mostrarBuscador = true
                }
            }
            .alert(
                "Aviso",
                isPresented: Binding(get: { mensajeError != nil }, set: { if !$0 { mensajeError = nil } })
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(mensajeError ?? "")
            }
            .overlay {
                if buscandoBarras {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        ProgressView("Consultando Open Food Facts...")
                            .padding(20)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }

    private func cerrarTodo() {
        dismiss()
        onFinalizar?()
    }

    private var resumenVivo: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Int(totales.calorias.rounded())) kcal")
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundStyle(Theme.nutricion)
                    Text("Peso neto estimado: \(Fmt.numero(comida.gramosTotales, decimales: 0)) g")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 12) {
                    badgeMacro("Prot", "\(Fmt.numero(totales.proteinas))g", Theme.dinero)
                    badgeMacro("Carb", "\(Fmt.numero(totales.carbohidratos))g", Color(hex: 0xF59E0B))
                    badgeMacro("Grasa", "\(Fmt.numero(totales.grasas))g", Color(hex: 0xEC4899))
                }
            }

            if !comida.notaUsuario.isEmpty {
                Text(comida.notaUsuario)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .tarjeta()
    }

    private func badgeMacro(_ titulo: String, _ valor: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(valor)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(color)
            Text(titulo)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var datosGenerales: some View {
        VStack(spacing: 10) {
            TextField("Nombre del plato", text: $comida.nombre)
                .font(.system(.headline, design: .rounded))
            Divider()
            Picker("Toma", selection: $comida.tipo) {
                ForEach(TipoComida.allCases) { t in
                    Text(t.nombre).tag(t)
                }
            }
            .pickerStyle(.segmented)
            Divider()
            DatePicker("Fecha y hora", selection: $comida.fecha, displayedComponents: [.date, .hourAndMinute])
                .font(.subheadline)
        }
        .tarjeta()
    }

    private var listaIngredientes: some View {
        VStack(spacing: 10) {
            HStack {
                TituloSeccion(texto: "Ingredientes y gramos", icono: "scalemass.fill")
                Menu {
                    Button {
                        mostrarBuscador = true
                    } label: {
                        Label("Buscar en tabla USDA", systemImage: "list.bullet.rectangle")
                    }
                    Button {
                        mostrarEscaner = true
                    } label: {
                        Label("Escanear código de barras", systemImage: "barcode.viewfinder")
                    }
                } label: {
                    Label("Añadir", systemImage: "plus")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .foregroundStyle(Color.white)
                        .vidrioTinte(Theme.nutricion, en: Capsule(), interactivo: true)
                }
            }

            if comida.ingredientes.isEmpty {
                EstadoVacio(
                    icono: "plus.circle",
                    titulo: "Sin ingredientes todavía",
                    subtitulo: "Pulsa «Añadir» para seleccionar alimentos reales de la tabla USDA o escanear un código de barras."
                )
                .tarjeta()
            } else {
                ForEach($comida.ingredientes) { $ing in
                    tarjetaIngrediente($ing)
                }
            }
        }
    }

    private func tarjetaIngrediente(_ ing: Binding<IngredienteComida>) -> some View {
        let item = ing.wrappedValue
        let n = item.nutrientesTotales
        let verCalculo = ingredienteDetalleId == item.id

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.nombre)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                    Text("\(item.estadoCoccion) · \(Int(n.calorias.rounded())) kcal · \(Fmt.numero(n.proteinas)) g prot")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if item.gramosMax > item.gramosMin {
                        Text("Rango visual estimado: \(Int(item.gramosMin))–\(Int(item.gramosMax)) g")
                            .font(.caption2)
                            .foregroundStyle(Theme.nutricion)
                    }
                }
                Spacer()
                Button(role: .destructive) {
                    comida.ingredientes.removeAll { $0.id == item.id }
                } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(6)
                }
            }

            HStack(spacing: 10) {
                Button {
                    ing.wrappedValue.gramos = max(1, (item.gramos - 10).rounded())
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                Slider(
                    value: ing.gramos,
                    in: 1...max(500, (max(item.gramos, item.gramosMax * 1.5)).rounded()),
                    step: 1
                )
                .tint(Theme.nutricion)

                Button {
                    ing.wrappedValue.gramos = (item.gramos + 10).rounded()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.nutricion)
                }
                .buttonStyle(.plain)

                HStack(spacing: 2) {
                    TextField("g", value: ing.gramos, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                        .frame(width: 48)
                    Text("g")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 8))
            }

            if !item.metodoCalculo.isEmpty || !item.dimensionesCm.isEmpty {
                Button {
                    withAnimation {
                        ingredienteDetalleId = verCalculo ? nil : item.id
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "info.circle")
                        Text(verCalculo ? "Ocultar cálculo de gramos" : "Cómo se estimó el peso")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.dinero)
                }
                .buttonStyle(.plain)

                if verCalculo {
                    VStack(alignment: .leading, spacing: 3) {
                        if !item.dimensionesCm.isEmpty {
                            Text("Dimensiones / porción: \(item.dimensionesCm) · Densidad: \(Fmt.numero(item.densidadGPorCm3, decimales: 2)) g/cm³")
                        }
                        if !item.metodoCalculo.isEmpty {
                            Text(item.metodoCalculo)
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .tarjeta()
    }

    private var bloqueMicronutrientes: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation { mostrarMicros.toggle() }
            } label: {
                HStack {
                    TituloSeccion(texto: "Vitaminas y minerales de este plato", icono: "pills.fill")
                    Image(systemName: mostrarMicros ? "chevron.up" : "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)

            if mostrarMicros {
                ForEach(Micronutriente.allCases) { m in
                    let val = m.valor(en: totales)
                    if val > 0.005 {
                        HStack {
                            Circle().fill(m.color).frame(width: 8, height: 8)
                            Text(m.nombre)
                                .font(.caption)
                            Spacer()
                            Text("\(Fmt.numero(val)) \(m.unidad)")
                                .font(.system(.caption, design: .rounded).weight(.bold))
                            let pct = Int(((val / max(0.01, m.metaDiaria(para: almacen.ajustesNutricion))) * 100).rounded())
                            Text("(\(pct)% VRN)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .tarjeta()
    }
}

// MARK: - Buscador en Catálogo Real USDA

struct BuscadorAlimentosSheet: View {
    @Environment(\.dismiss) private var dismiss
    var onElegir: (IngredienteComida) -> Void

    @State private var consulta = ""
    @State private var categoria: CategoriaAlimento? = nil
    @State private var seleccionado: AlimentoCatalogo? = nil
    @State private var gramos: Double = 100

    private var resultados: [AlimentoCatalogo] {
        NutricionDB.buscar(consulta).filter { item in
            categoria == nil || item.categoria == categoria
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            categoria = nil
                        } label: {
                            Text("Todos")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .foregroundStyle(categoria == nil ? Color.white : Theme.nutricion)
                                .background(categoria == nil ? Theme.nutricion : Theme.nutricion.opacity(0.14), in: Capsule())
                        }
                        ForEach(CategoriaAlimento.allCases) { cat in
                            Button {
                                categoria = (categoria == cat) ? nil : cat
                            } label: {
                                Text(cat.rawValue)
                                    .font(.system(.caption, design: .rounded).weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .foregroundStyle(categoria == cat ? Color.white : Theme.nutricion)
                                    .background(categoria == cat ? Theme.nutricion : Theme.nutricion.opacity(0.14), in: Capsule())
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }

                List(resultados) { item in
                    Button {
                        seleccionado = item
                        gramos = item.porcionEstandarG
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.nombre)
                                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("\(item.descripcionPorcion) · \(Int(item.por100g.calorias.rounded())) kcal / 100g · \(Fmt.numero(item.por100g.proteinas)) g prot")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(Theme.nutricion)
                        }
                    }
                    .listRowBackground(Color.clear)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .fondoApp()
            .navigationTitle("Tabla USDA / BEDCA")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $consulta, prompt: "Buscar pollo, salmón, huevo, avena...")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
            .sheet(item: $seleccionado) { alimento in
                SelectorPorcionSheet(alimento: alimento, gramosInicial: gramos) { g in
                    let ing = IngredienteComida(
                        claveCatalogo: alimento.clave,
                        nombre: alimento.nombre,
                        estadoCoccion: alimento.estadoCoccion,
                        gramos: g,
                        gramosMin: g,
                        gramosMax: g,
                        confianza: 1.0,
                        dimensionesCm: alimento.descripcionPorcion,
                        densidadGPorCm3: alimento.densidadGPorCm3,
                        metodoCalculo: "Base de datos real USDA / BEDCA por 100 g.",
                        por100g: alimento.por100g
                    )
                    onElegir(ing)
                    dismiss()
                }
                .presentationDetents([.medium])
            }
        }
    }
}

private struct SelectorPorcionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let alimento: AlimentoCatalogo
    @State private var gramos: Double
    var onConfirmar: (Double) -> Void

    init(alimento: AlimentoCatalogo, gramosInicial: Double, onConfirmar: @escaping (Double) -> Void) {
        self.alimento = alimento
        _gramos = State(initialValue: gramosInicial)
        self.onConfirmar = onConfirmar
    }

    var body: some View {
        let n = alimento.por100g.escalado(gramos: gramos)
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(alimento.nombre)
                        .font(.system(.headline, design: .rounded))
                    Text(alimento.descripcionPorcion)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 8) {
                    ForEach([0.5, 1.0, 1.5, 2.0], id: \.self) { mult in
                        let g = (alimento.porcionEstandarG * mult).rounded()
                        Button("\(Fmt.numero(mult))× (\(Int(g))g)") {
                            gramos = g
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.nutricion.opacity(0.14), in: Capsule())
                        .foregroundStyle(Theme.nutricion)
                    }
                }

                HStack {
                    Text("Cantidad exacta (gramos):")
                    Spacer()
                    TextField("g", value: $gramos, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .frame(width: 80)
                        .padding(8)
                        .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 10))
                }

                HStack(spacing: 12) {
                    Text("\(Int(n.calorias.rounded())) kcal").fontWeight(.bold).foregroundStyle(Theme.nutricion)
                    Text("· P: \(Fmt.numero(n.proteinas))g")
                    Text("· C: \(Fmt.numero(n.carbohidratos))g")
                    Text("· G: \(Fmt.numero(n.grasas))g")
                }
                .font(.subheadline)

                Button {
                    onConfirmar(max(1, gramos))
                    dismiss()
                } label: {
                    Text("Añadir (\(Fmt.numero(gramos, decimales: 0)) g)")
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .vidrioTinte(Theme.nutricion, en: RoundedRectangle(cornerRadius: 14), interactivo: true)
                }
                Spacer()
            }
            .padding(20)
            .navigationTitle("Elegir cantidad")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
            }
        }
    }
}

// MARK: - Ajustes de Nutrición (Perfil Mifflin-St Jeor + Clave API Gemini)

struct AjustesNutricionSheet: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var dismiss

    @State private var ajustes: AjustesNutricion
    @State private var probandoClave = false
    @State private var resultadoPrueba: String? = nil
    @State private var mostrarClave = false

    /// Los ajustes se cargan al crear la hoja (no en onAppear), así lo que escribes no se pisa.
    init(inicial: AjustesNutricion) {
        _ajustes = State(initialValue: inicial)
    }

    private var claveVacia: Bool {
        ModeloGemini.limpiarClave(ajustes.claveGemini).isEmpty
    }

    private func pegarClave() {
        if let texto = UIPasteboard.general.string {
            ajustes.claveGemini = ModeloGemini.limpiarClave(texto)
            resultadoPrueba = nil
        }
    }

    private func probarConexion() {
        let clave = ModeloGemini.limpiarClave(ajustes.claveGemini)
        let modelo = ajustes.modeloGemini
        probandoClave = true
        resultadoPrueba = nil
        Task {
            let res = await AnalizadorFotoComida.probarClaveGemini(clave, modelo: modelo)
            switch res {
            case .success(let msg): resultadoPrueba = msg
            case .failure(let err): resultadoPrueba = err.localizedDescription
            }
            probandoClave = false
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 8) {
                        Group {
                            if mostrarClave {
                                TextField("Pega aquí tu clave de Gemini", text: $ajustes.claveGemini)
                            } else {
                                SecureField("Pega aquí tu clave de Gemini", text: $ajustes.claveGemini)
                            }
                        }
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .font(.system(.footnote, design: .monospaced))

                        Button {
                            mostrarClave.toggle()
                        } label: {
                            Image(systemName: mostrarClave ? "eye.slash" : "eye")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }

                    Button {
                        pegarClave()
                    } label: {
                        Label("Pegar la clave del portapapeles", systemImage: "doc.on.clipboard")
                    }

                    Link(destination: URL(string: "https://aistudio.google.com/apikey")!) {
                        Label("Conseguir mi clave gratis (Google AI Studio)", systemImage: "key.fill")
                    }

                    Picker("Modelo de visión", selection: $ajustes.modeloGemini) {
                        ForEach(ModeloGemini.opciones) { opcion in
                            Text(opcion.nombre).tag(opcion.id)
                        }
                    }

                    Button {
                        probarConexion()
                    } label: {
                        HStack {
                            Text("Probar conexión con Gemini")
                            Spacer()
                            if probandoClave { ProgressView() }
                        }
                    }
                    .disabled(claveVacia || probandoClave)

                    if let msg = resultadoPrueba {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(msg.contains("verificada") ? Theme.nutricion : Color.red)
                    }
                } header: {
                    Text("IA Visión para fotos de comida (gratis)")
                } footer: {
                    Text("Es gratis y no pide tarjeta: entra en aistudio.google.com/apikey, pulsa «Crear clave de API», cópiala y pégala aquí.\n\nCon «Automático» la app elige sola un modelo gratuito que funcione con tu clave y cambia a otro si uno se agota o Google lo retira.\n\nPrivacidad: fuera de la UE, el EEE, Suiza y Reino Unido, Google puede usar lo que envíes en el plan gratuito para mejorar sus productos (y personas revisoras pueden leerlo); dentro de esas zonas se aplican las condiciones del plan de pago, que no lo hacen. Si prefieres no enviar nada, deja la clave vacía: la app analiza en tu iPhone con Apple Vision y la base real USDA. En ambos casos los valores se contrastan con USDA y Open Food Facts.")
                }

                Section("Perfil corporal (Mifflin-St Jeor + EFSA)") {
                    Picker("Sexo (ajusta vitaminas y TMB)", selection: $ajustes.sexo) {
                        ForEach(SexoNutricion.allCases) { s in
                            Text(s.nombre).tag(s)
                        }
                    }
                    Stepper("Edad: \(ajustes.edad) años", value: $ajustes.edad, in: 14...95)
                    HStack {
                        Text("Peso (kg)")
                        Spacer()
                        TextField("72", value: $ajustes.pesoKg, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                    }
                    HStack {
                        Text("Altura (cm)")
                        Spacer()
                        TextField("175", value: $ajustes.alturaCm, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 70)
                    }
                    Picker("Actividad", selection: $ajustes.actividad) {
                        ForEach(NivelActividadNutricion.allCases) { a in
                            Text(a.nombre).tag(a)
                        }
                    }
                    Picker("Objetivo", selection: $ajustes.objetivo) {
                        ForEach(ObjetivoNutricion.allCases) { o in
                            Text(o.nombre).tag(o)
                        }
                    }
                }

                Section("Metas diarias") {
                    Toggle("Usar metas manuales", isOn: $ajustes.usarMetasPersonalizadas.animation())
                    if ajustes.usarMetasPersonalizadas {
                        HStack {
                            Text("Calorías (kcal)")
                            Spacer()
                            TextField("2300", value: $ajustes.caloriasMetaPersonalizada, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("Proteínas (g)")
                            Spacer()
                            TextField("140", value: $ajustes.proteinasMetaPersonalizada, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("Carbohidratos (g)")
                            Spacer()
                            TextField("250", value: $ajustes.carbosMetaPersonalizada, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("Grasas (g)")
                            Spacer()
                            TextField("75", value: $ajustes.grasasMetaPersonalizada, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                    } else {
                        LabeledContent("Calorías calculadas", value: "\(Int(ajustes.caloriasObjetivo)) kcal")
                        LabeledContent("Proteínas (ISSN)", value: "\(Int(ajustes.proteinasObjetivoG)) g")
                        LabeledContent("Carbohidratos", value: "\(Int(ajustes.carbohidratosObjetivoG)) g")
                        LabeledContent("Grasas", value: "\(Int(ajustes.grasasObjetivoG)) g")
                        LabeledContent("Fibra (OMS/EFSA)", value: "\(Int(ajustes.fibraObjetivoG)) g")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle("Ajustes de nutrición")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        var final = ajustes
                        final.claveGemini = ModeloGemini.limpiarClave(final.claveGemini)
                        final.modeloGemini = ModeloGemini.normalizar(final.modeloGemini)
                        almacen.actualizarAjustesNutricion(final)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
