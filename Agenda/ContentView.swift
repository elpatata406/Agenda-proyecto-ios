import SwiftUI
import UIKit

private struct BarraPestanasMinYKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

extension EnvironmentValues {
    var barraPestanasMinY: CGFloat? {
        get { self[BarraPestanasMinYKey.self] }
        set { self[BarraPestanasMinYKey.self] = newValue }
    }
}

struct ContentView: View {
    @EnvironmentObject var almacen: Almacen
    @State private var tecladoVisible = false
    @State private var barraPestanasMinY: CGFloat? = nil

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
        .environment(\.barraPestanasMinY, tecladoVisible ? nil : barraPestanasMinY)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !tecladoVisible {
                BarraPestanasVidrio(seleccion: $almacen.pestana)
                    .background {
                        GeometryReader { geo in
                            Color.clear
                                .onAppear { barraPestanasMinY = geo.frame(in: .global).minY }
                                .onChange(of: geo.frame(in: .global).minY) { nuevo in
                                    barraPestanasMinY = nuevo
                                }
                        }
                    }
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

/// Barra de pestañas flotante de vidrio líquido, con una "píldora" deslizante estilo Teléfono de iOS.
struct BarraPestanasVidrio: View {
    @Binding var seleccion: PestanaApp
    @Namespace private var espacio
    @Environment(\.colorScheme) private var esquema

    @State private var anchoBarra: CGFloat = 0
    @State private var arrastrando = false
    @State private var offsetArrastre: CGFloat? = nil
    @State private var pestanaArrastrada: PestanaApp? = nil

    private var pestanas: [PestanaApp] { PestanaApp.allCases }

    private var pestanaVisual: PestanaApp {
        pestanaArrastrada ?? seleccion
    }

    private var anchoTab: CGFloat {
        guard anchoBarra > 0, !pestanas.isEmpty else { return 0 }
        return anchoBarra / CGFloat(pestanas.count)
    }

    private var posicionPildoraX: CGFloat {
        if let offset = offsetArrastre {
            return offset
        }
        let idx = pestanas.firstIndex(of: seleccion) ?? 0
        return CGFloat(idx) * anchoTab
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(pestanas) { pestana in
                boton(pestana)
            }
        }
        .background {
            GeometryReader { geo in
                Color.clear
                    .onAppear { anchoBarra = geo.size.width }
                    .onChange(of: geo.size.width) { nuevo in
                        anchoBarra = nuevo
                    }
            }
        }
        .background(alignment: .leading) {
            if anchoTab > 0 {
                pildoraLiquidGlass
                    .frame(width: anchoTab)
                    .offset(x: posicionPildoraX)
                    .allowsHitTesting(false)
            }
        }
        .coordinateSpace(name: "barraPestanasVidrio")
        .simultaneousGesture(gestoDeslizamiento)
        .padding(5)
        .vidrio(en: Capsule())
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 2)
    }

    private var gestoDeslizamiento: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .named("barraPestanasVidrio"))
            .onChanged { valor in
                guard anchoTab > 0 else { return }
                // Ignora gestos predominantemente verticales si no se inició un arrastre horizontal.
                if !arrastrando && abs(valor.translation.height) > abs(valor.translation.width) {
                    return
                }

                if !arrastrando {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) {
                        arrastrando = true
                    }
                }

                let limite = max(0, anchoBarra - anchoTab)
                let nuevaX = min(max(valor.location.x - anchoTab / 2, 0), limite)
                withAnimation(.interactiveSpring(response: 0.16, dampingFraction: 0.85)) {
                    offsetArrastre = nuevaX
                }

                let idx = min(max(Int(((nuevaX + anchoTab / 2) / anchoTab).rounded(.down)), 0), pestanas.count - 1)
                let candidata = pestanas[idx]
                if pestanaArrastrada != candidata {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.80)) {
                        pestanaArrastrada = candidata
                    }
                }
            }
            .onEnded { _ in
                guard arrastrando else { return }
                let destino = pestanaArrastrada ?? seleccion
                if destino != seleccion {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                withAnimation(.spring(response: 0.36, dampingFraction: 0.72)) {
                    seleccion = destino
                    offsetArrastre = nil
                    pestanaArrastrada = nil
                    arrastrando = false
                }
            }
    }

    @ViewBuilder
    private var pildoraLiquidGlass: some View {
        let color = pestanaVisual.colorActivo
        let oscuro = esquema == .dark

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            Capsule()
                .fill(Color.clear)
                .glassEffect(.regular.tint(color.opacity(arrastrando ? 0.30 : 0.20)).interactive(true), in: Capsule())
                .scaleEffect(x: arrastrando ? 1.12 : 1.0, y: arrastrando ? 1.08 : 1.0)
                .shadow(color: color.opacity(arrastrando ? 0.30 : 0.14), radius: arrastrando ? 12 : 6, x: 0, y: arrastrando ? 4 : 2)
        } else {
            pildoraVidrioClasico(color: color, oscuro: oscuro)
        }
        #else
        pildoraVidrioClasico(color: color, oscuro: oscuro)
        #endif
    }

    private func pildoraVidrioClasico(color: Color, oscuro: Bool) -> some View {
        ZStack {
            Capsule()
                .fill(arrastrando ? AnyShapeStyle(Material.thinMaterial) : AnyShapeStyle(Material.ultraThinMaterial))
            Capsule()
                .fill(color.opacity(arrastrando ? 0.24 : 0.18))
            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(arrastrando ? (oscuro ? 0.26 : 0.55) : (oscuro ? 0.14 : 0.36)),
                            Color.white.opacity(0.02)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
        .overlay {
            Capsule()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(arrastrando ? 0.90 : (oscuro ? 0.55 : 0.85)),
                            color.opacity(arrastrando ? 0.55 : 0.35),
                            Color.white.opacity(arrastrando ? 0.50 : 0.25)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: arrastrando ? 1.3 : 1.0
                )
        }
        .scaleEffect(x: arrastrando ? 1.12 : 1.0, y: arrastrando ? 1.08 : 1.0)
        .shadow(color: color.opacity(arrastrando ? 0.32 : 0.16), radius: arrastrando ? 12 : 6, x: 0, y: arrastrando ? 4 : 2)
    }

    private func boton(_ pestana: PestanaApp) -> some View {
        let activa = pestanaVisual == pestana

        return Button {
            guard !arrastrando, seleccion != pestana else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                seleccion = pestana
            }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: pestana.icono)
                    .font(.system(size: 18, weight: activa ? .semibold : .regular))
                    .scaleEffect(activa ? (arrastrando ? 1.18 : 1.10) : 1.0)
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
                        .fill(pestana.colorActivo.opacity(0.06))
                        .matchedGeometryEffect(id: "pildora", in: espacio)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
