import SwiftUI

// MARK: - Perfil nutricional completo (Macros + 11 Vitaminas + 6 Minerales)

struct ValoresNutricionales: Codable, Hashable {
    var calorias: Double = 0          // kcal
    var proteinas: Double = 0         // g
    var carbohidratos: Double = 0     // g
    var azucares: Double = 0          // g
    var fibra: Double = 0             // g
    var grasas: Double = 0            // g
    var grasasSaturadas: Double = 0   // g

    // Vitaminas
    var vitaminaA: Double = 0         // µg RAE
    var vitaminaC: Double = 0         // mg
    var vitaminaD: Double = 0         // µg
    var vitaminaE: Double = 0         // mg α-TE
    var vitaminaK: Double = 0         // µg
    var vitaminaB1: Double = 0        // mg (Tiamina)
    var vitaminaB2: Double = 0        // mg (Riboflavina)
    var vitaminaB3: Double = 0        // mg (Niacina)
    var vitaminaB6: Double = 0        // mg
    var vitaminaB9: Double = 0        // µg (Folato)
    var vitaminaB12: Double = 0       // µg

    // Minerales
    var calcio: Double = 0            // mg
    var hierro: Double = 0            // mg
    var magnesio: Double = 0          // mg
    var potasio: Double = 0           // mg
    var zinc: Double = 0              // mg
    var sodio: Double = 0             // mg

    enum CodingKeys: String, CodingKey {
        case calorias, proteinas, carbohidratos, azucares, fibra, grasas, grasasSaturadas
        case vitaminaA, vitaminaC, vitaminaD, vitaminaE, vitaminaK
        case vitaminaB1, vitaminaB2, vitaminaB3, vitaminaB6, vitaminaB9, vitaminaB12
        case calcio, hierro, magnesio, potasio, zinc, sodio
    }

    static let cero = ValoresNutricionales()

    func escalado(gramos: Double) -> ValoresNutricionales {
        let f = max(0, gramos) / 100.0
        return ValoresNutricionales(
            calorias: calorias * f,
            proteinas: proteinas * f,
            carbohidratos: carbohidratos * f,
            azucares: azucares * f,
            fibra: fibra * f,
            grasas: grasas * f,
            grasasSaturadas: grasasSaturadas * f,
            vitaminaA: vitaminaA * f,
            vitaminaC: vitaminaC * f,
            vitaminaD: vitaminaD * f,
            vitaminaE: vitaminaE * f,
            vitaminaK: vitaminaK * f,
            vitaminaB1: vitaminaB1 * f,
            vitaminaB2: vitaminaB2 * f,
            vitaminaB3: vitaminaB3 * f,
            vitaminaB6: vitaminaB6 * f,
            vitaminaB9: vitaminaB9 * f,
            vitaminaB12: vitaminaB12 * f,
            calcio: calcio * f,
            hierro: hierro * f,
            magnesio: magnesio * f,
            potasio: potasio * f,
            zinc: zinc * f,
            sodio: sodio * f
        )
    }

    static func + (lhs: ValoresNutricionales, rhs: ValoresNutricionales) -> ValoresNutricionales {
        ValoresNutricionales(
            calorias: lhs.calorias + rhs.calorias,
            proteinas: lhs.proteinas + rhs.proteinas,
            carbohidratos: lhs.carbohidratos + rhs.carbohidratos,
            azucares: lhs.azucares + rhs.azucares,
            fibra: lhs.fibra + rhs.fibra,
            grasas: lhs.grasas + rhs.grasas,
            grasasSaturadas: lhs.grasasSaturadas + rhs.grasasSaturadas,
            vitaminaA: lhs.vitaminaA + rhs.vitaminaA,
            vitaminaC: lhs.vitaminaC + rhs.vitaminaC,
            vitaminaD: lhs.vitaminaD + rhs.vitaminaD,
            vitaminaE: lhs.vitaminaE + rhs.vitaminaE,
            vitaminaK: lhs.vitaminaK + rhs.vitaminaK,
            vitaminaB1: lhs.vitaminaB1 + rhs.vitaminaB1,
            vitaminaB2: lhs.vitaminaB2 + rhs.vitaminaB2,
            vitaminaB3: lhs.vitaminaB3 + rhs.vitaminaB3,
            vitaminaB6: lhs.vitaminaB6 + rhs.vitaminaB6,
            vitaminaB9: lhs.vitaminaB9 + rhs.vitaminaB9,
            vitaminaB12: lhs.vitaminaB12 + rhs.vitaminaB12,
            calcio: lhs.calcio + rhs.calcio,
            hierro: lhs.hierro + rhs.hierro,
            magnesio: lhs.magnesio + rhs.magnesio,
            potasio: lhs.potasio + rhs.potasio,
            zinc: lhs.zinc + rhs.zinc,
            sodio: lhs.sodio + rhs.sodio
        )
    }

    /// Validación energética Atwater: si las kcal reportadas se desvían mucho de 4P+4C+9G, se corrigen.
    func normalizadoAtwater() -> ValoresNutricionales {
        var copia = self
        let atwater = 4.0 * max(0, proteinas) + 4.0 * max(0, carbohidratos) + 9.0 * max(0, grasas)
        if atwater > 10 {
            if copia.calorias <= 0 || abs(copia.calorias - atwater) / atwater > 0.30 {
                copia.calorias = atwater.rounded()
            }
        }
        return copia
    }
}

extension ValoresNutricionales {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        calorias = try c.decodeIfPresent(Double.self, forKey: .calorias) ?? 0
        proteinas = try c.decodeIfPresent(Double.self, forKey: .proteinas) ?? 0
        carbohidratos = try c.decodeIfPresent(Double.self, forKey: .carbohidratos) ?? 0
        azucares = try c.decodeIfPresent(Double.self, forKey: .azucares) ?? 0
        fibra = try c.decodeIfPresent(Double.self, forKey: .fibra) ?? 0
        grasas = try c.decodeIfPresent(Double.self, forKey: .grasas) ?? 0
        grasasSaturadas = try c.decodeIfPresent(Double.self, forKey: .grasasSaturadas) ?? 0
        vitaminaA = try c.decodeIfPresent(Double.self, forKey: .vitaminaA) ?? 0
        vitaminaC = try c.decodeIfPresent(Double.self, forKey: .vitaminaC) ?? 0
        vitaminaD = try c.decodeIfPresent(Double.self, forKey: .vitaminaD) ?? 0
        vitaminaE = try c.decodeIfPresent(Double.self, forKey: .vitaminaE) ?? 0
        vitaminaK = try c.decodeIfPresent(Double.self, forKey: .vitaminaK) ?? 0
        vitaminaB1 = try c.decodeIfPresent(Double.self, forKey: .vitaminaB1) ?? 0
        vitaminaB2 = try c.decodeIfPresent(Double.self, forKey: .vitaminaB2) ?? 0
        vitaminaB3 = try c.decodeIfPresent(Double.self, forKey: .vitaminaB3) ?? 0
        vitaminaB6 = try c.decodeIfPresent(Double.self, forKey: .vitaminaB6) ?? 0
        vitaminaB9 = try c.decodeIfPresent(Double.self, forKey: .vitaminaB9) ?? 0
        vitaminaB12 = try c.decodeIfPresent(Double.self, forKey: .vitaminaB12) ?? 0
        calcio = try c.decodeIfPresent(Double.self, forKey: .calcio) ?? 0
        hierro = try c.decodeIfPresent(Double.self, forKey: .hierro) ?? 0
        magnesio = try c.decodeIfPresent(Double.self, forKey: .magnesio) ?? 0
        potasio = try c.decodeIfPresent(Double.self, forKey: .potasio) ?? 0
        zinc = try c.decodeIfPresent(Double.self, forKey: .zinc) ?? 0
        sodio = try c.decodeIfPresent(Double.self, forKey: .sodio) ?? 0
    }
}

// MARK: - Catálogo uniforme de Vitaminas y Minerales (EFSA DRVs)

enum Micronutriente: String, CaseIterable, Identifiable {
    case vitaminaA, vitaminaC, vitaminaD, vitaminaE, vitaminaK
    case vitaminaB1, vitaminaB2, vitaminaB3, vitaminaB6, vitaminaB9, vitaminaB12
    case calcio, hierro, magnesio, potasio, zinc, sodio

    var id: String { rawValue }

    var esVitamina: Bool {
        switch self {
        case .calcio, .hierro, .magnesio, .potasio, .zinc, .sodio: return false
        default: return true
        }
    }

    var esLimiteMaximo: Bool { self == .sodio }

    var nombre: String {
        switch self {
        case .vitaminaA: return "Vitamina A"
        case .vitaminaC: return "Vitamina C"
        case .vitaminaD: return "Vitamina D"
        case .vitaminaE: return "Vitamina E"
        case .vitaminaK: return "Vitamina K"
        case .vitaminaB1: return "Vitamina B1 (Tiamina)"
        case .vitaminaB2: return "Vitamina B2 (Riboflavina)"
        case .vitaminaB3: return "Vitamina B3 (Niacina)"
        case .vitaminaB6: return "Vitamina B6"
        case .vitaminaB9: return "Vitamina B9 (Folato)"
        case .vitaminaB12: return "Vitamina B12"
        case .calcio: return "Calcio"
        case .hierro: return "Hierro"
        case .magnesio: return "Magnesio"
        case .potasio: return "Potasio"
        case .zinc: return "Zinc"
        case .sodio: return "Sodio"
        }
    }

    var nombreCorto: String {
        switch self {
        case .vitaminaA: return "Vit. A"
        case .vitaminaC: return "Vit. C"
        case .vitaminaD: return "Vit. D"
        case .vitaminaE: return "Vit. E"
        case .vitaminaK: return "Vit. K"
        case .vitaminaB1: return "Vit. B1"
        case .vitaminaB2: return "Vit. B2"
        case .vitaminaB3: return "Vit. B3"
        case .vitaminaB6: return "Vit. B6"
        case .vitaminaB9: return "Folato B9"
        case .vitaminaB12: return "Vit. B12"
        case .calcio: return "Calcio"
        case .hierro: return "Hierro"
        case .magnesio: return "Magnesio"
        case .potasio: return "Potasio"
        case .zinc: return "Zinc"
        case .sodio: return "Sodio (máx.)"
        }
    }

    var unidad: String {
        switch self {
        case .vitaminaA, .vitaminaD, .vitaminaK, .vitaminaB9, .vitaminaB12:
            return "µg"
        default:
            return "mg"
        }
    }

    var funcionBreve: String {
        switch self {
        case .vitaminaA: return "Visión, piel e inmunidad"
        case .vitaminaC: return "Defensas, colágeno y absorción de hierro"
        case .vitaminaD: return "Huesos, músculo y sistema inmune"
        case .vitaminaE: return "Antioxidante celular"
        case .vitaminaK: return "Coagulación y salud ósea"
        case .vitaminaB1: return "Metabolismo energético y nervioso"
        case .vitaminaB2: return "Producción de energía celular"
        case .vitaminaB3: return "Metabolismo de carbohidratos y grasas"
        case .vitaminaB6: return "Síntesis de aminoácidos y neurotransmisores"
        case .vitaminaB9: return "División celular y glóbulos rojos"
        case .vitaminaB12: return "Sistema nervioso y glóbulos rojos"
        case .calcio: return "Estructura ósea y contracción muscular"
        case .hierro: return "Transporte de oxígeno en sangre"
        case .magnesio: return "Función muscular, sueño y energía"
        case .potasio: return "Equilibrio hídrico y presión arterial"
        case .zinc: return "Recuperación muscular, piel e inmunidad"
        case .sodio: return "Equilibrio electrolítico (límite OMS 2.000 mg)"
        }
    }

    var color: Color {
        switch self {
        case .vitaminaA: return Color(hex: 0xF97316)
        case .vitaminaC: return Color(hex: 0xF59E0B)
        case .vitaminaD: return Color(hex: 0xEAB308)
        case .vitaminaE: return Color(hex: 0x84CC16)
        case .vitaminaK: return Color(hex: 0x10B981)
        case .vitaminaB1, .vitaminaB2, .vitaminaB3, .vitaminaB6, .vitaminaB9, .vitaminaB12:
            return Color(hex: 0x3B82F6)
        case .calcio: return Color(hex: 0x06B6D4)
        case .hierro: return Color(hex: 0xEF4444)
        case .magnesio: return Color(hex: 0x8B5CF6)
        case .potasio: return Color(hex: 0x14B8A6)
        case .zinc: return Color(hex: 0x6366F1)
        case .sodio: return Color(hex: 0x64748B)
        }
    }

    func valor(en v: ValoresNutricionales) -> Double {
        switch self {
        case .vitaminaA: return v.vitaminaA
        case .vitaminaC: return v.vitaminaC
        case .vitaminaD: return v.vitaminaD
        case .vitaminaE: return v.vitaminaE
        case .vitaminaK: return v.vitaminaK
        case .vitaminaB1: return v.vitaminaB1
        case .vitaminaB2: return v.vitaminaB2
        case .vitaminaB3: return v.vitaminaB3
        case .vitaminaB6: return v.vitaminaB6
        case .vitaminaB9: return v.vitaminaB9
        case .vitaminaB12: return v.vitaminaB12
        case .calcio: return v.calcio
        case .hierro: return v.hierro
        case .magnesio: return v.magnesio
        case .potasio: return v.potasio
        case .zinc: return v.zinc
        case .sodio: return v.sodio
        }
    }

    /// Valores de Referencia EFSA (PRI / AI) para adultos según sexo, más límite OMS para sodio.
    func metaDiaria(para perfil: AjustesNutricion) -> Double {
        let esHombre = perfil.sexo == .hombre
        switch self {
        case .vitaminaA: return esHombre ? 750 : 650
        case .vitaminaC: return esHombre ? 110 : 95
        case .vitaminaD: return 15
        case .vitaminaE: return esHombre ? 13 : 11
        case .vitaminaK: return 70
        case .vitaminaB1: return esHombre ? 1.2 : 1.0
        case .vitaminaB2: return 1.6
        case .vitaminaB3: return esHombre ? 16 : 14
        case .vitaminaB6: return esHombre ? 1.7 : 1.6
        case .vitaminaB9: return 330
        case .vitaminaB12: return 4.0
        case .calcio: return 950
        case .hierro: return esHombre ? 11 : 16
        case .magnesio: return esHombre ? 350 : 300
        case .potasio: return 3500
        case .zinc: return esHombre ? 11 : 8
        case .sodio: return 2000
        }
    }
}

// MARK: - Modelos de registro de comidas y estimación de gramos

enum TipoComida: String, Codable, CaseIterable, Identifiable {
    case desayuno, comida, merienda, cena, snack

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .desayuno: return "Desayuno"
        case .comida: return "Comida"
        case .merienda: return "Merienda"
        case .cena: return "Cena"
        case .snack: return "Snack"
        }
    }

    var icono: String {
        switch self {
        case .desayuno: return "sunrise.fill"
        case .comida: return "sun.max.fill"
        case .merienda: return "cup.and.saucer.fill"
        case .cena: return "moon.stars.fill"
        case .snack: return "sparkles"
        }
    }

    var color: Color {
        switch self {
        case .desayuno: return Color(hex: 0xF59E0B)
        case .comida: return Color(hex: 0x16A34A)
        case .merienda: return Color(hex: 0x06B6D4)
        case .cena: return Color(hex: 0x6366F1)
        case .snack: return Color(hex: 0xEC4899)
        }
    }

    static func sugeridoPorHora(_ fecha: Date = Date()) -> TipoComida {
        let h = Calendar.app.component(.hour, from: fecha)
        switch h {
        case 5..<12: return .desayuno
        case 12..<16: return .comida
        case 16..<20: return .merienda
        case 20..<24, 0..<5: return .cena
        default: return .snack
        }
    }
}

enum ReferenciaFotoPlato: String, Codable, CaseIterable, Identifiable {
    case auto, platoGrande, platoMediano, bol, tupper, sinReferencia

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .auto: return "Auto (cubiertos/plato)"
        case .platoGrande: return "Plato grande (~26 cm)"
        case .platoMediano: return "Plato mediano (~21 cm)"
        case .bol: return "Bol / hondo (~16 cm)"
        case .tupper: return "Tupper (~750 ml)"
        case .sinReferencia: return "Primer plano / sin plato"
        }
    }

    var factorEscalaOffline: Double {
        switch self {
        case .auto: return 1.0
        case .platoGrande: return 1.20
        case .platoMediano: return 0.95
        case .bol: return 1.05
        case .tupper: return 1.15
        case .sinReferencia: return 0.85
        }
    }
}

enum OrigenAnalisisComida: String, Codable, Hashable {
    case iaGemini, visionOffline, codigoBarras, manual

    var etiqueta: String {
        switch self {
        case .iaGemini: return "IA Visión · Foto"
        case .visionOffline: return "Visión local · USDA"
        case .codigoBarras: return "Código de barras"
        case .manual: return "Catálogo USDA"
        }
    }

    var icono: String {
        switch self {
        case .iaGemini: return "sparkles"
        case .visionOffline: return "camera.viewfinder"
        case .codigoBarras: return "barcode.viewfinder"
        case .manual: return "list.bullet.rectangle"
        }
    }
}

struct IngredienteComida: Identifiable, Codable, Hashable {
    var id = UUID()
    var claveCatalogo: String? = nil
    var nombre = ""
    var estadoCoccion = "Estándar"
    var gramos: Double = 100
    var gramosMin: Double = 85
    var gramosMax: Double = 115
    var confianza: Double = 0.85
    var dimensionesCm = ""
    var densidadGPorCm3: Double = 0.9
    var metodoCalculo = ""
    var por100g = ValoresNutricionales()

    enum CodingKeys: String, CodingKey {
        case id, claveCatalogo, nombre, estadoCoccion, gramos, gramosMin, gramosMax
        case confianza, dimensionesCm, densidadGPorCm3, metodoCalculo, por100g
    }

    var nutrientesTotales: ValoresNutricionales {
        por100g.escalado(gramos: gramos)
    }
}

extension IngredienteComida {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        claveCatalogo = try c.decodeIfPresent(String.self, forKey: .claveCatalogo)
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        estadoCoccion = try c.decodeIfPresent(String.self, forKey: .estadoCoccion) ?? "Estándar"
        gramos = try c.decodeIfPresent(Double.self, forKey: .gramos) ?? 100
        gramosMin = try c.decodeIfPresent(Double.self, forKey: .gramosMin) ?? max(0, gramos * 0.85)
        gramosMax = try c.decodeIfPresent(Double.self, forKey: .gramosMax) ?? (gramos * 1.15)
        confianza = try c.decodeIfPresent(Double.self, forKey: .confianza) ?? 0.85
        dimensionesCm = try c.decodeIfPresent(String.self, forKey: .dimensionesCm) ?? ""
        densidadGPorCm3 = try c.decodeIfPresent(Double.self, forKey: .densidadGPorCm3) ?? 0.9
        metodoCalculo = try c.decodeIfPresent(String.self, forKey: .metodoCalculo) ?? ""
        por100g = try c.decodeIfPresent(ValoresNutricionales.self, forKey: .por100g) ?? ValoresNutricionales()
    }
}

struct ComidaRegistrada: Identifiable, Codable, Hashable {
    var id = UUID()
    var fecha = Date()
    var tipo: TipoComida = .comida
    var nombre = ""
    var fotoNombre: String? = nil
    var referenciaPlato: ReferenciaFotoPlato = .auto
    var notaUsuario = ""
    var origen: OrigenAnalisisComida = .manual
    var ingredientes: [IngredienteComida] = []

    enum CodingKeys: String, CodingKey {
        case id, fecha, tipo, nombre, fotoNombre, referenciaPlato, notaUsuario, origen, ingredientes
    }

    var gramosTotales: Double {
        ingredientes.reduce(0) { $0 + $1.gramos }
    }

    var nutrientes: ValoresNutricionales {
        ingredientes.reduce(.cero) { $0 + $1.nutrientesTotales }
    }

    var confianzaMedia: Double {
        guard !ingredientes.isEmpty else { return 0 }
        let pesoTotal = max(1, gramosTotales)
        return ingredientes.reduce(0.0) { $0 + $1.confianza * $1.gramos } / pesoTotal
    }
}

extension ComidaRegistrada {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        fecha = try c.decodeIfPresent(Date.self, forKey: .fecha) ?? Date()
        tipo = try c.decodeIfPresent(TipoComida.self, forKey: .tipo) ?? .comida
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        fotoNombre = try c.decodeIfPresent(String.self, forKey: .fotoNombre)
        referenciaPlato = try c.decodeIfPresent(ReferenciaFotoPlato.self, forKey: .referenciaPlato) ?? .auto
        notaUsuario = try c.decodeIfPresent(String.self, forKey: .notaUsuario) ?? ""
        origen = try c.decodeIfPresent(OrigenAnalisisComida.self, forKey: .origen) ?? .manual
        ingredientes = try c.decodeIfPresent([IngredienteComida].self, forKey: .ingredientes) ?? []
    }
}

// MARK: - Perfil corporal y objetivos diarios (Mifflin-St Jeor + ISSN + EFSA)

enum SexoNutricion: String, Codable, CaseIterable, Identifiable {
    case hombre, mujer
    var id: String { rawValue }
    var nombre: String { self == .hombre ? "Hombre" : "Mujer" }
}

enum NivelActividadNutricion: String, Codable, CaseIterable, Identifiable {
    case sedentario, ligero, moderado, activo, muyActivo

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .sedentario: return "Sedentario (oficina)"
        case .ligero: return "Ligero (1–2 días/sem)"
        case .moderado: return "Moderado (3–4 días/sem)"
        case .activo: return "Activo (5–6 días/sem)"
        case .muyActivo: return "Muy activo (doble sesión / físico)"
        }
    }

    var factor: Double {
        switch self {
        case .sedentario: return 1.2
        case .ligero: return 1.375
        case .moderado: return 1.55
        case .activo: return 1.725
        case .muyActivo: return 1.9
        }
    }
}

enum ObjetivoNutricion: String, Codable, CaseIterable, Identifiable {
    case definir, mantener, volumen

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .definir: return "Perder grasa (−400 kcal)"
        case .mantener: return "Mantener peso"
        case .volumen: return "Ganar músculo (+300 kcal)"
        }
    }

    var ajusteKcal: Double {
        switch self {
        case .definir: return -400
        case .mantener: return 0
        case .volumen: return 300
        }
    }

    /// Proteína basada en guías ISSN para población activa/fitness (g por kg).
    var proteinaPorKg: Double {
        switch self {
        case .definir: return 2.1
        case .mantener: return 1.7
        case .volumen: return 2.0
        }
    }
}

struct AjustesNutricion: Codable, Hashable {
    var sexo: SexoNutricion = .hombre
    var edad = 28
    var pesoKg: Double = 72
    var alturaCm: Double = 175
    var actividad: NivelActividadNutricion = .moderado
    var objetivo: ObjetivoNutricion = .mantener
    var usarMetasPersonalizadas = false
    var caloriasMetaPersonalizada: Double = 2300
    var proteinasMetaPersonalizada: Double = 140
    var carbosMetaPersonalizada: Double = 250
    var grasasMetaPersonalizada: Double = 75
    var claveGemini = ""
    var modeloGemini = ModeloGemini.automatico

    enum CodingKeys: String, CodingKey {
        case sexo, edad, pesoKg, alturaCm, actividad, objetivo
        case usarMetasPersonalizadas, caloriasMetaPersonalizada
        case proteinasMetaPersonalizada, carbosMetaPersonalizada, grasasMetaPersonalizada
        case claveGemini, modeloGemini
    }

    var tmbMifflin: Double {
        let base = 10.0 * pesoKg + 6.25 * alturaCm - 5.0 * Double(edad)
        return sexo == .hombre ? (base + 5.0) : (base - 161.0)
    }

    var caloriasObjetivo: Double {
        if usarMetasPersonalizadas { return max(800, caloriasMetaPersonalizada) }
        return max(1200, (tmbMifflin * actividad.factor + objetivo.ajusteKcal).rounded())
    }

    var proteinasObjetivoG: Double {
        if usarMetasPersonalizadas { return max(20, proteinasMetaPersonalizada) }
        return (pesoKg * objetivo.proteinaPorKg).rounded()
    }

    var grasasObjetivoG: Double {
        if usarMetasPersonalizadas { return max(20, grasasMetaPersonalizada) }
        // ~28% de calorías provenientes de grasas saludables
        return ((caloriasObjetivo * 0.28) / 9.0).rounded()
    }

    var carbohidratosObjetivoG: Double {
        if usarMetasPersonalizadas { return max(20, carbosMetaPersonalizada) }
        let restantes = caloriasObjetivo - (proteinasObjetivoG * 4.0) - (grasasObjetivoG * 9.0)
        return max(50, (restantes / 4.0).rounded())
    }

    var fibraObjetivoG: Double {
        // Recomendación EFSA/OMS: ~14 g por cada 1000 kcal
        max(25, ((caloriasObjetivo / 1000.0) * 14.0).rounded())
    }
}

extension AjustesNutricion {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sexo = try c.decodeIfPresent(SexoNutricion.self, forKey: .sexo) ?? .hombre
        edad = try c.decodeIfPresent(Int.self, forKey: .edad) ?? 28
        pesoKg = try c.decodeIfPresent(Double.self, forKey: .pesoKg) ?? 72
        alturaCm = try c.decodeIfPresent(Double.self, forKey: .alturaCm) ?? 175
        actividad = try c.decodeIfPresent(NivelActividadNutricion.self, forKey: .actividad) ?? .moderado
        objetivo = try c.decodeIfPresent(ObjetivoNutricion.self, forKey: .objetivo) ?? .mantener
        usarMetasPersonalizadas = try c.decodeIfPresent(Bool.self, forKey: .usarMetasPersonalizadas) ?? false
        caloriasMetaPersonalizada = try c.decodeIfPresent(Double.self, forKey: .caloriasMetaPersonalizada) ?? 2300
        proteinasMetaPersonalizada = try c.decodeIfPresent(Double.self, forKey: .proteinasMetaPersonalizada) ?? 140
        carbosMetaPersonalizada = try c.decodeIfPresent(Double.self, forKey: .carbosMetaPersonalizada) ?? 250
        grasasMetaPersonalizada = try c.decodeIfPresent(Double.self, forKey: .grasasMetaPersonalizada) ?? 75
        claveGemini = try c.decodeIfPresent(String.self, forKey: .claveGemini) ?? ""
        modeloGemini = ModeloGemini.normalizar(try c.decodeIfPresent(String.self, forKey: .modeloGemini))
    }
}
