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
            case .ia:
                IAView()
            }
        }
        .environment(\.colorAmbiente, almacen.pestana.colorActivo)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !tecladoVisible {
                BarraPestanasVidrio(seleccion: $almacen.pestana)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            tecladoVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            tecladoVisible = false
        }
    }
}

/// Barra de pestañas flotante de vidrio líquido, con una "píldora" que se desliza hasta la pestaña activa.
struct BarraPestanasVidrio: View {
    @Binding var seleccion: PestanaApp
    @Namespace private var espacio

    var body: some View {
        HStack(spacing: 0) {
            ForEach(PestanaApp.allCases) { pestana in
                boton(pestana)
            }
        }
        .padding(5)
        .vidrio(en: Capsule())
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 2)
    }

    private func boton(_ pestana: PestanaApp) -> some View {
        let activa = seleccion == pestana

        return Button {
            guard seleccion != pestana else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                seleccion = pestana
            }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: pestana.icono)
                    .font(.system(size: 18, weight: activa ? .semibold : .regular))
                    .scaleEffect(activa ? 1.1 : 1.0)
                    .frame(height: 22)
                Text(pestana.titulo)
                    .font(.system(size: 10, weight: activa ? .bold : .medium, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(activa ? pestana.colorActivo : Color.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background {
                if activa {
                    Capsule()
                        .fill(pestana.colorActivo.opacity(0.20))
                        .overlay(Capsule().stroke(pestana.colorActivo.opacity(0.40), lineWidth: 1))
                        .matchedGeometryEffect(id: "pildora", in: espacio)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
