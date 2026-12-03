import Foundation

// MARK: - Catálogo nutricional real (USDA FoodData Central SR Legacy / Foundation & BEDCA)

enum CategoriaAlimento: String, CaseIterable, Identifiable {
    case carnes = "Carnes y aves"
    case pescados = "Pescados y mariscos"
    case huevosLacteos = "Huevos y lácteos"
    case cereales = "Cereales, pan y tubérculos"
    case legumbresFrutos = "Legumbres y frutos secos"
    case verduras = "Verduras y hortalizas"
    case frutas = "Frutas"
    case grasasSalsas = "Aceites, extras y platos"

    var id: String { rawValue }
}

struct AlimentoCatalogo: Identifiable, Hashable {
    let clave: String
    let nombre: String
    let estadoCoccion: String
    let categoria: CategoriaAlimento
    let densidadGPorCm3: Double
    let porcionEstandarG: Double
    let descripcionPorcion: String
    let sinonimos: [String]
    let etiquetasVision: [String]
    let por100g: ValoresNutricionales

    var id: String { clave }
}

enum NutricionDB {
    /// Helper compacto para definir alimentos con todas las magnitudes reales por 100 g.
    private static func item(
        _ clave: String,
        _ nombre: String,
        _ estado: String,
        _ cat: CategoriaAlimento,
        densidad: Double,
        porcion: Double,
        descPorcion: String,
        sinonimos: [String] = [],
        vision: [String] = [],
        kcal: Double, prot: Double, carb: Double, azucar: Double, fibra: Double, grasa: Double, sat: Double,
        vitA: Double = 0, vitC: Double = 0, vitD: Double = 0, vitE: Double = 0, vitK: Double = 0,
        b1: Double = 0, b2: Double = 0, b3: Double = 0, b6: Double = 0, b9: Double = 0, b12: Double = 0,
        ca: Double = 0, fe: Double = 0, mg: Double = 0, k: Double = 0, zn: Double = 0, na: Double = 0
    ) -> AlimentoCatalogo {
        AlimentoCatalogo(
            clave: clave,
            nombre: nombre,
            estadoCoccion: estado,
            categoria: cat,
            densidadGPorCm3: densidad,
            porcionEstandarG: porcion,
            descripcionPorcion: descPorcion,
            sinonimos: sinonimos,
            etiquetasVision: vision,
            por100g: ValoresNutricionales(
                calorias: kcal, proteinas: prot, carbohidratos: carb, azucares: azucar, fibra: fibra,
                grasas: grasa, grasasSaturadas: sat,
                vitaminaA: vitA, vitaminaC: vitC, vitaminaD: vitD, vitaminaE: vitE, vitaminaK: vitK,
                vitaminaB1: b1, vitaminaB2: b2, vitaminaB3: b3, vitaminaB6: b6, vitaminaB9: b9, vitaminaB12: b12,
                calcio: ca, hierro: fe, magnesio: mg, potasio: k, zinc: zn, sodio: na
            )
        )
    }

    static let alimentos: [AlimentoCatalogo] = [
        // MARK: Carnes y aves (USDA FoodData Central por 100 g)
        item("pollo_pechuga_plancha", "Pechuga de pollo a la plancha", "A la plancha", .carnes,
             densidad: 1.05, porcion: 160, descPorcion: "1 filete mediano (~160 g)",
             sinonimos: ["pollo", "pechuga de pollo", "chicken breast", "pollo asado"],
             vision: ["chicken", "poultry", "meat", "grilled"],
             kcal: 151, prot: 31.0, carb: 0, azucar: 0, fibra: 0, grasa: 3.2, sat: 0.9,
             vitA: 9, vitC: 0, vitD: 0.1, vitE: 0.3, vitK: 0.2,
             b1: 0.09, b2: 0.19, b3: 13.7, b6: 0.60, b9: 4, b12: 0.34,
             ca: 15, fe: 1.0, mg: 29, k: 256, zn: 1.0, na: 74),

        item("pollo_pechuga_cruda", "Pechuga de pollo cruda", "Crudo", .carnes,
             densidad: 1.04, porcion: 180, descPorcion: "1 pechuga cruda (~180 g)",
             sinonimos: ["pechuga cruda"],
             kcal: 114, prot: 22.5, carb: 0, azucar: 0, fibra: 0, grasa: 2.6, sat: 0.6,
             vitA: 9, vitC: 1.2, vitD: 0.1, vitE: 0.2, vitK: 0.2,
             b1: 0.08, b2: 0.14, b3: 9.6, b6: 0.55, b9: 4, b12: 0.2,
             ca: 5, fe: 0.4, mg: 26, k: 370, zn: 0.7, na: 45),

        item("pollo_muslo_asado", "Muslo de pollo asado (sin piel)", "Horneado", .carnes,
             densidad: 1.04, porcion: 120, descPorcion: "1 muslo sin hueso (~120 g)",
             sinonimos: ["muslo de pollo", "contramuslo"],
             kcal: 179, prot: 24.8, carb: 0, azucar: 0, fibra: 0, grasa: 8.2, sat: 2.2,
             vitA: 15, vitC: 0, vitD: 0.2, vitE: 0.25, vitK: 1.8,
             b1: 0.08, b2: 0.23, b3: 6.2, b6: 0.35, b9: 8, b12: 0.4,
             ca: 12, fe: 1.3, mg: 24, k: 248, zn: 2.3, na: 88),

        item("pavo_pechuga", "Pechuga de pavo a la plancha", "A la plancha", .carnes,
             densidad: 1.05, porcion: 150, descPorcion: "1 filete (~150 g)",
             sinonimos: ["pavo", "pechuga de pavo", "turkey"],
             vision: ["turkey"],
             kcal: 135, prot: 29.9, carb: 0, azucar: 0, fibra: 0, grasa: 1.5, sat: 0.4,
             vitA: 4, vitC: 0, vitD: 0.2, vitE: 0.1, vitK: 0,
             b1: 0.05, b2: 0.14, b3: 11.8, b6: 0.81, b9: 8, b12: 0.5,
             ca: 14, fe: 0.9, mg: 32, k: 302, zn: 1.7, na: 65),

        item("ternera_filete", "Filete de ternera (solomillo/lomo)", "A la plancha", .carnes,
             densidad: 1.06, porcion: 180, descPorcion: "1 filete (~180 g)",
             sinonimos: ["ternera", "bistec", "solomillo", "entrecot", "carne roja", "steak", "beef"],
             vision: ["steak", "beef", "meat", "roast"],
             kcal: 201, prot: 27.5, carb: 0, azucar: 0, fibra: 0, grasa: 9.4, sat: 3.7,
             vitA: 2, vitC: 0, vitD: 0.1, vitE: 0.4, vitK: 1.5,
             b1: 0.08, b2: 0.16, b3: 6.5, b6: 0.55, b9: 8, b12: 1.4,
             ca: 24, fe: 1.9, mg: 24, k: 340, zn: 4.3, na: 56),

        item("ternera_picada_magra", "Carne picada de ternera magra (90/10)", "Cocida", .carnes,
             densidad: 0.95, porcion: 150, descPorcion: "1 ración (~150 g)",
             sinonimos: ["carne picada", "hamburguesa", "ground beef"],
             vision: ["hamburger", "burger"],
             kcal: 217, prot: 26.1, carb: 0, azucar: 0, fibra: 0, grasa: 11.7, sat: 4.5,
             vitA: 0, vitC: 0, vitD: 0.1, vitE: 0.2, vitK: 1.2,
             b1: 0.05, b2: 0.21, b3: 5.9, b6: 0.40, b9: 9, b12: 2.5,
             ca: 14, fe: 2.7, mg: 23, k: 348, zn: 6.2, na: 76),

        item("cerdo_lomo", "Lomo de cerdo a la plancha", "A la plancha", .carnes,
             densidad: 1.05, porcion: 150, descPorcion: "2 filetes pequeños (~150 g)",
             sinonimos: ["cerdo", "cinta de lomo", "pork"],
             vision: ["pork"],
             kcal: 195, prot: 27.3, carb: 0, azucar: 0, fibra: 0, grasa: 8.6, sat: 3.0,
             vitA: 2, vitC: 0.4, vitD: 0.6, vitE: 0.3, vitK: 0,
             b1: 0.72, b2: 0.32, b3: 6.8, b6: 0.62, b9: 3, b12: 0.7,
             ca: 18, fe: 1.0, mg: 26, k: 390, zn: 2.4, na: 60),

        item("jamon_serrano", "Jamón serrano / curado", "Curado", .carnes,
             densidad: 1.08, porcion: 40, descPorcion: "3–4 lonchas (~40 g)",
             sinonimos: ["jamon", "jamón ibérico", "prosciutto"],
             kcal: 241, prot: 31.0, carb: 0.5, azucar: 0, fibra: 0, grasa: 12.8, sat: 4.6,
             vitA: 0, vitC: 0, vitD: 0.2, vitE: 0.3, vitK: 0,
             b1: 0.65, b2: 0.25, b3: 6.7, b6: 0.45, b9: 4, b12: 0.9,
             ca: 18, fe: 1.8, mg: 21, k: 310, zn: 2.5, na: 1850),

        item("jamon_cocido", "Jamón cocido / pechuga pavo fiambre", "Cocido", .carnes,
             densidad: 1.06, porcion: 50, descPorcion: "2 lonchas (~50 g)",
             sinonimos: ["jamon york", "fiambre de pavo"],
             kcal: 112, prot: 19.2, carb: 1.5, azucar: 1.0, fibra: 0, grasa: 3.2, sat: 1.1,
             b1: 0.45, b2: 0.18, b3: 4.2, b6: 0.31, b9: 3, b12: 0.6,
             ca: 12, fe: 0.9, mg: 19, k: 270, zn: 1.6, na: 890),

        // MARK: Pescados y mariscos
        item("salmon_plancha", "Salmón a la plancha", "A la plancha", .pescados,
             densidad: 1.02, porcion: 160, descPorcion: "1 lomo mediano (~160 g)",
             sinonimos: ["salmon", "salmón atlántico"],
             vision: ["salmon", "fish", "seafood"],
             kcal: 206, prot: 22.1, carb: 0, azucar: 0, fibra: 0, grasa: 12.4, sat: 2.5,
             vitA: 15, vitC: 0, vitD: 13.1, vitE: 3.55, vitK: 0.5,
             b1: 0.28, b2: 0.16, b3: 8.0, b6: 0.65, b9: 26, b12: 3.23,
             ca: 15, fe: 0.4, mg: 30, k: 384, zn: 0.4, na: 61),

        item("atun_lata_natural", "Atún al natural (escurrido)", "En conserva", .pescados,
             densidad: 1.02, porcion: 80, descPorcion: "1 lata escurrida (~56–80 g)",
             sinonimos: ["atun en lata", "atun", "tuna"],
             vision: ["tuna"],
             kcal: 116, prot: 25.5, carb: 0, azucar: 0, fibra: 0, grasa: 0.8, sat: 0.2,
             vitA: 17, vitC: 0, vitD: 2.0, vitE: 0.9, vitK: 0.1,
             b1: 0.03, b2: 0.12, b3: 13.3, b6: 0.35, b9: 4, b12: 2.99,
             ca: 11, fe: 1.5, mg: 27, k: 237, zn: 0.8, na: 338),

        item("merluza_plancha", "Merluza / bacalao a la plancha", "A la plancha", .pescados,
             densidad: 1.01, porcion: 170, descPorcion: "1 lomo (~170 g)",
             sinonimos: ["merluza", "bacalao", "pescado blanco", "cod", "hake"],
             kcal: 98, prot: 21.5, carb: 0, azucar: 0, fibra: 0, grasa: 1.1, sat: 0.2,
             vitA: 14, vitC: 1.0, vitD: 1.2, vitE: 0.8, vitK: 0.1,
             b1: 0.09, b2: 0.08, b3: 2.5, b6: 0.28, b9: 8, b12: 1.1,
             ca: 20, fe: 0.5, mg: 38, k: 360, zn: 0.6, na: 85),

        item("gambas_cocidas", "Gambas / langostinos cocidos", "Cocido", .pescados,
             densidad: 0.95, porcion: 120, descPorcion: "1 ración pelada (~120 g)",
             sinonimos: ["gambas", "langostinos", "shrimp", "camarones"],
             vision: ["shrimp", "shellfish"],
             kcal: 99, prot: 24.0, carb: 0.2, azucar: 0, fibra: 0, grasa: 0.3, sat: 0.1,
             vitA: 89, vitC: 0, vitD: 0.2, vitE: 2.2, vitK: 0.4,
             b1: 0.03, b2: 0.02, b3: 2.6, b6: 0.24, b9: 24, b12: 1.66,
             ca: 70, fe: 0.5, mg: 39, k: 259, zn: 1.6, na: 111),

        item("sardinas_aceite", "Sardinas en aceite de oliva (escurridas)", "En conserva", .pescados,
             densidad: 1.02, porcion: 90, descPorcion: "1 lata escurrida (~90 g)",
             sinonimos: ["sardinas"],
             kcal: 208, prot: 24.6, carb: 0, azucar: 0, fibra: 0, grasa: 11.5, sat: 1.5,
             vitA: 32, vitC: 0, vitD: 4.8, vitE: 2.0, vitK: 2.6,
             b1: 0.08, b2: 0.23, b3: 5.2, b6: 0.17, b9: 10, b12: 8.94,
             ca: 382, fe: 2.9, mg: 39, k: 397, zn: 1.3, na: 307),

        // MARK: Huevos y lácteos
        item("huevo_entero", "Huevo entero cocido / a la plancha", "Cocido", .huevosLacteos,
             densidad: 1.03, porcion: 106, descPorcion: "2 huevos M (~106 g sin cáscara)",
             sinonimos: ["huevo", "huevos", "huevo frito", "tortilla francesa", "egg"],
             vision: ["egg", "omelet", "fried egg"],
             kcal: 155, prot: 12.6, carb: 1.1, azucar: 1.1, fibra: 0, grasa: 10.6, sat: 3.3,
             vitA: 149, vitC: 0, vitD: 2.2, vitE: 1.03, vitK: 0.3,
             b1: 0.07, b2: 0.51, b3: 0.06, b6: 0.12, b9: 44, b12: 1.11,
             ca: 50, fe: 1.2, mg: 10, k: 126, zn: 1.05, na: 124),

        item("clara_huevo", "Clara de huevo cocida", "Cocido", .huevosLacteos,
             densidad: 1.03, porcion: 130, descPorcion: "4 claras (~130 g)",
             sinonimos: ["claras", "clara de huevo", "egg white"],
             kcal: 52, prot: 10.9, carb: 0.7, azucar: 0.7, fibra: 0, grasa: 0.2, sat: 0,
             b1: 0.01, b2: 0.44, b3: 0.11, b6: 0.01, b9: 4, b12: 0.09,
             ca: 7, fe: 0.1, mg: 11, k: 163, zn: 0.03, na: 166),

        item("yogur_griego", "Yogur griego natural", "Fresco", .huevosLacteos,
             densidad: 1.04, porcion: 150, descPorcion: "1 tarrina / bol (~150 g)",
             sinonimos: ["yogur griego", "yogurt", "yogur"],
             vision: ["yogurt"],
             kcal: 97, prot: 9.0, carb: 4.0, azucar: 4.0, fibra: 0, grasa: 5.0, sat: 3.2,
             vitA: 55, vitC: 0, vitD: 0.1, vitE: 0.1, vitK: 0.4,
             b1: 0.02, b2: 0.28, b3: 0.21, b6: 0.06, b9: 7, b12: 0.75,
             ca: 100, fe: 0.1, mg: 11, k: 141, zn: 0.5, na: 35),

        item("yogur_desnatado_prot", "Yogur natural desnatado / Skyr", "Fresco", .huevosLacteos,
             densidad: 1.04, porcion: 150, descPorcion: "1 envase (~150 g)",
             sinonimos: ["skyr", "yogur proteico", "queso batido"],
             kcal: 61, prot: 10.2, carb: 3.8, azucar: 3.6, fibra: 0, grasa: 0.2, sat: 0.1,
             vitA: 2, vitC: 0.5, b1: 0.04, b2: 0.23, b3: 0.12, b6: 0.05, b9: 12, b12: 0.61,
             ca: 115, fe: 0.1, mg: 11, k: 155, zn: 0.5, na: 42),

        item("leche_entera", "Leche entera de vaca", "Fresco", .huevosLacteos,
             densidad: 1.03, porcion: 250, descPorcion: "1 vaso (~250 ml)",
             sinonimos: ["leche", "leche entera", "milk"],
             vision: ["milk"],
             kcal: 61, prot: 3.3, carb: 4.8, azucar: 4.8, fibra: 0, grasa: 3.3, sat: 1.9,
             vitA: 46, vitC: 0, vitD: 0.1, vitE: 0.07, vitK: 0.3,
             b1: 0.05, b2: 0.17, b3: 0.09, b6: 0.04, b9: 5, b12: 0.45,
             ca: 120, fe: 0.03, mg: 11, k: 143, zn: 0.4, na: 43),

        item("leche_semi", "Leche semidesnatada", "Fresco", .huevosLacteos,
             densidad: 1.03, porcion: 250, descPorcion: "1 vaso (~250 ml)",
             sinonimos: ["leche semi", "leche desnatada"],
             kcal: 47, prot: 3.4, carb: 4.9, azucar: 4.9, fibra: 0, grasa: 1.6, sat: 1.0,
             vitA: 22, vitC: 0, vitD: 0.05, vitE: 0.03, vitK: 0.1,
             b1: 0.04, b2: 0.18, b3: 0.09, b6: 0.04, b9: 5, b12: 0.47,
             ca: 122, fe: 0.03, mg: 11, k: 150, zn: 0.4, na: 44),

        item("queso_fresco", "Queso fresco / Burgos", "Fresco", .huevosLacteos,
             densidad: 1.03, porcion: 80, descPorcion: "1 tarrina (~75–80 g)",
             sinonimos: ["queso fresco", "queso burgos", "requeson", "cottage"],
             vision: ["cheese"],
             kcal: 174, prot: 12.5, carb: 2.5, azucar: 2.5, fibra: 0, grasa: 12.5, sat: 8.1,
             vitA: 120, vitC: 0, vitD: 0.2, vitE: 0.3, vitK: 1.0,
             b1: 0.03, b2: 0.22, b3: 0.15, b6: 0.06, b9: 14, b12: 0.65,
             ca: 185, fe: 0.2, mg: 15, k: 110, zn: 1.1, na: 290),

        item("queso_mozzarella", "Queso mozzarella", "Fresco", .huevosLacteos,
             densidad: 1.05, porcion: 60, descPorcion: "½ bola / 2 lonchas (~60 g)",
             sinonimos: ["mozzarella"],
             kcal: 280, prot: 22.2, carb: 2.2, azucar: 1.0, fibra: 0, grasa: 20.0, sat: 13.1,
             vitA: 179, vitC: 0, vitD: 0.4, vitE: 0.2, vitK: 2.3,
             b1: 0.03, b2: 0.28, b3: 0.10, b6: 0.04, b9: 7, b12: 2.28,
             ca: 505, fe: 0.4, mg: 20, k: 76, zn: 2.9, na: 627),

        item("queso_curado", "Queso curado / Manchego / Cheddar", "Curado", .huevosLacteos,
             densidad: 1.08, porcion: 35, descPorcion: "2 cuñas finas (~35 g)",
             sinonimos: ["queso curado", "manchego", "cheddar", "parmesano"],
             kcal: 403, prot: 24.9, carb: 1.3, azucar: 0.5, fibra: 0, grasa: 33.1, sat: 19.4,
             vitA: 263, vitC: 0, vitD: 0.6, vitE: 0.7, vitK: 2.8,
             b1: 0.03, b2: 0.43, b3: 0.08, b6: 0.07, b9: 18, b12: 0.83,
             ca: 721, fe: 0.7, mg: 28, k: 98, zn: 3.1, na: 621),

        // MARK: Cereales, pan y tubérculos
        item("arroz_blanco_cocido", "Arroz blanco cocido", "Cocido", .cereales,
             densidad: 0.78, porcion: 160, descPorcion: "1 taza / guarnición (~160 g)",
             sinonimos: ["arroz", "arroz blanco", "arroz basmati", "rice"],
             vision: ["rice"],
             kcal: 130, prot: 2.7, carb: 28.2, azucar: 0.1, fibra: 0.4, grasa: 0.3, sat: 0.1,
             b1: 0.02, b2: 0.01, b3: 0.40, b6: 0.09, b9: 3, b12: 0,
             ca: 10, fe: 0.2, mg: 12, k: 35, zn: 0.5, na: 1),

        item("arroz_integral_cocido", "Arroz integral cocido", "Cocido", .cereales,
             densidad: 0.78, porcion: 160, descPorcion: "1 taza cocida (~160 g)",
             sinonimos: ["arroz integral", "brown rice"],
             kcal: 123, prot: 2.7, carb: 25.6, azucar: 0.2, fibra: 1.6, grasa: 1.0, sat: 0.2,
             vitE: 0.2, b1: 0.18, b2: 0.07, b3: 2.56, b6: 0.12, b9: 9,
             ca: 3, fe: 0.6, mg: 39, k: 86, zn: 0.7, na: 4),

        item("pasta_cocida", "Pasta blanca cocida (espaguetis/macarrones)", "Cocido", .cereales,
             densidad: 0.65, porcion: 200, descPorcion: "1 plato normal (~200 g cocida)",
             sinonimos: ["pasta", "espaguetis", "macarrones", "spaghetti", "penne"],
             vision: ["pasta", "spaghetti", "noodle"],
             kcal: 131, prot: 5.0, carb: 25.0, azucar: 0.6, fibra: 1.8, grasa: 0.9, sat: 0.2,
             b1: 0.03, b2: 0.02, b3: 0.40, b6: 0.05, b9: 7,
             ca: 7, fe: 0.5, mg: 18, k: 44, zn: 0.5, na: 1),

        item("pasta_integral_cocida", "Pasta integral cocida", "Cocido", .cereales,
             densidad: 0.65, porcion: 200, descPorcion: "1 plato normal (~200 g cocida)",
             sinonimos: ["pasta integral"],
             kcal: 124, prot: 5.3, carb: 26.5, azucar: 0.8, fibra: 3.9, grasa: 0.9, sat: 0.2,
             vitE: 0.3, b1: 0.11, b2: 0.05, b3: 0.71, b6: 0.08, b9: 5,
             ca: 15, fe: 1.1, mg: 30, k: 44, zn: 0.8, na: 3),

        item("avena_copos", "Avena en copos (seca)", "Seco", .cereales,
             densidad: 0.43, porcion: 50, descPorcion: "½ taza / ración desayuno (~50 g)",
             sinonimos: ["avena", "copos de avena", "oats"],
             vision: ["oatmeal", "cereal"],
             kcal: 382, prot: 13.5, carb: 68.7, azucar: 1.0, fibra: 10.4, grasa: 5.9, sat: 1.1,
             vitE: 0.4, b1: 0.41, b2: 0.14, b3: 1.0, b6: 0.14, b9: 32,
             ca: 46, fe: 4.3, mg: 126, k: 350, zn: 2.7, na: 4),

        item("avena_cocida", "Porridge / gachas de avena cocidas con agua", "Cocido", .cereales,
             densidad: 0.95, porcion: 240, descPorcion: "1 bol (~240 g)",
             sinonimos: ["porridge", "gachas de avena"],
             kcal: 71, prot: 2.5, carb: 12.0, azucar: 0.3, fibra: 1.7, grasa: 1.5, sat: 0.3,
             b1: 0.08, b2: 0.02, b3: 0.23, b6: 0.03, b9: 6,
             ca: 9, fe: 0.9, mg: 27, k: 70, zn: 1.0, na: 2),

        item("pan_blanco", "Pan blanco / barra", "Horneado", .cereales,
             densidad: 0.28, porcion: 50, descPorcion: "2 rebanadas / ¼ barra (~50 g)",
             sinonimos: ["pan", "barra de pan", "tostada", "bread"],
             vision: ["bread", "toast", "baguette", "sandwich"],
             kcal: 265, prot: 9.0, carb: 49.0, azucar: 5.0, fibra: 2.7, grasa: 3.2, sat: 0.7,
             vitE: 0.2, b1: 0.18, b2: 0.10, b3: 1.9, b6: 0.08, b9: 26,
             ca: 110, fe: 1.6, mg: 25, k: 115, zn: 0.7, na: 491),

        item("pan_integral", "Pan 100% integral", "Horneado", .cereales,
             densidad: 0.32, porcion: 55, descPorcion: "2 rebanadas (~55 g)",
             sinonimos: ["pan integral", "tostada integral", "whole wheat bread"],
             kcal: 252, prot: 12.5, carb: 42.7, azucar: 4.3, fibra: 6.0, grasa: 3.5, sat: 0.7,
             vitE: 2.6, vitK: 7.8, b1: 0.40, b2: 0.20, b3: 4.7, b6: 0.21, b9: 50,
             ca: 107, fe: 2.4, mg: 82, k: 248, zn: 1.8, na: 455),

        item("patata_cocida", "Patata cocida o asada", "Cocido", .cereales,
             densidad: 0.95, porcion: 180, descPorcion: "1 patata mediana-grande (~180 g)",
             sinonimos: ["patata", "patatas", "papa", "potato"],
             vision: ["potato", "french fries"],
             kcal: 87, prot: 1.9, carb: 20.1, azucar: 0.9, fibra: 1.8, grasa: 0.1, sat: 0,
             vitC: 13.0, vitE: 0.01, vitK: 2.2, b1: 0.11, b2: 0.02, b3: 1.44, b6: 0.30, b9: 10,
             ca: 5, fe: 0.3, mg: 22, k: 379, zn: 0.3, na: 4),

        item("boniato_asado", "Boniato / batata asada", "Horneado", .cereales,
             densidad: 0.95, porcion: 170, descPorcion: "1 boniato mediano (~170 g)",
             sinonimos: ["boniato", "batata", "camote", "sweet potato"],
             kcal: 90, prot: 2.0, carb: 20.7, azucar: 6.5, fibra: 3.3, grasa: 0.2, sat: 0,
             vitA: 961, vitC: 19.6, vitE: 0.71, vitK: 2.3, b1: 0.11, b2: 0.11, b3: 1.49, b6: 0.29, b9: 6,
             ca: 38, fe: 0.7, mg: 27, k: 475, zn: 0.3, na: 36),

        item("quinoa_cocida", "Quinoa cocida", "Cocido", .cereales,
             densidad: 0.75, porcion: 160, descPorcion: "1 taza cocida (~160 g)",
             sinonimos: ["quinoa", "quinua"],
             kcal: 120, prot: 4.4, carb: 21.3, azucar: 0.9, fibra: 2.8, grasa: 1.9, sat: 0.2,
             vitE: 0.63, b1: 0.11, b2: 0.11, b3: 0.41, b6: 0.12, b9: 42,
             ca: 17, fe: 1.5, mg: 64, k: 172, zn: 1.1, na: 7),

        // MARK: Legumbres y frutos secos
        item("lentejas_cocidas", "Lentejas cocidas", "Cocido", .legumbresFrutos,
             densidad: 0.85, porcion: 200, descPorcion: "1 plato / 1 taza (~200 g)",
             sinonimos: ["lentejas", "lentils"],
             vision: ["lentils"],
             kcal: 116, prot: 9.0, carb: 20.1, azucar: 1.8, fibra: 7.9, grasa: 0.4, sat: 0.1,
             vitA: 1, vitC: 1.5, vitE: 0.11, vitK: 1.7,
             b1: 0.17, b2: 0.07, b3: 1.06, b6: 0.18, b9: 181,
             ca: 19, fe: 3.3, mg: 36, k: 369, zn: 1.3, na: 2),

        item("garbanzos_cocidos", "Garbanzos cocidos", "Cocido", .legumbresFrutos,
             densidad: 0.84, porcion: 180, descPorcion: "1 taza cocida (~180 g)",
             sinonimos: ["garbanzos", "chickpeas"],
             kcal: 164, prot: 8.9, carb: 27.4, azucar: 4.8, fibra: 7.6, grasa: 2.6, sat: 0.3,
             vitA: 1, vitC: 1.3, vitE: 0.35, vitK: 4.0,
             b1: 0.12, b2: 0.06, b3: 0.53, b6: 0.14, b9: 172,
             ca: 49, fe: 2.9, mg: 48, k: 291, zn: 1.5, na: 7),

        item("alubias_cocidas", "Alubias / judías blancas cocidas", "Cocido", .legumbresFrutos,
             densidad: 0.85, porcion: 180, descPorcion: "1 taza cocida (~180 g)",
             sinonimos: ["alubias", "judias", "frijoles", "beans"],
             kcal: 139, prot: 9.7, carb: 25.1, azucar: 0.3, fibra: 6.3, grasa: 0.35, sat: 0.1,
             b1: 0.12, b2: 0.05, b3: 0.14, b6: 0.09, b9: 81,
             ca: 90, fe: 3.7, mg: 63, k: 561, zn: 1.4, na: 6),

        item("almendras", "Almendras naturales", "Crudo", .legumbresFrutos,
             densidad: 0.58, porcion: 30, descPorcion: "1 puñado (~23 almendras = 30 g)",
             sinonimos: ["almendras", "almonds", "frutos secos"],
             vision: ["almond", "nut"],
             kcal: 579, prot: 21.2, carb: 21.6, azucar: 4.4, fibra: 12.5, grasa: 49.9, sat: 3.8,
             vitE: 25.6, b1: 0.21, b2: 1.14, b3: 3.62, b6: 0.14, b9: 44,
             ca: 269, fe: 3.7, mg: 270, k: 733, zn: 3.1, na: 1),

        item("nueces", "Nueces peladas", "Crudo", .legumbresFrutos,
             densidad: 0.52, porcion: 30, descPorcion: "1 puñado (~7 nueces = 30 g)",
             sinonimos: ["nueces", "walnuts"],
             kcal: 654, prot: 15.2, carb: 13.7, azucar: 2.6, fibra: 6.7, grasa: 65.2, sat: 6.1,
             vitA: 1, vitC: 1.3, vitE: 0.7, vitK: 2.7,
             b1: 0.34, b2: 0.15, b3: 1.13, b6: 0.54, b9: 98,
             ca: 98, fe: 2.9, mg: 158, k: 441, zn: 3.1, na: 2),

        item("crema_cacahuete", "Crema de cacahuete 100%", "Natural", .legumbresFrutos,
             densidad: 1.05, porcion: 20, descPorcion: "1 cucharada colmada (~20 g)",
             sinonimos: ["mantequilla de cacahuete", "crema de mani", "peanut butter"],
             kcal: 588, prot: 25.1, carb: 20.0, azucar: 9.2, fibra: 6.0, grasa: 50.4, sat: 10.3,
             vitE: 9.1, b1: 0.14, b2: 0.19, b3: 13.4, b6: 0.44, b9: 86,
             ca: 49, fe: 1.7, mg: 168, k: 558, zn: 2.5, na: 17),

        // MARK: Verduras y hortalizas
        item("espinacas_crudas", "Espinacas frescas", "Fresco", .verduras,
             densidad: 0.18, porcion: 60, descPorcion: "2 puñados para ensalada (~60 g)",
             sinonimos: ["espinacas", "spinach"],
             vision: ["spinach", "greens", "leafy"],
             kcal: 23, prot: 2.9, carb: 3.6, azucar: 0.4, fibra: 2.2, grasa: 0.4, sat: 0.1,
             vitA: 469, vitC: 28.1, vitE: 2.03, vitK: 483,
             b1: 0.08, b2: 0.19, b3: 0.72, b6: 0.20, b9: 194,
             ca: 99, fe: 2.7, mg: 79, k: 558, zn: 0.5, na: 79),

        item("brocoli_cocido", "Brócoli cocido / al vapor", "Al vapor", .verduras,
             densidad: 0.55, porcion: 150, descPorcion: "1 ración (~150 g)",
             sinonimos: ["brocoli", "brécol", "broccoli"],
             vision: ["broccoli"],
             kcal: 35, prot: 2.4, carb: 7.2, azucar: 1.4, fibra: 3.3, grasa: 0.4, sat: 0.1,
             vitA: 77, vitC: 64.9, vitE: 1.45, vitK: 141,
             b1: 0.06, b2: 0.12, b3: 0.55, b6: 0.20, b9: 108,
             ca: 40, fe: 0.7, mg: 21, k: 293, zn: 0.45, na: 41),

        item("aguacate", "Aguacate fresco (pulpa)", "Fresco", .verduras,
             densidad: 0.96, porcion: 75, descPorcion: "½ aguacate mediano (~75 g)",
             sinonimos: ["aguacate", "palta", "guacamole", "avocado"],
             vision: ["avocado"],
             kcal: 160, prot: 2.0, carb: 8.5, azucar: 0.7, fibra: 6.7, grasa: 14.7, sat: 2.1,
             vitA: 7, vitC: 10.0, vitE: 2.07, vitK: 21.0,
             b1: 0.07, b2: 0.13, b3: 1.74, b6: 0.26, b9: 81,
             ca: 12, fe: 0.55, mg: 29, k: 485, zn: 0.64, na: 7),

        item("tomate_fresco", "Tomate fresco", "Fresco", .verduras,
             densidad: 0.95, porcion: 130, descPorcion: "1 tomate mediano (~130 g)",
             sinonimos: ["tomate", "tomates cherry", "tomato"],
             vision: ["tomato"],
             kcal: 18, prot: 0.9, carb: 3.9, azucar: 2.6, fibra: 1.2, grasa: 0.2, sat: 0,
             vitA: 42, vitC: 13.7, vitE: 0.54, vitK: 7.9,
             b1: 0.04, b2: 0.02, b3: 0.59, b6: 0.08, b9: 15,
             ca: 10, fe: 0.27, mg: 11, k: 237, zn: 0.17, na: 5),

        item("pimiento_rojo", "Pimiento rojo fresco", "Fresco", .verduras,
             densidad: 0.62, porcion: 120, descPorcion: "1 pimiento mediano (~120 g)",
             sinonimos: ["pimiento", "pimiento rojo", "bell pepper"],
             vision: ["pepper", "bell pepper"],
             kcal: 31, prot: 1.0, carb: 6.0, azucar: 4.2, fibra: 2.1, grasa: 0.3, sat: 0.1,
             vitA: 157, vitC: 127.7, vitE: 1.58, vitK: 4.9,
             b1: 0.05, b2: 0.09, b3: 0.98, b6: 0.29, b9: 46,
             ca: 7, fe: 0.43, mg: 12, k: 211, zn: 0.25, na: 4),

        item("zanahoria", "Zanahoria cruda", "Fresco", .verduras,
             densidad: 0.85, porcion: 80, descPorcion: "1 zanahoria mediana (~80 g)",
             sinonimos: ["zanahoria", "carrot"],
             vision: ["carrot"],
             kcal: 41, prot: 0.9, carb: 9.6, azucar: 4.7, fibra: 2.8, grasa: 0.2, sat: 0,
             vitA: 835, vitC: 5.9, vitE: 0.66, vitK: 13.2,
             b1: 0.07, b2: 0.06, b3: 0.98, b6: 0.14, b9: 19,
             ca: 33, fe: 0.3, mg: 12, k: 320, zn: 0.24, na: 69),

        item("ensalada_lechuga", "Ensalada verde / lechuga / mezclum", "Fresco", .verduras,
             densidad: 0.20, porcion: 90, descPorcion: "1 bol grande (~90 g)",
             sinonimos: ["ensalada", "lechuga", "mezclum", "canónigos", "rúcula", "salad", "lettuce"],
             vision: ["salad", "lettuce", "vegetable"],
             kcal: 15, prot: 1.4, carb: 2.9, azucar: 0.8, fibra: 1.3, grasa: 0.2, sat: 0,
             vitA: 370, vitC: 9.2, vitE: 0.22, vitK: 126.3,
             b1: 0.07, b2: 0.08, b3: 0.38, b6: 0.09, b9: 38,
             ca: 36, fe: 0.86, mg: 13, k: 194, zn: 0.18, na: 28),

        item("calabacin_plancha", "Calabacín a la plancha / cocido", "A la plancha", .verduras,
             densidad: 0.85, porcion: 160, descPorcion: "1 calabacín mediano (~160 g)",
             sinonimos: ["calabacin", "zucchini"],
             kcal: 17, prot: 1.2, carb: 3.1, azucar: 2.5, fibra: 1.0, grasa: 0.3, sat: 0.1,
             vitA: 10, vitC: 17.9, vitE: 0.12, vitK: 4.3,
             b1: 0.05, b2: 0.09, b3: 0.45, b6: 0.16, b9: 24,
             ca: 16, fe: 0.37, mg: 18, k: 261, zn: 0.32, na: 8),

        item("champinones", "Champiñones salteados / frescos", "Salteado", .verduras,
             densidad: 0.52, porcion: 120, descPorcion: "1 taza (~120 g)",
             sinonimos: ["champinones", "setas", "mushroom"],
             vision: ["mushroom"],
             kcal: 22, prot: 3.1, carb: 3.3, azucar: 2.0, fibra: 1.0, grasa: 0.3, sat: 0.05,
             vitD: 0.2, b1: 0.08, b2: 0.40, b3: 3.61, b6: 0.10, b9: 17,
             ca: 3, fe: 0.5, mg: 9, k: 318, zn: 0.52, na: 5),

        item("pepino", "Pepino fresco", "Fresco", .verduras,
             densidad: 0.96, porcion: 100, descPorcion: "½ pepino mediano (~100 g)",
             sinonimos: ["pepino", "cucumber"],
             vision: ["cucumber"],
             kcal: 15, prot: 0.7, carb: 3.6, azucar: 1.7, fibra: 0.5, grasa: 0.1, sat: 0,
             vitA: 5, vitC: 2.8, vitK: 16.4, b1: 0.03, b2: 0.03, b3: 0.10, b6: 0.04, b9: 7,
             ca: 16, fe: 0.28, mg: 13, k: 147, zn: 0.20, na: 2),

        item("cebolla", "Cebolla fresca / pochada", "Fresco", .verduras,
             densidad: 0.88, porcion: 70, descPorcion: "½ cebolla mediana (~70 g)",
             sinonimos: ["cebolla", "onion"],
             vision: ["onion"],
             kcal: 40, prot: 1.1, carb: 9.3, azucar: 4.2, fibra: 1.7, grasa: 0.1, sat: 0,
             vitC: 7.4, b1: 0.05, b2: 0.03, b3: 0.12, b6: 0.12, b9: 19,
             ca: 23, fe: 0.21, mg: 10, k: 146, zn: 0.17, na: 4),

        // MARK: Frutas
        item("platano", "Plátano (sin piel)", "Fresco", .frutas,
             densidad: 0.94, porcion: 118, descPorcion: "1 plátano mediano pelado (~118 g)",
             sinonimos: ["platano", "banana"],
             vision: ["banana", "fruit"],
             kcal: 89, prot: 1.1, carb: 22.8, azucar: 12.2, fibra: 2.6, grasa: 0.3, sat: 0.1,
             vitA: 3, vitC: 8.7, vitE: 0.10, vitK: 0.5,
             b1: 0.03, b2: 0.07, b3: 0.67, b6: 0.37, b9: 20,
             ca: 5, fe: 0.26, mg: 27, k: 358, zn: 0.15, na: 1),

        item("manzana", "Manzana fresca", "Fresco", .frutas,
             densidad: 0.80, porcion: 180, descPorcion: "1 manzana mediana (~180 g)",
             sinonimos: ["manzana", "apple"],
             vision: ["apple"],
             kcal: 52, prot: 0.3, carb: 13.8, azucar: 10.4, fibra: 2.4, grasa: 0.2, sat: 0,
             vitA: 3, vitC: 4.6, vitE: 0.18, vitK: 2.2,
             b1: 0.02, b2: 0.03, b3: 0.09, b6: 0.04, b9: 3,
             ca: 6, fe: 0.12, mg: 5, k: 107, zn: 0.04, na: 1),

        item("naranja", "Naranja fresca (pulpa)", "Fresco", .frutas,
             densidad: 0.92, porcion: 160, descPorcion: "1 naranja mediana pelada (~160 g)",
             sinonimos: ["naranja", "orange", "mandarina"],
             vision: ["orange", "citrus"],
             kcal: 47, prot: 0.9, carb: 11.8, azucar: 9.4, fibra: 2.4, grasa: 0.1, sat: 0,
             vitA: 11, vitC: 53.2, vitE: 0.18,
             b1: 0.09, b2: 0.04, b3: 0.28, b6: 0.06, b9: 30,
             ca: 40, fe: 0.10, mg: 10, k: 181, zn: 0.07, na: 0),

        item("fresas", "Fresas frescas", "Fresco", .frutas,
             densidad: 0.65, porcion: 150, descPorcion: "1 taza / ~8 fresas (150 g)",
             sinonimos: ["fresas", "fresón", "strawberry"],
             vision: ["strawberry", "berry"],
             kcal: 32, prot: 0.7, carb: 7.7, azucar: 4.9, fibra: 2.0, grasa: 0.3, sat: 0,
             vitA: 1, vitC: 58.8, vitE: 0.29, vitK: 2.2,
             b1: 0.02, b2: 0.02, b3: 0.39, b6: 0.05, b9: 24,
             ca: 16, fe: 0.41, mg: 13, k: 153, zn: 0.14, na: 1),

        item("kiwi", "Kiwi (sin piel)", "Fresco", .frutas,
             densidad: 0.96, porcion: 75, descPorcion: "1 kiwi mediano (~75 g)",
             sinonimos: ["kiwi"],
             kcal: 61, prot: 1.1, carb: 14.7, azucar: 9.0, fibra: 3.0, grasa: 0.5, sat: 0,
             vitA: 4, vitC: 92.7, vitE: 1.46, vitK: 40.3,
             b1: 0.03, b2: 0.03, b3: 0.34, b6: 0.06, b9: 25,
             ca: 34, fe: 0.31, mg: 17, k: 312, zn: 0.14, na: 3),

        item("arandanos", "Arándanos frescos", "Fresco", .frutas,
             densidad: 0.65, porcion: 80, descPorcion: "½ taza (~80 g)",
             sinonimos: ["arandanos", "blueberries"],
             vision: ["blueberry"],
             kcal: 57, prot: 0.7, carb: 14.5, azucar: 10.0, fibra: 2.4, grasa: 0.3, sat: 0,
             vitA: 3, vitC: 9.7, vitE: 0.57, vitK: 19.3,
             b1: 0.04, b2: 0.04, b3: 0.42, b6: 0.05, b9: 6,
             ca: 6, fe: 0.28, mg: 6, k: 77, zn: 0.16, na: 1),

        // MARK: Aceites, extras y platos preparados
        item("aceite_oliva", "Aceite de oliva virgen extra", "Crudo / aliño", .grasasSalsas,
             densidad: 0.91, porcion: 13.5, descPorcion: "1 cucharada sopera (13,5 g / 15 ml)",
             sinonimos: ["aceite de oliva", "aove", "aceite", "olive oil"],
             kcal: 884, prot: 0, carb: 0, azucar: 0, fibra: 0, grasa: 100.0, sat: 13.8,
             vitE: 14.35, vitK: 60.2,
             fe: 0.56, k: 1, na: 2),

        item("mantequilla", "Mantequilla", "Natural", .grasasSalsas,
             densidad: 0.91, porcion: 10, descPorcion: "1 porción / cucharadita (~10 g)",
             sinonimos: ["mantequilla", "butter"],
             kcal: 717, prot: 0.9, carb: 0.1, azucar: 0.1, fibra: 0, grasa: 81.1, sat: 51.4,
             vitA: 684, vitD: 1.5, vitE: 2.32, vitK: 7.0,
             b12: 0.17, ca: 24, na: 11),

        item("chocolate_negro_85", "Chocolate negro 85%", "Sólido", .grasasSalsas,
             densidad: 1.25, porcion: 20, descPorcion: "2 onzas (~20 g)",
             sinonimos: ["chocolate", "chocolate negro", "dark chocolate"],
             vision: ["chocolate"],
             kcal: 598, prot: 7.8, carb: 45.9, azucar: 24.0, fibra: 10.9, grasa: 42.6, sat: 24.5,
             vitA: 2, vitE: 0.59, vitK: 7.3,
             b1: 0.03, b2: 0.08, b3: 1.05, b6: 0.04,
             ca: 73, fe: 11.9, mg: 228, k: 715, zn: 3.3, na: 20),

        item("proteina_whey", "Proteína Whey (suero) en polvo", "Polvo", .grasasSalsas,
             densidad: 0.50, porcion: 30, descPorcion: "1 cacito / scoop (~30 g)",
             sinonimos: ["whey", "batido proteina", "proteina en polvo"],
             kcal: 380, prot: 80.0, carb: 6.5, azucar: 4.5, fibra: 0, grasa: 3.8, sat: 2.0,
             b2: 0.80, b6: 0.30, b12: 1.5,
             ca: 420, fe: 0.8, mg: 55, k: 450, zn: 1.2, na: 220),

        item("hummus", "Hummus de garbanzos", "Fresco", .grasasSalsas,
             densidad: 1.02, porcion: 60, descPorcion: "2–3 cucharadas (~60 g)",
             sinonimos: ["hummus"],
             kcal: 166, prot: 7.9, carb: 14.3, azucar: 0.3, fibra: 6.0, grasa: 9.6, sat: 1.4,
             vitA: 2, vitE: 0.9, vitK: 13.0,
             b1: 0.18, b2: 0.06, b3: 0.58, b6: 0.20, b9: 83,
             ca: 38, fe: 2.4, mg: 71, k: 228, zn: 1.8, na: 379),

        item("tortilla_patatas", "Tortilla española de patatas", "Cocinado", .grasasSalsas,
             densidad: 0.95, porcion: 180, descPorcion: "1 pincho / ración (~180 g)",
             sinonimos: ["tortilla de patatas", "tortilla española"],
             kcal: 162, prot: 5.8, carb: 12.6, azucar: 0.8, fibra: 1.1, grasa: 9.8, sat: 2.0,
             vitA: 55, vitC: 6.5, vitD: 0.8, vitE: 1.4, vitK: 5.0,
             b1: 0.07, b2: 0.18, b3: 0.8, b6: 0.18, b9: 21, b12: 0.45,
             ca: 24, fe: 0.9, mg: 15, k: 245, zn: 0.6, na: 310),

        item("pizza_margarita", "Pizza margarita / queso", "Horneado", .grasasSalsas,
             densidad: 0.72, porcion: 250, descPorcion: "2–3 porciones (~250 g)",
             sinonimos: ["pizza"],
             vision: ["pizza"],
             kcal: 266, prot: 11.4, carb: 33.3, azucar: 3.6, fibra: 2.3, grasa: 9.7, sat: 4.5,
             vitA: 82, vitC: 1.4, vitD: 0.2, vitE: 1.0, vitK: 5.0,
             b1: 0.29, b2: 0.23, b3: 3.4, b6: 0.11, b9: 42, b12: 0.55,
             ca: 188, fe: 2.5, mg: 24, k: 172, zn: 1.3, na: 598)
    ]

    // MARK: - Búsqueda y normalización

    static func normalizar(_ texto: String) -> String {
        texto
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func buscar(_ consulta: String) -> [AlimentoCatalogo] {
        let q = normalizar(consulta)
        guard !q.isEmpty else { return alimentos }
        return alimentos.filter { a in
            normalizar(a.nombre).contains(q)
                || normalizar(a.clave).contains(q)
                || a.sinonimos.contains { normalizar($0).contains(q) }
        }
    }

    static func buscarPorClaveONombre(clave: String?, nombre: String) -> AlimentoCatalogo? {
        if let clave = clave, !clave.isEmpty,
           let exacto = alimentos.first(where: { $0.clave == clave }) {
            return exacto
        }
        let n = normalizar(nombre)
        guard !n.isEmpty else { return nil }
        if let directo = alimentos.first(where: {
            normalizar($0.nombre) == n || $0.sinonimos.contains { normalizar($0) == n }
        }) {
            return directo
        }
        return alimentos.first(where: {
            normalizar($0.nombre).contains(n)
                || n.contains(normalizar($0.nombre))
                || $0.sinonimos.contains { n.contains(normalizar($0)) }
        })
    }

    static func buscarPorEtiquetaVision(_ identificador: String) -> AlimentoCatalogo? {
        let lower = identificador.lowercased()
        for item in alimentos {
            if item.etiquetasVision.contains(where: { lower.contains($0) }) {
                return item
            }
        }
        return nil
    }
}
