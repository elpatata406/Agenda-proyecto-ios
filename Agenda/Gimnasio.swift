import SwiftUI

// MARK: - Días de la semana (1 = domingo ... 7 = sábado, como en Calendar)

enum DiasSemana {
    /// Orden de visualización: de lunes a domingo.
    static let orden = [2, 3, 4, 5, 6, 7, 1]

    private static let nombres = ["", "Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    private static let iniciales = ["", "D", "L", "M", "X", "J", "V", "S"]
    private static let abreviados = ["", "Dom", "Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"]

    static func nombre(_ dia: Int) -> String {
        (1...7).contains(dia) ? nombres[dia] : ""
    }

    static func inicial(_ dia: Int) -> String {
        (1...7).contains(dia) ? iniciales[dia] : ""
    }

    static func abreviado(_ dia: Int) -> String {
        (1...7).contains(dia) ? abreviados[dia] : ""
    }
}

func formatoPeso(_ kg: Double) -> String {
    if kg == kg.rounded() {
        return String(Int(kg))
    }
    return String(format: "%.1f", kg).replacingOccurrences(of: ".", with: ",")
}

func formatoDuracion(_ segundos: TimeInterval) -> String {
    let total = max(0, Int(segundos))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 {
        return String(format: "%d:%02d:%02d", h, m, s)
    }
    return String(format: "%02d:%02d", m, s)
}

// MARK: - Modelos

struct Ejercicio: Identifiable, Codable, Hashable {
    var id = UUID()
    var nombre = ""
    var series = 3
    var repeticiones = 10
    var pesoKg: Double = 0
    var descansoSeg = 60
    var notas = ""

    enum CodingKeys: String, CodingKey {
        case id, nombre, series, repeticiones, pesoKg, descansoSeg, notas
    }
}

extension Ejercicio {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        series = try c.decodeIfPresent(Int.self, forKey: .series) ?? 3
        repeticiones = try c.decodeIfPresent(Int.self, forKey: .repeticiones) ?? 10
        pesoKg = try c.decodeIfPresent(Double.self, forKey: .pesoKg) ?? 0
        descansoSeg = try c.decodeIfPresent(Int.self, forKey: .descansoSeg) ?? 60
        notas = try c.decodeIfPresent(String.self, forKey: .notas) ?? ""
    }

    /// Ejemplo: "4 × 12 · 20 kg"
    var resumen: String {
        var texto = "\(series) × \(repeticiones)"
        if pesoKg > 0 {
            texto += " · \(formatoPeso(pesoKg)) kg"
        }
        return texto
    }
}

struct RutinaDia: Identifiable, Codable, Hashable {
    var id = UUID()
    var diaSemana = 2
    var nombre = ""
    var descanso = false
    var ejercicios: [Ejercicio] = []

    enum CodingKeys: String, CodingKey {
        case id, diaSemana, nombre, descanso, ejercicios
    }
}

extension RutinaDia {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        diaSemana = try c.decodeIfPresent(Int.self, forKey: .diaSemana) ?? 2
        nombre = try c.decodeIfPresent(String.self, forKey: .nombre) ?? ""
        descanso = try c.decodeIfPresent(Bool.self, forKey: .descanso) ?? false
        ejercicios = try c.decodeIfPresent([Ejercicio].self, forKey: .ejercicios) ?? []
    }

    var totalSeries: Int {
        ejercicios.reduce(0) { $0 + $1.series }
    }

    /// Estimación: 40 s por serie más el descanso.
    var minutosEstimados: Int {
        let segundos = ejercicios.reduce(0) { $0 + $1.series * (40 + $1.descansoSeg) }
        return max(1, Int((Double(segundos) / 60).rounded()))
    }
}

struct RegistroEntreno: Identifiable, Codable, Hashable {
    var id = UUID()
    var fecha = Date()
    var nombreRutina = ""
    var duracionSeg = 0
    var seriesHechas = 0
    var seriesTotales = 0
    var volumenKg: Double = 0

    enum CodingKeys: String, CodingKey {
        case id, fecha, nombreRutina, duracionSeg, seriesHechas, seriesTotales, volumenKg
    }
}

extension RegistroEntreno {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        fecha = try c.decodeIfPresent(Date.self, forKey: .fecha) ?? Date()
        nombreRutina = try c.decodeIfPresent(String.self, forKey: .nombreRutina) ?? ""
        duracionSeg = try c.decodeIfPresent(Int.self, forKey: .duracionSeg) ?? 0
        seriesHechas = try c.decodeIfPresent(Int.self, forKey: .seriesHechas) ?? 0
        seriesTotales = try c.decodeIfPresent(Int.self, forKey: .seriesTotales) ?? 0
        volumenKg = try c.decodeIfPresent(Double.self, forKey: .volumenKg) ?? 0
    }
}

// MARK: - Catálogo de ejercicios

struct GrupoEjercicios: Identifiable {
    let nombre: String
    let ejercicios: [String]
    var id: String { nombre }
}

enum CatalogoEjercicios {
    static let grupos: [GrupoEjercicios] = [
        GrupoEjercicios(nombre: "Pecho", ejercicios: ["Press banca", "Press inclinado con mancuernas", "Aperturas", "Fondos", "Flexiones"]),
        GrupoEjercicios(nombre: "Espalda", ejercicios: ["Dominadas", "Remo con barra", "Jalón al pecho", "Remo con mancuerna", "Peso muerto"]),
        GrupoEjercicios(nombre: "Piernas", ejercicios: ["Sentadilla", "Prensa", "Zancadas", "Peso muerto rumano", "Hip thrust", "Curl femoral", "Extensión de cuádriceps", "Elevación de gemelos"]),
        GrupoEjercicios(nombre: "Hombros", ejercicios: ["Press militar", "Elevaciones laterales", "Pájaros", "Face pull"]),
        GrupoEjercicios(nombre: "Brazos", ejercicios: ["Curl de bíceps", "Curl martillo", "Press francés", "Extensión de tríceps en polea"]),
        GrupoEjercicios(nombre: "Core", ejercicios: ["Plancha", "Crunch abdominal", "Elevación de piernas", "Rueda abdominal"]),
        GrupoEjercicios(nombre: "Cardio", ejercicios: ["Cinta de correr", "Bicicleta", "Elíptica", "Comba"])
    ]
}

// MARK: - Plantillas de semana

enum Plantilla: String, CaseIterable, Identifiable {
    case fullBody, torsoPierna, empujeTironPierna

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .fullBody: return "Cuerpo completo · 3 días"
        case .torsoPierna: return "Torso / Pierna · 4 días"
        case .empujeTironPierna: return "Empuje / Tirón / Pierna · 3 días"
        }
    }

    private func ej(_ nombre: String, _ series: Int, _ reps: Int, _ descanso: Int = 60) -> Ejercicio {
        var e = Ejercicio()
        e.nombre = nombre
        e.series = series
        e.repeticiones = reps
        e.descansoSeg = descanso
        return e
    }

    private func dia(_ diaSemana: Int, _ nombre: String, _ ejercicios: [Ejercicio]) -> RutinaDia {
        var r = RutinaDia()
        r.diaSemana = diaSemana
        r.nombre = nombre
        r.ejercicios = ejercicios
        return r
    }

    private func descanso(_ diaSemana: Int) -> RutinaDia {
        var r = RutinaDia()
        r.diaSemana = diaSemana
        r.nombre = "Descanso"
        r.descanso = true
        return r
    }

    /// Devuelve los siete días de la semana (los que no tienen entreno quedan como descanso).
    func rutinas() -> [RutinaDia] {
        var porDia: [Int: RutinaDia] = [:]

        switch self {
        case .fullBody:
            let a = [ej("Sentadilla", 4, 8, 90), ej("Press banca", 4, 8, 90), ej("Remo con barra", 4, 10, 90), ej("Press militar", 3, 10, 75), ej("Plancha", 3, 30, 45)]
            let b = [ej("Peso muerto rumano", 4, 8, 90), ej("Press inclinado con mancuernas", 4, 10, 75), ej("Jalón al pecho", 4, 10, 75), ej("Zancadas", 3, 12, 60), ej("Crunch abdominal", 3, 15, 45)]
            porDia[2] = dia(2, "Cuerpo completo A", a)
            porDia[4] = dia(4, "Cuerpo completo B", b)
            porDia[6] = dia(6, "Cuerpo completo A", a.map { copiaConNuevoId($0) })

        case .torsoPierna:
            let torso = [ej("Press banca", 4, 8, 90), ej("Remo con barra", 4, 8, 90), ej("Press militar", 3, 10, 75), ej("Jalón al pecho", 3, 12, 60), ej("Curl de bíceps", 3, 12, 45), ej("Extensión de tríceps en polea", 3, 12, 45)]
            let pierna = [ej("Sentadilla", 4, 8, 120), ej("Peso muerto rumano", 4, 10, 90), ej("Prensa", 3, 12, 90), ej("Curl femoral", 3, 12, 60), ej("Elevación de gemelos", 4, 15, 45)]
            porDia[2] = dia(2, "Torso", torso)
            porDia[3] = dia(3, "Pierna", pierna)
            porDia[5] = dia(5, "Torso", torso.map { copiaConNuevoId($0) })
            porDia[6] = dia(6, "Pierna", pierna.map { copiaConNuevoId($0) })

        case .empujeTironPierna:
            let empuje = [ej("Press banca", 4, 8, 90), ej("Press militar", 3, 10, 75), ej("Press inclinado con mancuernas", 3, 10, 75), ej("Elevaciones laterales", 3, 15, 45), ej("Extensión de tríceps en polea", 3, 12, 45)]
            let tiron = [ej("Dominadas", 4, 8, 90), ej("Remo con barra", 4, 10, 90), ej("Jalón al pecho", 3, 12, 60), ej("Face pull", 3, 15, 45), ej("Curl de bíceps", 3, 12, 45)]
            let pierna = [ej("Sentadilla", 4, 8, 120), ej("Peso muerto rumano", 3, 10, 90), ej("Prensa", 3, 12, 90), ej("Hip thrust", 3, 12, 75), ej("Elevación de gemelos", 4, 15, 45)]
            porDia[2] = dia(2, "Empuje", empuje)
            porDia[4] = dia(4, "Tirón", tiron)
            porDia[6] = dia(6, "Pierna", pierna)
        }

        return DiasSemana.orden.map { d in
            porDia[d] ?? descanso(d)
        }
    }

    private func copiaConNuevoId(_ e: Ejercicio) -> Ejercicio {
        var copia = e
        copia.id = UUID()
        return copia
    }
}
