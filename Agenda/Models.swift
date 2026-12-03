import SwiftUI

// MARK: - Enumeraciones

enum Categoria: String, Codable, CaseIterable, Identifiable {
    case personal, trabajo, estudios, salud, ocio, casa

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .personal: return "Personal"
        case .trabajo: return "Trabajo"
        case .estudios: return "Estudios"
        case .salud: return "Salud"
        case .ocio: return "Ocio"
        case .casa: return "Casa"
        }
    }

    var icono: String {
        switch self {
        case .personal: return "person.fill"
        case .trabajo: return "briefcase.fill"
        case .estudios: return "graduationcap.fill"
        case .salud: return "heart.fill"
        case .ocio: return "gamecontroller.fill"
        case .casa: return "house.fill"
        }
    }

    var color: Color {
        switch self {
        case .personal: return Color(hex: 0x7B6CF6)
        case .trabajo: return Color(hex: 0x3B82F6)
        case .estudios: return Color(hex: 0xF59E0B)
        case .salud: return Color(hex: 0x10B981)
        case .ocio: return Color(hex: 0xEC4899)
        case .casa: return Color(hex: 0x14B8A6)
        }
    }
}

enum Prioridad: String, Codable, CaseIterable, Identifiable {
    case baja, media, alta

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .baja: return "Baja"
        case .media: return "Media"
        case .alta: return "Alta"
        }
    }

    var color: Color {
        switch self {
        case .baja: return Color(hex: 0x10B981)
        case .media: return Color(hex: 0xF59E0B)
        case .alta: return Color(hex: 0xEF4444)
        }
    }

    var orden: Int {
        switch self {
        case .alta: return 0
        case .media: return 1
        case .baja: return 2
        }
    }
}

enum Aviso: String, Codable, CaseIterable, Identifiable {
    case ninguno, alHora, min10, min30, hora1, dia1

    var id: String { rawValue }

    var etiqueta: String {
        switch self {
        case .ninguno: return "Ninguno"
        case .alHora: return "A la hora"
        case .min10: return "10 minutos antes"
        case .min30: return "30 minutos antes"
        case .hora1: return "1 hora antes"
        case .dia1: return "1 día antes"
        }
    }

    var segundos: TimeInterval {
        switch self {
        case .ninguno, .alHora: return 0
        case .min10: return 600
        case .min30: return 1800
        case .hora1: return 3600
        case .dia1: return 86400
        }
    }
}

enum Repeticion: String, Codable, CaseIterable, Identifiable {
    case nunca, diaria, semanal, mensual

    var id: String { rawValue }

    var etiqueta: String {
        switch self {
        case .nunca: return "Nunca"
        case .diaria: return "Cada día"
        case .semanal: return "Cada semana"
        case .mensual: return "Cada mes"
        }
    }
}

// MARK: - Evento

struct Evento: Identifiable, Codable, Hashable {
    var id = UUID()
    var titulo = ""
    var notas = ""
    var inicio = Date()
    var fin = Date().addingTimeInterval(3600)
    var todoElDia = false
    var categoria: Categoria = .personal
    var aviso: Aviso = .ninguno
    var repeticion: Repeticion = .nunca

    enum CodingKeys: String, CodingKey {
        case id, titulo, notas, inicio, fin, todoElDia, categoria, aviso, repeticion
    }
}

extension Evento {
    /// Decodificación tolerante: si en el futuro se añaden campos, los datos antiguos siguen cargando.
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        titulo = try c.decodeIfPresent(String.self, forKey: .titulo) ?? ""
        notas = try c.decodeIfPresent(String.self, forKey: .notas) ?? ""
        inicio = try c.decodeIfPresent(Date.self, forKey: .inicio) ?? Date()
        fin = try c.decodeIfPresent(Date.self, forKey: .fin) ?? inicio.addingTimeInterval(3600)
        todoElDia = try c.decodeIfPresent(Bool.self, forKey: .todoElDia) ?? false
        categoria = try c.decodeIfPresent(Categoria.self, forKey: .categoria) ?? .personal
        aviso = try c.decodeIfPresent(Aviso.self, forKey: .aviso) ?? .ninguno
        repeticion = try c.decodeIfPresent(Repeticion.self, forKey: .repeticion) ?? .nunca
    }

    /// Evento nuevo en un día concreto (a las 9:00, o a la próxima hora si es hoy).
    static func nuevo(en dia: Date) -> Evento {
        let cal = Calendar.app
        var hora = 9
        if cal.isDateInToday(dia) {
            hora = min(22, cal.component(.hour, from: Date()) + 1)
        }
        let inicio = cal.date(bySettingHour: hora, minute: 0, second: 0, of: dia) ?? dia
        var e = Evento()
        e.inicio = inicio
        e.fin = inicio.addingTimeInterval(3600)
        return e
    }

    /// ¿Este evento ocurre en el día indicado? (tiene en cuenta las repeticiones)
    func ocurre(en dia: Date) -> Bool {
        let cal = Calendar.app
        let primerDia = cal.startOfDay(for: inicio)
        let objetivo = cal.startOfDay(for: dia)
        if objetivo < primerDia { return false }
        switch repeticion {
        case .nunca:
            return objetivo == primerDia
        case .diaria:
            return true
        case .semanal:
            let dias = cal.dateComponents([.day], from: primerDia, to: objetivo).day ?? 0
            return dias % 7 == 0
        case .mensual:
            return cal.component(.day, from: inicio) == cal.component(.day, from: objetivo)
        }
    }

    func horaInicio(en dia: Date) -> Date {
        if repeticion == .nunca { return inicio }
        let cal = Calendar.app
        let c = cal.dateComponents([.hour, .minute], from: inicio)
        return cal.date(bySettingHour: c.hour ?? 0, minute: c.minute ?? 0, second: 0, of: dia) ?? inicio
    }

    func horaFin(en dia: Date) -> Date {
        horaInicio(en: dia).addingTimeInterval(max(0, fin.timeIntervalSince(inicio)))
    }
}

// MARK: - Tarea

struct Subtarea: Identifiable, Codable, Hashable {
    var id = UUID()
    var titulo = ""
    var hecha = false
}

struct Tarea: Identifiable, Codable, Hashable {
    var id = UUID()
    var titulo = ""
    var notas = ""
    var fecha: Date? = nil
    var conHora = false
    var prioridad: Prioridad = .media
    var categoria: Categoria = .personal
    var hecha = false
    var completadaEl: Date? = nil
    var creadaEl = Date()
    var avisar = false
    var subtareas: [Subtarea] = []

    enum CodingKeys: String, CodingKey {
        case id, titulo, notas, fecha, conHora, prioridad, categoria
        case hecha, completadaEl, creadaEl, avisar, subtareas
    }
}

extension Tarea {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        titulo = try c.decodeIfPresent(String.self, forKey: .titulo) ?? ""
        notas = try c.decodeIfPresent(String.self, forKey: .notas) ?? ""
        fecha = try c.decodeIfPresent(Date.self, forKey: .fecha)
        conHora = try c.decodeIfPresent(Bool.self, forKey: .conHora) ?? false
        prioridad = try c.decodeIfPresent(Prioridad.self, forKey: .prioridad) ?? .media
        categoria = try c.decodeIfPresent(Categoria.self, forKey: .categoria) ?? .personal
        hecha = try c.decodeIfPresent(Bool.self, forKey: .hecha) ?? false
        completadaEl = try c.decodeIfPresent(Date.self, forKey: .completadaEl)
        creadaEl = try c.decodeIfPresent(Date.self, forKey: .creadaEl) ?? Date()
        avisar = try c.decodeIfPresent(Bool.self, forKey: .avisar) ?? false
        subtareas = try c.decodeIfPresent([Subtarea].self, forKey: .subtareas) ?? []
    }

    static func nueva(para dia: Date?) -> Tarea {
        var t = Tarea()
        if let dia = dia {
            t.fecha = Calendar.app.startOfDay(for: dia)
        }
        return t
    }

    static func siguienteHoraRedonda() -> Date {
        let cal = Calendar.app
        let base = cal.date(from: cal.dateComponents([.year, .month, .day, .hour], from: Date())) ?? Date()
        return base.addingTimeInterval(3600)
    }

    var venceHoy: Bool {
        guard let f = fecha else { return false }
        return Calendar.app.isDateInToday(f)
    }

    func estaVencida(ahora: Date = Date()) -> Bool {
        guard !hecha, let f = fecha else { return false }
        if conHora { return f < ahora }
        return Calendar.app.startOfDay(for: f) < Calendar.app.startOfDay(for: ahora)
    }

    var etiquetaFecha: String? {
        guard let f = fecha else { return nil }
        let cal = Calendar.app
        var texto: String
        if cal.isDateInToday(f) {
            texto = "Hoy"
        } else if cal.isDateInTomorrow(f) {
            texto = "Mañana"
        } else if cal.isDateInYesterday(f) {
            texto = "Ayer"
        } else {
            texto = Fmt.diaCorto.string(from: f)
        }
        if conHora {
            texto += " · " + Fmt.hora.string(from: f)
        }
        return texto
    }
}

/// Orden por fecha límite (las que no tienen fecha, al final) y luego por prioridad.
func ordenarPorFecha(_ a: Tarea, _ b: Tarea) -> Bool {
    let fa = a.fecha ?? Date.distantFuture
    let fb = b.fecha ?? Date.distantFuture
    if fa != fb { return fa < fb }
    return a.prioridad.orden < b.prioridad.orden
}

/// Un evento concreto en un día concreto (para listas de "próximos").
struct Ocurrencia: Identifiable {
    let dia: Date
    let evento: Evento

    var id: String {
        "\(evento.id.uuidString)-\(Int(dia.timeIntervalSince1970))"
    }
}
