import SwiftUI

// MARK: - Enumeraciones de registro diario

enum Flujo: String, Codable, CaseIterable, Identifiable {
    case manchado, ligero, medio, abundante

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .manchado: return "Manchado"
        case .ligero: return "Ligero"
        case .medio: return "Medio"
        case .abundante: return "Abundante"
        }
    }

    var gotas: Int {
        switch self {
        case .manchado: return 1
        case .ligero: return 1
        case .medio: return 2
        case .abundante: return 3
        }
    }
}

enum Sintoma: String, Codable, CaseIterable, Identifiable {
    case calambres, dolorCabeza, hinchazon, pechos, acne, fatiga, nauseas, dolorEspalda, antojos, insomnio

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .calambres: return "Calambres"
        case .dolorCabeza: return "Dolor de cabeza"
        case .hinchazon: return "Hinchazón"
        case .pechos: return "Pechos sensibles"
        case .acne: return "Acné"
        case .fatiga: return "Cansancio"
        case .nauseas: return "Náuseas"
        case .dolorEspalda: return "Dolor de espalda"
        case .antojos: return "Antojos"
        case .insomnio: return "Mal sueño"
        }
    }

    var emoji: String {
        switch self {
        case .calambres: return "⚡️"
        case .dolorCabeza: return "🤕"
        case .hinchazon: return "🎈"
        case .pechos: return "💗"
        case .acne: return "🔴"
        case .fatiga: return "😴"
        case .nauseas: return "🤢"
        case .dolorEspalda: return "🧍"
        case .antojos: return "🍫"
        case .insomnio: return "🌙"
        }
    }
}

enum Animo: String, Codable, CaseIterable, Identifiable {
    case feliz, tranquila, energica, sensible, irritable, ansiosa, triste

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .feliz: return "Feliz"
        case .tranquila: return "Tranquila"
        case .energica: return "Con energía"
        case .sensible: return "Sensible"
        case .irritable: return "Irritable"
        case .ansiosa: return "Ansiosa"
        case .triste: return "Triste"
        }
    }

    var emoji: String {
        switch self {
        case .feliz: return "😊"
        case .tranquila: return "😌"
        case .energica: return "⚡️"
        case .sensible: return "🥺"
        case .irritable: return "😤"
        case .ansiosa: return "😟"
        case .triste: return "😢"
        }
    }
}

// MARK: - Datos guardados

struct Periodo: Identifiable, Codable, Hashable {
    var id = UUID()
    var inicio = Date()
    var fin: Date? = nil

    enum CodingKeys: String, CodingKey {
        case id, inicio, fin
    }
}

extension Periodo {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        inicio = try c.decodeIfPresent(Date.self, forKey: .inicio) ?? Date()
        fin = try c.decodeIfPresent(Date.self, forKey: .fin)
    }
}

struct RegistroDia: Identifiable, Codable, Hashable {
    var id = UUID()
    var dia = Date()
    var flujo: Flujo? = nil
    var sintomas: [Sintoma] = []
    var animo: Animo? = nil
    var sexoProtegido = false
    var sexoSinProteccion = false
    var notas = ""

    enum CodingKeys: String, CodingKey {
        case id, dia, flujo, sintomas, animo, sexoProtegido, sexoSinProteccion, notas
    }
}

extension RegistroDia {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        dia = try c.decodeIfPresent(Date.self, forKey: .dia) ?? Date()
        flujo = try c.decodeIfPresent(Flujo.self, forKey: .flujo)
        sintomas = try c.decodeIfPresent([Sintoma].self, forKey: .sintomas) ?? []
        animo = try c.decodeIfPresent(Animo.self, forKey: .animo)
        sexoProtegido = try c.decodeIfPresent(Bool.self, forKey: .sexoProtegido) ?? false
        sexoSinProteccion = try c.decodeIfPresent(Bool.self, forKey: .sexoSinProteccion) ?? false
        notas = try c.decodeIfPresent(String.self, forKey: .notas) ?? ""
    }

    var estaVacio: Bool {
        flujo == nil && sintomas.isEmpty && animo == nil && !sexoProtegido && !sexoSinProteccion
            && notas.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct AjustesCiclo: Codable, Hashable {
    var duracionCiclo = 28
    var duracionPeriodo = 5
    var faseLutea = 14
    var usarPromedios = true
    var bloquear = false
    var avisarRegla = false
    var avisarFertil = false
    var avisosDiscretos = true

    enum CodingKeys: String, CodingKey {
        case duracionCiclo, duracionPeriodo, faseLutea, usarPromedios
        case bloquear, avisarRegla, avisarFertil, avisosDiscretos
    }
}

extension AjustesCiclo {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        duracionCiclo = try c.decodeIfPresent(Int.self, forKey: .duracionCiclo) ?? 28
        duracionPeriodo = try c.decodeIfPresent(Int.self, forKey: .duracionPeriodo) ?? 5
        faseLutea = try c.decodeIfPresent(Int.self, forKey: .faseLutea) ?? 14
        usarPromedios = try c.decodeIfPresent(Bool.self, forKey: .usarPromedios) ?? true
        bloquear = try c.decodeIfPresent(Bool.self, forKey: .bloquear) ?? false
        avisarRegla = try c.decodeIfPresent(Bool.self, forKey: .avisarRegla) ?? false
        avisarFertil = try c.decodeIfPresent(Bool.self, forKey: .avisarFertil) ?? false
        avisosDiscretos = try c.decodeIfPresent(Bool.self, forKey: .avisosDiscretos) ?? true
    }
}

// MARK: - Resultados del cálculo

/// Probabilidad estimada de embarazo si hubiera relaciones sin protección ese día.
enum NivelProbabilidad: Int, Comparable {
    case muyBaja = 0, baja, media, alta, muyAlta

    static func < (a: NivelProbabilidad, b: NivelProbabilidad) -> Bool {
        a.rawValue < b.rawValue
    }

    var nombre: String {
        switch self {
        case .muyBaja: return "Muy baja"
        case .baja: return "Baja"
        case .media: return "Media"
        case .alta: return "Alta"
        case .muyAlta: return "Muy alta"
        }
    }

    var color: Color {
        switch self {
        case .muyBaja: return Color(hex: 0x10B981)
        case .baja: return Color(hex: 0x84CC16)
        case .media: return Color(hex: 0xF59E0B)
        case .alta: return Color(hex: 0xF97316)
        case .muyAlta: return Color(hex: 0xEF4444)
        }
    }

    /// Texto que acompaña siempre al porcentaje del día.
    var detalle: String {
        switch self {
        case .muyBaja: return "Probabilidad muy baja: estás lejos de la ovulación prevista."
        case .baja: return "Probabilidad baja: la ovulación queda algo lejos, aunque puede adelantarse o retrasarse unos días."
        case .media: return "Probabilidad media: estás cerca de la ventana fértil."
        case .alta: return "Probabilidad alta: estás dentro de la ventana fértil."
        case .muyAlta: return "Probabilidad muy alta: son tus días de máxima fertilidad."
        }
    }

    /// Nivel según el porcentaje estimado (fracción entre 0 y 1).
    static func desde(fraccion: Double) -> NivelProbabilidad {
        switch fraccion {
        case 0.12...: return .muyAlta
        case 0.08..<0.12: return .alta
        case 0.04..<0.08: return .media
        case 0.015..<0.04: return .baja
        default: return .muyBaja
        }
    }
}

/// Porcentaje estimado de embarazo por una relación sin protección en un día concreto.
struct ProbabilidadDia {
    let fraccion: Double

    var porcentaje: Double { fraccion * 100 }
    var nivel: NivelProbabilidad { NivelProbabilidad.desde(fraccion: fraccion) }

    /// "15 %" (o "< 1 %" cuando es inferior al uno por ciento).
    var etiqueta: String {
        porcentaje < 1 ? "< 1 %" : "\(Int(porcentaje.rounded())) %"
    }
}

enum TipoDia {
    case periodo, periodoPrevisto, ventanaFertil, ovulacion, folicular, lutea, retraso, sinDatos

    var nombre: String {
        switch self {
        case .periodo: return "Regla"
        case .periodoPrevisto: return "Regla prevista"
        case .ventanaFertil: return "Ventana fértil"
        case .ovulacion: return "Ovulación prevista"
        case .folicular: return "Fase folicular"
        case .lutea: return "Fase lútea"
        case .retraso: return "Retraso"
        case .sinDatos: return "Sin datos"
        }
    }
}

struct CicloPasado: Identifiable {
    let inicio: Date
    let longitud: Int
    var id: Date { inicio }
}

struct CicloPrevisto {
    let inicio: Date
    let ovulacion: Date
    let ventanaInicio: Date
}

// MARK: - Motor de predicción (método del calendario)

/// Calcula fases y probabilidades a partir de las reglas registradas.
/// Es una estimación estadística: la ovulación real puede variar de un ciclo a otro.
struct MotorCiclo {
    let periodos: [Periodo]
    let ajustes: AjustesCiclo
    let hoy: Date
    let inicios: [Date]

    struct Contexto {
        let inicio: Date
        let longitud: Int
        let proyectado: Bool
        let diaDelCiclo: Int
        let ovulacion: Date
        let proximoInicio: Date
        let ventanaInicio: Date
    }

    enum Ubicacion {
        case sinDatos
        case retraso(Int)
        case ciclo(Contexto)
    }

    init(periodos: [Periodo], ajustes: AjustesCiclo, hoy: Date = Date()) {
        let cal = Calendar.app
        let ordenados = periodos.sorted { $0.inicio < $1.inicio }
        self.periodos = ordenados
        self.ajustes = ajustes
        self.hoy = cal.startOfDay(for: hoy)
        self.inicios = ordenados.map { cal.startOfDay(for: $0.inicio) }
    }

    // MARK: Utilidades de fechas

    func dias(_ a: Date, _ b: Date) -> Int {
        let cal = Calendar.app
        return cal.dateComponents([.day], from: cal.startOfDay(for: a), to: cal.startOfDay(for: b)).day ?? 0
    }

    func sumar(_ fecha: Date, _ n: Int) -> Date {
        Calendar.app.date(byAdding: .day, value: n, to: fecha) ?? fecha
    }

    // MARK: Estadísticas

    var hayDatos: Bool { !inicios.isEmpty }
    var ultimoInicio: Date? { inicios.last }
    var lutea: Int { ajustes.faseLutea }

    var longitudesCiclos: [Int] {
        guard inicios.count >= 2 else { return [] }
        var resultado: [Int] = []
        for i in 1..<inicios.count {
            resultado.append(dias(inicios[i - 1], inicios[i]))
        }
        return resultado
    }

    var longitudesValidas: [Int] {
        Array(longitudesCiclos.filter { $0 >= 15 && $0 <= 60 }.suffix(6))
    }

    var cicloMedio: Int {
        let l = longitudesValidas
        if ajustes.usarPromedios && !l.isEmpty {
            return Int((Double(l.reduce(0, +)) / Double(l.count)).rounded())
        }
        return ajustes.duracionCiclo
    }

    var duracionPeriodo: Int {
        var valores: [Int] = []
        for p in periodos {
            if let f = p.fin {
                let n = dias(p.inicio, f) + 1
                if n >= 1 && n <= 12 { valores.append(n) }
            }
        }
        let ultimos = Array(valores.suffix(6))
        if ajustes.usarPromedios && !ultimos.isEmpty {
            return Int((Double(ultimos.reduce(0, +)) / Double(ultimos.count)).rounded())
        }
        return ajustes.duracionPeriodo
    }

    var irregular: Bool {
        let l = longitudesValidas
        guard l.count >= 3, let maximo = l.max(), let minimo = l.min() else { return false }
        return maximo - minimo > 7
    }

    var historial: [CicloPasado] {
        guard inicios.count >= 2 else { return [] }
        var resultado: [CicloPasado] = []
        for i in 1..<inicios.count {
            resultado.append(CicloPasado(inicio: inicios[i - 1], longitud: dias(inicios[i - 1], inicios[i])))
        }
        return Array(resultado.suffix(6).reversed())
    }

    // MARK: Predicción

    /// Fecha en la que se esperaba la regla según el último inicio registrado.
    var esperado: Date? {
        guard let u = ultimoInicio else { return nil }
        return sumar(u, cicloMedio)
    }

    /// Próxima regla prevista (si se retrasa, se mueve a hoy).
    var proximaRegla: Date? {
        guard let e = esperado else { return nil }
        return e < hoy ? hoy : e
    }

    var diasDeRetraso: Int {
        guard let e = esperado, hoy > e else { return 0 }
        return dias(e, hoy)
    }

    var diasHastaRegla: Int? {
        guard let p = proximaRegla else { return nil }
        return dias(hoy, p)
    }

    func proximosCiclos(_ cantidad: Int) -> [CicloPrevisto] {
        guard let ancla = proximaRegla else { return [] }
        var resultado: [CicloPrevisto] = []
        for k in 0..<max(1, cantidad) {
            let inicio = sumar(ancla, k * cicloMedio)
            let ov = sumar(inicio, -lutea)
            resultado.append(CicloPrevisto(inicio: inicio, ovulacion: ov, ventanaInicio: sumar(ov, -5)))
        }
        return resultado
    }

    var proximaOvulacion: Date? {
        proximosCiclos(3).first(where: { $0.ovulacion >= hoy })?.ovulacion
    }

    private func crear(inicio: Date, longitud: Int, proyectado: Bool, dia: Date) -> Contexto {
        let proximo = sumar(inicio, longitud)
        var ov = sumar(proximo, -lutea)
        let minimo = sumar(inicio, 5)
        if ov < minimo { ov = minimo }
        return Contexto(
            inicio: inicio,
            longitud: longitud,
            proyectado: proyectado,
            diaDelCiclo: dias(inicio, dia) + 1,
            ovulacion: ov,
            proximoInicio: proximo,
            ventanaInicio: sumar(ov, -5)
        )
    }

    /// Dónde cae un día dentro del ciclo (real o proyectado).
    func ubicar(_ dia: Date) -> Ubicacion {
        let d = Calendar.app.startOfDay(for: dia)
        guard let primero = inicios.first, d >= primero else { return .sinDatos }
        guard let idx = inicios.lastIndex(where: { $0 <= d }) else { return .sinDatos }
        let inicio = inicios[idx]

        if idx + 1 < inicios.count {
            let longitud = max(15, dias(inicio, inicios[idx + 1]))
            return .ciclo(crear(inicio: inicio, longitud: longitud, proyectado: false, dia: d))
        }

        let medio = max(15, cicloMedio)
        let esp = sumar(inicio, medio)
        if d < esp {
            return .ciclo(crear(inicio: inicio, longitud: medio, proyectado: false, dia: d))
        }

        let ancla = esp < hoy ? hoy : esp
        if d < ancla {
            return .retraso(dias(esp, d) + 1)
        }
        let n = dias(ancla, d) / medio
        let inicioProyectado = sumar(ancla, n * medio)
        return .ciclo(crear(inicio: inicioProyectado, longitud: medio, proyectado: true, dia: d))
    }

    func esPeriodoRegistrado(_ dia: Date) -> Bool {
        let cal = Calendar.app
        let d = cal.startOfDay(for: dia)
        for p in periodos {
            let ini = cal.startOfDay(for: p.inicio)
            if d < ini { continue }
            if let f = p.fin {
                if d <= cal.startOfDay(for: f) { return true }
            } else {
                let tope = min(hoy, sumar(ini, duracionPeriodo + 2))
                if d <= tope { return true }
            }
        }
        return false
    }

    func tipoDia(_ dia: Date) -> TipoDia {
        if esPeriodoRegistrado(dia) { return .periodo }
        let d = Calendar.app.startOfDay(for: dia)

        switch ubicar(d) {
        case .sinDatos:
            return .sinDatos
        case .retraso:
            return .retraso
        case .ciclo(let c):
            if c.diaDelCiclo <= duracionPeriodo && (c.proyectado || d > hoy) {
                return .periodoPrevisto
            }
            let desfase = dias(c.ovulacion, d)
            if desfase == 0 { return .ovulacion }
            if desfase >= -5 && desfase < 0 { return .ventanaFertil }
            if desfase < -5 { return .folicular }
            return .lutea
        }
    }

    // MARK: Probabilidad de embarazo por día

    /// Probabilidad de concepción según el día de la relación respecto a la ovulación real
    /// (Wilcox, Weinberg y Baird, NEJM 1995, tabla 1). Solo hay riesgo en los 6 días que terminan en la ovulación.
    private static let probabilidadSegunOvulacion: [Int: Double] = [
        -5: 0.10, -4: 0.16, -3: 0.14, -2: 0.27, -1: 0.31, 0: 0.33
    ]

    /// Incertidumbre (desviación típica, en días) de la ovulación prevista por calendario.
    /// Cuantos más ciclos regulares registres, menor es.
    var incertidumbreOvulacion: Double {
        let l = longitudesValidas
        guard l.count >= 3 else { return l.isEmpty ? 3.5 : 3.0 }
        let media = Double(l.reduce(0, +)) / Double(l.count)
        var suma = 0.0
        for v in l {
            suma += (Double(v) - media) * (Double(v) - media)
        }
        let varianzaCiclos = suma / Double(l.count - 1)
        // 2,25 = variabilidad típica de la fase lútea (±1,5 días)
        let total = (varianzaCiclos + 2.25).squareRoot()
        return min(6.0, max(2.5, total))
    }

    /// Combina la tabla del estudio con la incertidumbre de la ovulación prevista.
    private func probabilidadCombinada(desfase: Int) -> Double {
        let sigma = incertidumbreOvulacion
        let radio = 14
        var pesos: [Double] = []
        var suma = 0.0
        for j in -radio...radio {
            let w = exp(-Double(j * j) / (2.0 * sigma * sigma))
            pesos.append(w)
            suma += w
        }
        var total = 0.0
        for (indice, w) in pesos.enumerated() {
            let j = indice - radio
            let p = MotorCiclo.probabilidadSegunOvulacion[desfase - j] ?? 0
            total += (w / suma) * p
        }
        return total
    }

    /// Porcentaje estimado de embarazo por una relación sin protección ese día.
    func probabilidad(_ dia: Date) -> ProbabilidadDia? {
        switch ubicar(dia) {
        case .sinDatos:
            return nil
        case .retraso:
            return ProbabilidadDia(fraccion: 0.01)
        case .ciclo(let c):
            let desfase = dias(c.ovulacion, Calendar.app.startOfDay(for: dia))
            return ProbabilidadDia(fraccion: probabilidadCombinada(desfase: desfase))
        }
    }

    func nivel(_ dia: Date) -> NivelProbabilidad? {
        probabilidad(dia)?.nivel
    }
}
