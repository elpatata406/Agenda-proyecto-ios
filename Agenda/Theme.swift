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
}

extension String {
    var primeraMayuscula: String {
        prefix(1).uppercased() + dropFirst()
    }
}

func plural(_ n: Int, _ uno: String, _ varios: String) -> String {
    "\(n) \(n == 1 ? uno : varios)"
}

// MARK: - Fondo y tarjetas

struct FondoApp: View {
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
            Circle()
                .fill(Theme.accent.opacity(0.18))
                .frame(width: 320, height: 320)
                .blur(radius: 70)
                .offset(x: -140, y: -300)
            Circle()
                .fill(Theme.cielo.opacity(0.14))
                .frame(width: 300, height: 300)
                .blur(radius: 70)
                .offset(x: 160, y: 300)
        }
    }
}

struct EstiloTarjeta: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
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
