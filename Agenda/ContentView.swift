import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var almacen: Almacen
    @State private var tecladoVisible = false

    var body: some View {
        Group {
            switch almacen.pestana {
            case .hoy:
                HoyView()
            case .calendario:
                CalendarioView()
            case .tareas:
                TareasView()
            case .gimnasio:
                GimnasioView()
            case .ciclo:
                CicloView()
            case .dinero:
                DineroView()
            case .nutricion:
                NutricionView()
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !tecladoVisible {
                barraPestanas
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            tecladoVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            tecladoVisible = false
        }
    }

    private var barraPestanas: some View {
        VStack(spacing: 0) {
            Divider().opacity(0.4)
            HStack(spacing: 2) {
                ForEach(PestanaApp.allCases) { p in
                    let activa = almacen.pestana == p
                    Button {
                        withAnimation(.easeInOut(duration: 0.16)) {
                            almacen.pestana = p
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: p.icono)
                                .font(.system(size: 18, weight: activa ? .semibold : .regular))
                                .frame(height: 22)
                            Text(p.titulo)
                                .font(.system(size: 10, weight: activa ? .bold : .medium, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .foregroundStyle(activa ? p.colorActivo : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            activa ? p.colorActivo.opacity(0.11) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 5)
            .padding(.bottom, 4)
        }
        .background(.ultraThinMaterial)
    }
}
