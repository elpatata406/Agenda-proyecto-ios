import SwiftUI

// MARK: - Colores

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum Theme {
    static let accent = Color(hex: 0x6C5CE7)
    /// Relleno translúcido para piezas dentro de una tarjeta de vidrio (campos, fichas...).
    static let fondoInterior = Color.primary.opacity(0.07)
    static let cielo = Color(hex: 0x4DA3FF)

    static let gradiente = LinearGradient(
        colors: [Color(hex: 0x7B6CF6), Color(hex: 0x4DA3FF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Gimnasio
    static let naranja = Color(hex: 0xFF7A45)
    static let gradienteGym = LinearGradient(
        colors: [Color(hex: 0xFF8A4C), Color(hex: 0xF5576C)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Ciclo
    static let rosa = Color(hex: 0xF0527A)
    static let turquesa = Color(hex: 0x14B8A6)
    static let lila = Color(hex: 0xA78BFA)
    static let azulSuave = Color(hex: 0x93B4F5)
    static let gradienteCiclo = LinearGradient(
        colors: [Color(hex: 0xFF6B8B), Color(hex: 0xB06CF6)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Dinero (estilo Soldi + arqueo)
    static let dinero = Color(hex: 0x2563EB)
    static let dineroCian = Color(hex: 0x06B6D4)
    static let gradienteDinero = LinearGradient(
        colors: [Color(hex: 0x2563EB), Color(hex: 0x06B6D4)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Nutrición (foto, gramos, proteínas y vitaminas)
    static let nutricion = Color(hex: 0x16A34A)
    static let nutricionMenta = Color(hex: 0x10B981)
    static let gradienteNutricion = LinearGradient(
        colors: [Color(hex: 0x22C55E), Color(hex: 0x0D9488)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Asistente IA
    static let ia = Color(hex: 0x0EA5E9)
    static let gradienteIA = LinearGradient(
        colors: [Color(hex: 0x7B6CF6), Color(hex: 0x06B6D4)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Calendario y formatos en español

extension Calendar {
    /// Calendario de la app: gregoriano, semana que empieza en lunes, en español.
    static let app: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "es_ES")
        c.firstWeekday = 2
        c.timeZone = TimeZone.autoupdatingCurrent
        return c
    }()

    func inicioDeMes(de fecha: Date) -> Date {
        self.date(from: dateComponents([.year, .month], from: fecha)) ?? fecha
    }
}

enum Fmt {
    private static func crear(_ formato: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.calendar = Calendar.app
        f.dateFormat = formato
        return f
    }

    static let hora = crear("HH:mm")
    static let mesAnio = crear("LLLL yyyy")
    static let diaLargo = crear("EEEE, d 'de' MMMM")
    static let diaCorto = crear("EEE d MMM")
    static let diaMes = crear("d MMM")
    static let fechaCorta = crear("dd/MM/yyyy")

    private static let formateadorMoneda: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }()

    private static let formateadorNumero: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "es_ES")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 0
        f.maximumFractionDigits = 1
        return f
    }()

    static func moneda(_ valor: Double, simbolo: String = "€", ocultar: Bool = false, conSigno: Bool = false) -> String {
        if ocultar { return "•••• \(simbolo)" }
        let absVal = abs(valor)
        let cuerpo = formateadorMoneda.string(from: NSNumber(value: absVal)) ?? String(format: "%.2f", absVal)
        let signo: String
        if valor < -0.004 {
            signo = "−"
        } else if conSigno && valor > 0.004 {
            signo = "+"
        } else {
            signo = ""
        }
        return "\(signo)\(cuerpo) \(simbolo)"
    }

    static func numero(_ valor: Double, decimales: Int = 1) -> String {
        if decimales == 0 || abs(valor - valor.rounded()) < 0.05 {
            formateadorNumero.maximumFractionDigits = 0
            return formateadorNumero.string(from: NSNumber(value: valor.rounded())) ?? "\(Int(valor.rounded()))"
        }
        formateadorNumero.maximumFractionDigits = decimales
        return formateadorNumero.string(from: NSNumber(value: valor)) ?? String(format: "%.\(decimales)f", valor)
    }

    static func diaRelativo(_ fecha: Date) -> String {
        let cal = Calendar.app
        if cal.isDateInToday(fecha) { return "Hoy" }
        if cal.isDateInYesterday(fecha) { return "Ayer" }
        if cal.isDateInTomorrow(fecha) { return "Mañana" }
        return diaLargo.string(from: fecha).primeraMayuscula
    }
}

enum PestanaApp: String, CaseIterable, Identifiable {
    case hoy, calendario, tareas, gimnasio, ciclo, dinero, nutricion, ia

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .hoy: return "Hoy"
        case .calendario: return "Agenda"
        case .tareas: return "Tareas"
        case .gimnasio: return "Gym"
        case .ciclo: return "Ciclo"
        case .dinero: return "Dinero"
        case .nutricion: return "Nutri"
        case .ia: return "IA"
        }
    }

    var icono: String {
        switch self {
        case .hoy: return "sun.max.fill"
        case .calendario: return "calendar"
        case .tareas: return "checklist"
        case .gimnasio: return "dumbbell.fill"
        case .ciclo: return "drop.fill"
        case .dinero: return "eurosign.circle.fill"
        case .nutricion: return "fork.knife"
        case .ia: return "sparkles"
        }
    }

    var colorActivo: Color {
        switch self {
        case .hoy, .calendario, .tareas: return Theme.accent
        case .gimnasio: return Theme.naranja
        case .ciclo: return Theme.rosa
        case .dinero: return Theme.dinero
        case .nutricion: return Theme.nutricion
        case .ia: return Theme.ia
        }
    }
}

extension String {
    var primeraMayuscula: String {
        prefix(1).uppercased() + dropFirst()
    }
}

func plural(_ n: Int, _ uno: String, _ varios: String) -> String {
    "\(n) \(n == 1 ? uno : varios)"
}

// MARK: - Liquid Glass (iOS 26) con alternativa translúcida para versiones anteriores

/// Color de ambiente de la pestaña actual: tiñe el fondo y cambia con cada sección.
private struct ColorAmbienteKey: EnvironmentKey {
    static let defaultValue: Color = Theme.accent
}

extension EnvironmentValues {
    var colorAmbiente: Color {
        get { self[ColorAmbienteKey.self] }
        set { self[ColorAmbienteKey.self] = newValue }
    }
}

/// Fondo colorido sobre el que el vidrio refracta la luz.
struct FondoApp: View {
    @Environment(\.colorScheme) private var esquema
    @Environment(\.colorAmbiente) private var ambiente

    var body: some View {
        let oscuro = esquema == .dark

        ZStack {
            LinearGradient(
                colors: oscuro
                    ? [Color(hex: 0x070A18), Color(hex: 0x10162E), Color(hex: 0x0A1226)]
                    : [Color(hex: 0xF4F6FF), Color(hex: 0xEAF1FF), Color(hex: 0xF7F0FF)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(ambiente.opacity(oscuro ? 0.55 : 0.38))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: -150, y: -300)
            Circle()
                .fill(Theme.cielo.opacity(oscuro ? 0.40 : 0.30))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: 170, y: -60)
            Circle()
                .fill(Theme.lila.opacity(oscuro ? 0.40 : 0.28))
                .frame(width: 340, height: 340)
                .blur(radius: 90)
                .offset(x: -130, y: 300)
            Circle()
                .fill(Theme.turquesa.opacity(oscuro ? 0.28 : 0.20))
                .frame(width: 260, height: 260)
                .blur(radius: 80)
                .offset(x: 160, y: 380)
        }
        .drawingGroup()
    }
}

/// Vidrio para iOS anteriores a 26: material translúcido, brillo en el borde y sombra suave.
struct VidrioClasico<S: Shape>: ViewModifier {
    let forma: S
    let tinte: Color?
    @Environment(\.colorScheme) private var esquema

    func body(content: Content) -> some View {
        let oscuro = esquema == .dark

        content
            .background {
                ZStack {
                    forma.fill(.ultraThinMaterial)
                    if let tinte = tinte {
                        forma.fill(tinte.opacity(0.62))
                    }
                    forma.fill(
                        LinearGradient(
                            colors: [Color.white.opacity(oscuro ? 0.10 : 0.35), Color.white.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                }
            }
            .overlay {
                forma.stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(oscuro ? 0.55 : 0.9),
                            Color.white.opacity(0.05),
                            Color.white.opacity(oscuro ? 0.25 : 0.5)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            }
            .shadow(color: Color.black.opacity(oscuro ? 0.35 : 0.12), radius: 14, x: 0, y: 8)
    }
}

extension View {
    /// Panel de vidrio líquido (iOS 26) o material translúcido en versiones anteriores.
    @ViewBuilder
    func vidrio<S: Shape>(en forma: S) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: forma)
        } else {
            self.modifier(VidrioClasico(forma: forma, tinte: nil))
        }
        #else
        self.modifier(VidrioClasico(forma: forma, tinte: nil))
        #endif
    }

    /// Vidrio líquido teñido de un color (botones destacados y cabeceras).
    @ViewBuilder
    func vidrioTinte<S: Shape>(_ color: Color, en forma: S, interactivo: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.tint(color).interactive(interactivo), in: forma)
        } else {
            self.modifier(VidrioClasico(forma: forma, tinte: color))
        }
        #else
        self.modifier(VidrioClasico(forma: forma, tinte: color))
        #endif
    }
}

// MARK: - Tarjetas y fondo

struct EstiloTarjeta: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .vidrio(en: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

extension View {
    func tarjeta() -> some View {
        modifier(EstiloTarjeta())
    }

    func fondoApp() -> some View {
        background(FondoApp().ignoresSafeArea())
    }
}
