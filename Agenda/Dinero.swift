import SwiftUI

// MARK: - Monedas y denominaciones de efectivo

struct DenominacionEfectivo: Identifiable, Hashable {
    let id: String
    let etiqueta: String
    let valor: Double
    let esBillete: Bool
}

enum MonedaDinero: String, Codable, CaseIterable, Identifiable {
    case eur, usd, gbp, mxn, ars, cop

    var id: String { rawValue }

    var codigo: String { rawValue.uppercased() }

    var simbolo: String {
        switch self {
        case .eur: return "€"
        case .usd, .mxn, .ars, .cop: return "$"
        case .gbp: return "£"
        }
    }

    var nombre: String {
        switch self {
        case .eur: return "Euro (€)"
        case .usd: return "Dólar ($)"
        case .gbp: return "Libra (£)"
        case .mxn: return "Peso mexicano ($)"
        case .ars: return "Peso argentino ($)"
        case .cop: return "Peso colombiano ($)"
        }
    }

    var denominaciones: [DenominacionEfectivo] {
        switch self {
        case .eur:
            return [
                DenominacionEfectivo(id: "b-500", etiqueta: "500 €", valor: 500, esBillete: true),
                DenominacionEfectivo(id: "b-200", etiqueta: "200 €", valor: 200, esBillete: true),
                DenominacionEfectivo(id: "b-100", etiqueta: "100 €", valor: 100, esBillete: true),
                DenominacionEfectivo(id: "b-50", etiqueta: "50 €", valor: 50, esBillete: true),
                DenominacionEfectivo(id: "b-20", etiqueta: "20 €", valor: 20, esBillete: true),
                DenominacionEfectivo(id: "b-10", etiqueta: "10 €", valor: 10, esBillete: true),
                DenominacionEfectivo(id: "b-5", etiqueta: "5 €", valor: 5, esBillete: true),
                DenominacionEfectivo(id: "m-2", etiqueta: "2 €", valor: 2, esBillete: false),
                DenominacionEfectivo(id: "m-1", etiqueta: "1 €", valor: 1, esBillete: false),
                DenominacionEfectivo(id: "m-0.50", etiqueta: "0,50 €", valor: 0.50, esBillete: false),
                DenominacionEfectivo(id: "m-0.20", etiqueta: "0,20 €", valor: 0.20, esBillete: false),
                DenominacionEfectivo(id: "m-0.10", etiqueta: "0,10 €", valor: 0.10, esBillete: false),
                DenominacionEfectivo(id: "m-0.05", etiqueta: "0,05 €", valor: 0.05, esBillete: false),
                DenominacionEfectivo(id: "m-0.02", etiqueta: "0,02 €", valor: 0.02, esBillete: false),
                DenominacionEfectivo(id: "m-0.01", etiqueta: "0,01 €", valor: 0.01, esBillete: false)
            ]
        case .usd:
            return [
                DenominacionEfectivo(id: "b-100", etiqueta: "100 $", valor: 100, esBillete: true),
                DenominacionEfectivo(id: "b-50", etiqueta: "50 $", valor: 50, esBillete: true),
                DenominacionEfectivo(id: "b-20", etiqueta: "20 $", valor: 20, esBillete: true),
                DenominacionEfectivo(id: "b-10", etiqueta: "10 $", valor: 10, esBillete: true),
                DenominacionEfectivo(id: "b-5", etiqueta: "5 $", valor: 5, esBillete: true),
                DenominacionEfectivo(id: "b-2", etiqueta: "2 $", valor: 2, esBillete: true),
                DenominacionEfectivo(id: "b-1", etiqueta: "1 $", valor: 1, esBillete: true),
                DenominacionEfectivo(id: "m-0.50", etiqueta: "50 ¢", valor: 0.50, esBillete: false),
                DenominacionEfectivo(id: "m-0.25", etiqueta: "25 ¢", valor: 0.25, esBillete: false),
                DenominacionEfectivo(id: "m-0.10", etiqueta: "10 ¢", valor: 0.10, esBillete: false),
                DenominacionEfectivo(id: "m-0.05", etiqueta: "5 ¢", valor: 0.05, esBillete: false),
                DenominacionEfectivo(id: "m-0.01", etiqueta: "1 ¢", valor: 0.01, esBillete: false)
            ]
        case .gbp:
            return [
                DenominacionEfectivo(id: "b-50", etiqueta: "50 £", valor: 50, esBillete: true),
                DenominacionEfectivo(id: "b-20", etiqueta: "20 £", valor: 20, esBillete: true),
                DenominacionEfectivo(id: "b-10", etiqueta: "10 £", valor: 10, esBillete: true),
                DenominacionEfectivo(id: "b-5", etiqueta: "5 £", valor: 5, esBillete: true),
                DenominacionEfectivo(id: "m-2", etiqueta: "2 £", valor: 2, esBillete: false),
                DenominacionEfectivo(id: "m-1", etiqueta: "1 £", valor: 1, esBillete: false),
                DenominacionEfectivo(id: "m-0.50", etiqueta: "50 p", valor: 0.50, esBillete: false),
                DenominacionEfectivo(id: "m-0.20", etiqueta: "20 p", valor: 0.20, esBillete: false),
                DenominacionEfectivo(id: "m-0.10", etiqueta: "10 p", valor: 0.10, esBillete: false),
                DenominacionEfectivo(id: "m-0.05", etiqueta: "5 p", valor: 0.05, esBillete: false),
                DenominacionEfectivo(id: "m-0.02", etiqueta: "2 p", valor: 0.02, esBillete: false),
                DenominacionEfectivo(id: "m-0.01", etiqueta: "1 p", valor: 0.01, esBillete: false)
            ]
        case .mxn:
            return [
                DenominacionEfectivo(id: "b-1000", etiqueta: "1.000 $", valor: 1000, esBillete: true),
                DenominacionEfectivo(id: "b-500", etiqueta: "500 $", valor: 500, esBillete: true),
                DenominacionEfectivo(id: "b-200", etiqueta: "200 $", valor: 200, esBillete: true),
                DenominacionEfectivo(id: "b-100", etiqueta: "100 $", valor: 100, esBillete: true),
                DenominacionEfectivo(id: "b-50", etiqueta: "50 $", valor: 50, esBillete: true),
                DenominacionEfectivo(id: "b-20", etiqueta: "20 $", valor: 20, esBillete: true),
                DenominacionEfectivo(id: "m-20", etiqueta: "20 $ (moneda)", valor: 20, esBillete: false),
                DenominacionEfectivo(id: "m-10", etiqueta: "10 $", valor: 10, esBillete: false),
                DenominacionEfectivo(id: "m-5", etiqueta: "5 $", valor: 5, esBillete: false),
                DenominacionEfectivo(id: "m-2", etiqueta: "2 $", valor: 2, esBillete: false),
                DenominacionEfectivo(id: "m-1", etiqueta: "1 $", valor: 1, esBillete: false),
                DenominacionEfectivo(id: "m-0.50", etiqueta: "0,50 $", valor: 0.50, esBillete: false)
            ]
        case .ars:
            return [
                DenominacionEfectivo(id: "b-20000", etiqueta: "20.000 $", valor: 20000, esBillete: true),
                DenominacionEfectivo(id: "b-10000", etiqueta: "10.000 $", valor: 10000, esBillete: true),
                DenominacionEfectivo(id: "b-2000", etiqueta: "2.000 $", valor: 2000, esBillete: true),
                DenominacionEfectivo(id: "b-1000", etiqueta: "1.000 $", valor: 1000, esBillete: true),
                DenominacionEfectivo(id: "b-500", etiqueta: "500 $", valor: 500, esBillete: true),
                DenominacionEfectivo(id: "b-200", etiqueta: "200 $", valor: 200, esBillete: true),
                DenominacionEfectivo(id: "b-100", etiqueta: "100 $", valor: 100, esBillete: true),
                DenominacionEfectivo(id: "m-50", etiqueta: "50 $", valor: 50, esBillete: false),
                DenominacionEfectivo(id: "m-10", etiqueta: "10 $", valor: 10, esBillete: false),
                DenominacionEfectivo(id: "m-5", etiqueta: "5 $", valor: 5, esBillete: false),
                DenominacionEfectivo(id: "m-2", etiqueta: "2 $", valor: 2, esBillete: false),
                DenominacionEfectivo(id: "m-1", etiqueta: "1 $", valor: 1, esBillete: false)
            ]
        case .cop:
            return [
                DenominacionEfectivo(id: "b-100000", etiqueta: "100.000 $", valor: 100000, esBillete: true),
                DenominacionEfectivo(id: "b-50000", etiqueta: "50.000 $", valor: 50000, esBillete: true),
                DenominacionEfectivo(id: "b-20000", etiqueta: "20.000 $", valor: 20000, esBillete: true),
                DenominacionEfectivo(id: "b-10000", etiqueta: "10.000 $", valor: 10000, esBillete: true),
                DenominacionEfectivo(id: "b-5000", etiqueta: "5.000 $", valor: 5000, esBillete: true),
                DenominacionEfectivo(id: "b-2000", etiqueta: "2.000 $", valor: 2000, esBillete: true),
                DenominacionEfectivo(id: "m-1000", etiqueta: "1.000 $", valor: 1000, esBillete: false),
                DenominacionEfectivo(id: "m-500", etiqueta: "500 $", valor: 500, esBillete: false),
                DenominacionEfectivo(id: "m-200", etiqueta: "200 $", valor: 200, esBillete: false),
                DenominacionEfectivo(id: "m-100", etiqueta: "100 $", valor: 100, esBillete: false),
                DenominacionEfectivo(id: "m-50", etiqueta: "50 $", valor: 50, esBillete: false)
            ]
        }
    }
}

// MARK: - Enumeraciones de finanzas

enum TipoMovimiento: String, Codable, CaseIterable, Identifiable {
    case gasto, ingreso, transferencia

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .gasto: return "Gasto"
        case .ingreso: return "Ingreso"
        case .transferencia: return "Transferencia"
        }
    }

    var icono: String {
        switch self {
        case .gasto: return "arrow.down.left"
        case .ingreso: return "arrow.up.right"
        case .transferencia: return "arrow.left.arrow.right"
        }
    }

    var color: Color {
        switch self {
        case .gasto: return Color(hex: 0xEF4444)
        case .ingreso: return Color(hex: 0x10B981)
        case .transferencia: return Color(hex: 0x3B82F6)
        }
    }
}

enum FrecuenciaMovimiento: String, Codable, CaseIterable, Identifiable {
    case nunca, semanal, mensual, anual

    var id: String { rawValue }

    var etiqueta: String {
        switch self {
        case .nunca: return "Puntual"
        case .semanal: return "Cada semana"
        case .mensual: return "Cada mes"
        case .anual: return "Cada año"
        }
    }

    func siguienteFecha(desde fecha: Date) -> Date? {
        let cal = Calendar.app
        switch self {
        case .nunca: return nil
        case .semanal: return cal.date(byAdding: .day, value: 7, to: fecha)
        case .mensual: return cal.date(byAdding: .month, value: 1, to: fecha)
        case .anual: return cal.date(byAdding: .year, value: 1, to: fecha)
        }
    }
}

enum PeriodoDinero: String, Codable, CaseIterable, Identifiable {
    case semana, mes, anio, todo

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .semana: return "Semana"
        case .mes: return "Mes"
        case .anio: return "Año"
        case .todo: return "Todo"
        }
    }
}

enum PeriodoPresupuesto: String, Codable, CaseIterable, Identifiable {
    case diario, semanal, mensual, anual

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .diario: return "Diario"
        case .semanal: return "Semanal"
        case .mensual: return "Mensual"
        case .anual: return "Anual"
        }
    }

    func intervaloActual(referencia: Date = Date()) -> DateInterval {
        let cal = Calendar.app
        let inicioDia = cal.startOfDay(for: referencia)
        switch self {
        case .diario:
            let fin = cal.date(byAdding: .day, value: 1, to: inicioDia) ?? referencia
            return DateInterval(start: inicioDia, end: fin)
        case .semanal:
            return cal.dateInterval(of: .weekOfYear, for: referencia) ?? DateInterval(start: inicioDia, duration: 7 * 86400)
        case .mensual:
            return cal.dateInterval(of: .month, for: referencia) ?? DateInterval(start: inicioDia, duration: 30 * 86400)
        case .anual:
            return cal.dateInterval(of: .year, for: referencia) ?? DateInterval(start: inicioDia, duration: 365 * 86400)
        }
    }
}

// MARK: - Carteras (Wallets)

struct Cartera: Identifiable, Codable, Hashable {
    var id = UUID()
    var nombre = ""
    var icono = "creditcard.fill"
    var colorHex: UInt32 = 0x2563EB
    var saldoInicial: Double = 0
    var incluirEnTotal = true
    var esEfectivo = false
    var archivada = false

    enum CodingKeys: String, CodingKey {
        case id, nombre, icono, colorHex, saldoInicial, incluirEnTotal, esEfectivo, archivada
    }

    var color: Color { Color(hex: colorHex) }
}

extension Cartera {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        icono = try c.decodeIfPresent(String.self, forKey: .icono) ?? "creditcard.fill"
        colorHex = try c.decodeIfPresent(UInt32.self, forKey: .colorHex) ?? 0x2563EB
        saldoInicial = try c.decodeIfPresent(Double.self, forKey: .saldoInicial) ?? 0
        incluirEnTotal = try c.decodeIfPresent(Bool.self, forKey: .incluirEnTotal) ?? true
        esEfectivo = try c.decodeIfPresent(Bool.self, forKey: .esEfectivo) ?? false
        archivada = try c.decodeIfPresent(Bool.self, forKey: .archivada) ?? false
    }

    static func predeterminadas() -> [Cartera] {
        [
            Cartera(nombre: "Efectivo", icono: "banknote.fill", colorHex: 0x10B981, saldoInicial: 0, incluirEnTotal: true, esEfectivo: true),
            Cartera(nombre: "Cuenta bancaria", icono: "building.columns.fill", colorHex: 0x2563EB, saldoInicial: 0, incluirEnTotal: true, esEfectivo: false),
            Cartera(nombre: "Ahorros", icono: "shield.fill", colorHex: 0x8B5CF6, saldoInicial: 0, incluirEnTotal: true, esEfectivo: false)
        ]
    }

    static let iconosDisponibles = [
        "banknote.fill", "building.columns.fill", "creditcard.fill", "wallet.pass.fill",
        "shield.fill", "tray.full.fill", "bag.fill", "chart.line.uptrend.xyaxis"
    ]

    static let coloresDisponibles: [UInt32] = [
        0x10B981, 0x2563EB, 0x8B5CF6, 0x06B6D4, 0xF59E0B, 0xEF4444, 0xEC4899, 0x14B8A6
    ]
}

// MARK: - Categorías de dinero (Soldi-style con subcategorías)

struct CategoriaDinero: Identifiable, Codable, Hashable {
    var id: String
    var nombre: String
    var tipo: TipoMovimiento
    var icono: String
    var colorHex: UInt32
    var subcategorias: [String] = []

    enum CodingKeys: String, CodingKey {
        case id, nombre, tipo, icono, colorHex, subcategorias
    }

    var color: Color { Color(hex: colorHex) }

    init(id: String = UUID().uuidString, nombre: String, tipo: TipoMovimiento, icono: String, colorHex: UInt32, subcategorias: [String] = []) {
        self.id = id
        self.nombre = nombre
        self.tipo = tipo
        self.icono = icono
        self.colorHex = colorHex
        self.subcategorias = subcategorias
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? "Otros"
        tipo = try c.decodeIfPresent(TipoMovimiento.self, forKey: .tipo) ?? .gasto
        icono = try c.decodeIfPresent(String.self, forKey: .icono) ?? "tag.fill"
        colorHex = try c.decodeIfPresent(UInt32.self, forKey: .colorHex) ?? 0x6C5CE7
        subcategorias = try c.decodeIfPresent([String].self, forKey: .subcategorias) ?? []
    }

    static let predeterminadas: [CategoriaDinero] = [
        // Gastos
        CategoriaDinero(id: "g-comida", nombre: "Alimentación", tipo: .gasto, icono: "cart.fill", colorHex: 0x10B981, subcategorias: ["Supermercado", "Fruta y verdura", "Café", "Panadería"]),
        CategoriaDinero(id: "g-restaurante", nombre: "Restaurantes", tipo: .gasto, icono: "fork.knife", colorHex: 0xF59E0B, subcategorias: ["Comida fuera", "Cena", "Delivery", "Copas"]),
        CategoriaDinero(id: "g-transporte", nombre: "Transporte", tipo: .gasto, icono: "car.fill", colorHex: 0x3B82F6, subcategorias: ["Gasolina", "Transporte público", "Taxi / VTC", "Mantenimiento"]),
        CategoriaDinero(id: "g-casa", nombre: "Casa y facturas", tipo: .gasto, icono: "house.fill", colorHex: 0x6366F1, subcategorias: ["Alquiler / Hipoteca", "Luz y gas", "Internet / Móvil", "Hogar"]),
        CategoriaDinero(id: "g-ocio", nombre: "Ocio", tipo: .gasto, icono: "gamecontroller.fill", colorHex: 0xEC4899, subcategorias: ["Cine", "Viajes", "Juegos", "Eventos"]),
        CategoriaDinero(id: "g-salud", nombre: "Salud", tipo: .gasto, icono: "heart.fill", colorHex: 0xEF4444, subcategorias: ["Farmacia", "Médico", "Dentista", "Suplementos"]),
        CategoriaDinero(id: "g-deporte", nombre: "Deporte", tipo: .gasto, icono: "dumbbell.fill", colorHex: 0xFF7A45, subcategorias: ["Gimnasio", "Equipamiento", "Ropa deportiva"]),
        CategoriaDinero(id: "g-compras", nombre: "Compras", tipo: .gasto, icono: "bag.fill", colorHex: 0xA855F7, subcategorias: ["Ropa", "Tecnología", "Regalos", "Belleza"]),
        CategoriaDinero(id: "g-suscripciones", nombre: "Suscripciones", tipo: .gasto, icono: "repeat.circle.fill", colorHex: 0x06B6D4, subcategorias: ["Streaming", "Apps", "Música"]),
        CategoriaDinero(id: "g-estudios", nombre: "Estudios", tipo: .gasto, icono: "graduationcap.fill", colorHex: 0x8B5CF6, subcategorias: ["Libros", "Cursos", "Material"]),
        CategoriaDinero(id: "g-ajuste", nombre: "Ajuste efectivo", tipo: .gasto, icono: "banknote.fill", colorHex: 0x64748B, subcategorias: ["Arqueo de caja"]),
        CategoriaDinero(id: "g-otros", nombre: "Otros gastos", tipo: .gasto, icono: "tag.fill", colorHex: 0x94A3B8, subcategorias: []),

        // Ingresos
        CategoriaDinero(id: "i-nomina", nombre: "Nómina", tipo: .ingreso, icono: "briefcase.fill", colorHex: 0x10B981, subcategorias: ["Salario", "Paga extra"]),
        CategoriaDinero(id: "i-freelance", nombre: "Trabajos", tipo: .ingreso, icono: "laptopcomputer", colorHex: 0x3B82F6, subcategorias: ["Freelance", "Ventas", "Clases"]),
        CategoriaDinero(id: "i-regalo", nombre: "Regalo", tipo: .ingreso, icono: "gift.fill", colorHex: 0xEC4899, subcategorias: ["Familia", "Cumpleaños"]),
        CategoriaDinero(id: "i-inversion", nombre: "Inversiones", tipo: .ingreso, icono: "chart.line.uptrend.xyaxis", colorHex: 0x8B5CF6, subcategorias: ["Intereses", "Dividendos", "Cashback"]),
        CategoriaDinero(id: "i-ajuste", nombre: "Arqueo / Conteo", tipo: .ingreso, icono: "banknote.fill", colorHex: 0x06B6D4, subcategorias: ["Conteo de efectivo"]),
        CategoriaDinero(id: "i-otros", nombre: "Otros ingresos", tipo: .ingreso, icono: "sparkles", colorHex: 0x14B8A6, subcategorias: ["Reembolso"])
    ]
}

// MARK: - Movimiento (Gasto / Ingreso / Transferencia)

struct MovimientoDinero: Identifiable, Codable, Hashable {
    var id = UUID()
    var tipo: TipoMovimiento = .gasto
    var importe: Double = 0
    var fecha = Date()
    var titulo = ""
    var notas = ""
    var categoriaId = "g-comida"
    var subcategoria = ""
    var carteraId = UUID()
    var carteraDestinoId: UUID? = nil
    var frecuencia: FrecuenciaMovimiento = .nunca
    var proximaRepeticion: Date? = nil
    var fotoRecibo: String? = nil
    var origenRecurrenteId: UUID? = nil

    enum CodingKeys: String, CodingKey {
        case id, tipo, importe, fecha, titulo, notas, categoriaId, subcategoria
        case carteraId, carteraDestinoId, frecuencia, proximaRepeticion, fotoRecibo, origenRecurrenteId
    }
}

extension MovimientoDinero {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        tipo = try c.decodeIfPresent(TipoMovimiento.self, forKey: .tipo) ?? .gasto
        importe = try c.decodeIfPresent(Double.self, forKey: .importe) ?? 0
        fecha = try c.decodeIfPresent(Date.self, forKey: .fecha) ?? Date()
        titulo = try c.decodeIfPresent(String.self, forKey: .titulo) ?? ""
        notas = try c.decodeIfPresent(String.self, forKey: .notas) ?? ""
        categoriaId = try c.decodeIfPresent(String.self, forKey: .categoriaId) ?? "g-otros"
        subcategoria = try c.decodeIfPresent(String.self, forKey: .subcategoria) ?? ""
        carteraId = try c.decodeIfPresent(UUID.self, forKey: .carteraId) ?? UUID()
        carteraDestinoId = try c.decodeIfPresent(UUID.self, forKey: .carteraDestinoId)
        frecuencia = try c.decodeIfPresent(FrecuenciaMovimiento.self, forKey: .frecuencia) ?? .nunca
        proximaRepeticion = try c.decodeIfPresent(Date.self, forKey: .proximaRepeticion)
        fotoRecibo = try c.decodeIfPresent(String.self, forKey: .fotoRecibo)
        origenRecurrenteId = try c.decodeIfPresent(UUID.self, forKey: .origenRecurrenteId)
    }
}

// MARK: - Presupuestos y Arqueo de Caja

struct PresupuestoDinero: Identifiable, Codable, Hashable {
    var id = UUID()
    var nombre = ""
    var categoriaId: String? = nil
    var limite: Double = 300
    var periodo: PeriodoPresupuesto = .mensual

    enum CodingKeys: String, CodingKey {
        case id, nombre, categoriaId, limite, periodo
    }
}

extension PresupuestoDinero {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        categoriaId = try c.decodeIfPresent(String.self, forKey: .categoriaId)
        limite = try c.decodeIfPresent(Double.self, forKey: .limite) ?? 300
        periodo = try c.decodeIfPresent(PeriodoPresupuesto.self, forKey: .periodo) ?? .mensual
    }
}

struct ArqueoCaja: Identifiable, Codable, Hashable {
    var id = UUID()
    var fecha = Date()
    var moneda: MonedaDinero = .eur
    var conteo: [String: Int] = [:]
    var totalContado: Double = 0
    var carteraId: UUID? = nil
    var saldoEsperado: Double? = nil
    var nota = ""

    enum CodingKeys: String, CodingKey {
        case id, fecha, moneda, conteo, totalContado, carteraId, saldoEsperado, nota
    }

    var diferencia: Double? {
        guard let esperado = saldoEsperado else { return nil }
        return totalContado - esperado
    }
}

extension ArqueoCaja {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        fecha = try c.decodeIfPresent(Date.self, forKey: .fecha) ?? Date()
        moneda = try c.decodeIfPresent(MonedaDinero.self, forKey: .moneda) ?? .eur
        conteo = try c.decodeIfPresent([String: Int].self, forKey: .conteo) ?? [:]
        totalContado = try c.decodeIfPresent(Double.self, forKey: .totalContado) ?? 0
        carteraId = try c.decodeIfPresent(UUID.self, forKey: .carteraId)
        saldoEsperado = try c.decodeIfPresent(Double.self, forKey: .saldoEsperado)
        nota = try c.decodeIfPresent(String.self, forKey: .nota) ?? ""
    }
}

struct AjustesDinero: Codable, Hashable {
    var moneda: MonedaDinero = .eur
    var ocultarSaldos = false

    enum CodingKeys: String, CodingKey {
        case moneda, ocultarSaldos
    }
}

extension AjustesDinero {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        moneda = try c.decodeIfPresent(MonedaDinero.self, forKey: .moneda) ?? .eur
        ocultarSaldos = try c.decodeIfPresent(Bool.self, forKey: .ocultarSaldos) ?? false
    }
}
