import SwiftUI
import UIKit

struct IAView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.barraPestanasMinY) private var barraPestanasMinY
    @StateObject private var servicio = IAService()

    @AppStorage(ConfiguracionIA.kModo) private var modoRaw: String = ModoIA.online.rawValue
    @AppStorage(ConfiguracionIA.kProveedor) private var proveedorRaw: String = ProveedorIA.openRouter.rawValue
    @AppStorage(ConfiguracionIA.kIncluirContexto) private var incluirContexto: Bool = true

    @State private var entrada = ""
    @State private var mostrarAjustes = false
    @State private var confirmarLimpiar = false
    @State private var tecladoVisible = false
    @State private var baseVStackMaxY: CGFloat? = nil
    @FocusState private var campoEnfocado: Bool

    private var rellenoInferior: CGFloat {
        if tecladoVisible { return 8 }
        if let barraY = barraPestanasMinY, let fondoY = baseVStackMaxY {
            return max(0, fondoY - barraY) + 8
        }
        return 84
    }

    private var modo: ModoIA {
        get { ModoIA(rawValue: modoRaw) ?? .online }
    }

    private var proveedorActual: ProveedorIA {
        ProveedorIA(rawValue: proveedorRaw) ?? .openRouter
    }

    private var tieneClaveConfigurada: Bool {
        !ConfiguracionIA.clave(para: proveedorActual).isEmpty
    }

    private let sugerencias: [(texto: String, icono: String)] = [
        ("Resumen de hoy", "sun.max.fill"),
        ("¿Qué tareas tengo pendientes?", "checklist"),
        ("¿Cuánto he gastado este mes?", "eurosign.circle.fill"),
        ("¿Qué me toca hoy en el gym?", "dumbbell.fill"),
        ("¿Cómo voy de calorías y proteínas?", "fork.knife"),
        ("Eventos de esta semana", "calendar")
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                cabeceraModo
                zonaConversacion
                barraEntradaFlotante
                    .padding(.bottom, rellenoInferior)
                    .layoutPriority(1)
            }
            .background {
                GeometryReader { geo in
                    Color.clear
                        .onAppear { baseVStackMaxY = geo.frame(in: .global).maxY }
                        .onChange(of: geo.frame(in: .global).maxY) { nuevo in
                            baseVStackMaxY = nuevo
                        }
                }
            }
            .fondoApp()
            .navigationTitle("Asistente")
            .navigationBarTitleDisplayMode(.inline)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                withAnimation(.easeOut(duration: 0.22)) {
                    tecladoVisible = true
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                withAnimation(.easeOut(duration: 0.22)) {
                    tecladoVisible = false
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        confirmarLimpiar = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .disabled(servicio.mensajes.isEmpty || servicio.cargando)
                    .accessibilityLabel("Limpiar chat")
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        mostrarAjustes = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel("Ajustes de IA")
                }
            }
            .sheet(isPresented: $mostrarAjustes) {
                AjustesView()
            }
            .confirmationDialog(
                "¿Borrar el historial de esta conversación?",
                isPresented: $confirmarLimpiar,
                titleVisibility: .visible
            ) {
                Button("Limpiar chat", role: .destructive) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        servicio.limpiarHistorial()
                    }
                }
                Button("Cancelar", role: .cancel) {}
            }
        }
    }

    // MARK: - Selector rápido Online / Sin cobertura

    private var cabeceraModo: some View {
        VStack(spacing: 8) {
            SelectorModoCristal(seleccion: Binding(
                get: { modo },
                set: { nuevo in
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        modoRaw = nuevo.rawValue
                    }
                }
            ))

            HStack(spacing: 6) {
                if modo == .online {
                    if tieneClaveConfigurada {
                        Label(
                            "\(proveedorActual.nombre) · \(ConfiguracionIA.modeloEfectivo(para: proveedorActual))",
                            systemImage: "checkmark.seal.fill"
                        )
                        .foregroundStyle(Theme.ia)
                    } else {
                        Button {
                            mostrarAjustes = true
                        } label: {
                            Label("Configura tu API Key en Ajustes para usar modo Online", systemImage: "key.fill")
                                .foregroundStyle(Color.orange)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Label("100% local · Apple NaturalLanguage + tus datos", systemImage: "iphone")
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                if modo == .online {
                    Button {
                        incluirContexto.toggle()
                    } label: {
                        Label(incluirContexto ? "Con agenda" : "Sin agenda", systemImage: incluirContexto ? "doc.text.fill" : "doc")
                            .font(.system(.caption2, design: .rounded).weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .foregroundStyle(incluirContexto ? Theme.ia : Color.secondary)
                            .background(
                                (incluirContexto ? Theme.ia : Color.secondary).opacity(0.14),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .font(.system(.caption2, design: .rounded).weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    // MARK: - Área de mensajes

    private var zonaConversacion: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    if servicio.mensajes.isEmpty {
                        tarjetaBienvenida
                            .padding(.top, 8)
                    } else {
                        ForEach(servicio.mensajes) { msg in
                            BurbujaMensajeIA(mensaje: msg) {
                                mostrarAjustes = true
                            }
                            .id(msg.id)
                        }
                    }

                    if servicio.cargando {
                        indicadorPensando
                            .id("indicador-cargando")
                    }

                    Color.clear
                        .frame(height: 4)
                        .id("ancla-final")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture {
                if campoEnfocado {
                    campoEnfocado = false
                }
            }
            .onAppear {
                if !servicio.mensajes.isEmpty {
                    proxy.scrollTo("ancla-final", anchor: .bottom)
                }
            }
            .onChange(of: servicio.mensajes.count) { _ in
                desplazarAlFinal(proxy)
            }
            .onChange(of: servicio.cargando) { _ in
                desplazarAlFinal(proxy)
            }
            .onChange(of: tecladoVisible) { visible in
                if visible {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        desplazarAlFinal(proxy)
                    }
                }
            }
        }
    }

    private func desplazarAlFinal(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.25)) {
            proxy.scrollTo("ancla-final", anchor: .bottom)
        }
    }

    private var tarjetaBienvenida: some View {
        VStack(spacing: 16) {
            VStack(spacing: 10) {
                Image(systemName: modo == .online ? "sparkles" : "brain.head.profile")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(Theme.gradienteIA)
                    .frame(width: 66, height: 66)
                    .vidrio(en: Circle())

                Text(modo == .online ? "Asistente IA Online" : "Asistente Sin Cobertura")
                    .font(.system(.title3, design: .rounded).weight(.bold))

                Text(
                    modo == .online
                        ? "Conversa libremente sobre cualquier tema con \(proveedorActual.nombre) y el contexto real de tu agenda, tareas, dinero, gimnasio y nutrición."
                        : "Conversación abierta 100% local en tu iPhone con Apple NaturalLanguage, con memoria de hilo y acceso directo a los datos de tu agenda."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
            .tarjeta()

            VStack(alignment: .leading, spacing: 10) {
                TituloSeccion(texto: "Prueba a preguntar", icono: "text.bubble.fill", color: Theme.ia)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 8)], spacing: 8) {
                    ForEach(sugerencias, id: \.texto) { item in
                        Button {
                            enviarTexto(item.texto)
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: item.icono)
                                    .font(.caption)
                                    .foregroundStyle(Theme.ia)
                                Text(item.texto)
                                    .font(.system(.caption, design: .rounded).weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .vidrio(en: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var indicadorPensando: some View {
        HStack {
            HStack(spacing: 10) {
                ProgressView()
                    .tint(Theme.ia)
                Text(modo == .online ? "Consultando a \(proveedorActual.nombre)…" : "Analizando tu agenda…")
                    .font(.system(.subheadline, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .vidrio(en: RoundedRectangle(cornerRadius: 18, style: .continuous))
            Spacer(minLength: 40)
        }
    }

    // MARK: - Barra de entrada flotante Liquid Glass

    private var barraEntradaFlotante: some View {
        let puedeEnviar = !entrada.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !servicio.cargando

        return HStack(alignment: .bottom, spacing: 10) {
            HStack(alignment: .bottom, spacing: 6) {
                TextField(
                    "Escribe tu mensaje…",
                    text: $entrada,
                    axis: .vertical
                )
                .textFieldStyle(.plain)
                .lineLimit(1...5)
                .font(.system(.body, design: .rounded))
                .focused($campoEnfocado)
                .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
                .submitLabel(.send)
                .onSubmit {
                    if puedeEnviar {
                        enviarTexto(entrada)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Theme.fondoInterior, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(campoEnfocado ? Theme.ia.opacity(0.65) : Color.primary.opacity(0.08), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .onTapGesture {
                campoEnfocado = true
            }

            Button {
                enviarTexto(entrada)
            } label: {
                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 40, height: 40)
                    .vidrioTinte(puedeEnviar ? Theme.ia : Color.gray, en: Circle(), interactivo: true)
                    .opacity(puedeEnviar ? 1 : 0.45)
            }
            .buttonStyle(.plain)
            .disabled(!puedeEnviar)
            .accessibilityLabel("Enviar mensaje")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .vidrio(en: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 6)
    }

    private func enviarTexto(_ texto: String) {
        let limpio = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        if texto == entrada {
            entrada = ""
        }
        campoEnfocado = false
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        Task {
            await servicio.enviar(texto: limpio, modo: modo, almacen: almacen)
        }
    }
}

// MARK: - Selector segmentado Liquid Glass

private struct SelectorModoCristal: View {
    @Binding var seleccion: ModoIA
    @Namespace private var animacion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(ModoIA.allCases) { opcion in
                let activo = seleccion == opcion
                Button {
                    seleccion = opcion
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: opcion.icono)
                            .font(.system(size: 13, weight: .semibold))
                        Text(opcion.titulo)
                            .font(.system(.subheadline, design: .rounded).weight(activo ? .bold : .medium))
                    }
                    .foregroundStyle(activo ? Color.white : Color.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if activo {
                            Capsule()
                                .fill(opcion == .online ? Theme.ia : Color(hex: 0x64748B))
                                .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                                .matchedGeometryEffect(id: "modo-pildora", in: animacion)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .vidrio(en: Capsule())
    }
}

// MARK: - Burbuja de mensaje Liquid Glass

private struct BurbujaMensajeIA: View {
    let mensaje: MensajeIA
    var onAbrirAjustes: () -> Void

    private var textoFormateado: Text {
        if let attr = try? AttributedString(
            markdown: mensaje.texto,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attr)
        }
        return Text(mensaje.texto)
    }

    var body: some View {
        HStack {
            if mensaje.esUsuario {
                Spacer(minLength: 48)
                contenidoUsuario
            } else {
                contenidoAsistente
                Spacer(minLength: 36)
            }
        }
    }

    private var contenidoUsuario: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(mensaje.texto)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Color.white)
                .textSelection(.enabled)

            Text(Fmt.hora.string(from: mensaje.fecha))
                .font(.system(size: 10, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.75))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .vidrioTinte(Theme.ia, en: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .contextMenu {
            Button {
                UIPasteboard.general.string = mensaje.texto
            } label: {
                Label("Copiar", systemImage: "doc.on.doc")
            }
        }
    }

    private var contenidoAsistente: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: mensaje.esError ? "exclamationmark.triangle.fill" : mensaje.modo.icono)
                    .font(.system(size: 11, weight: .semibold))
                Text(mensaje.etiquetaModelo ?? mensaje.modo.titulo)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                Spacer(minLength: 8)
                Text(Fmt.hora.string(from: mensaje.fecha))
                    .font(.system(size: 10, design: .rounded))
                    .opacity(0.7)
            }
            .foregroundStyle(mensaje.esError ? Color.red : Theme.ia)

            textoFormateado
                .font(.system(.subheadline, design: .rounded))
                .foregroundStyle(.primary)
                .textSelection(.enabled)

            if mensaje.esError {
                Button {
                    onAbrirAjustes()
                } label: {
                    Label("Revisar API Key en Ajustes", systemImage: "gearshape.fill")
                        .font(.system(.caption, design: .rounded).weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .foregroundStyle(Color.white)
                        .vidrioTinte(Theme.ia, en: Capsule(), interactivo: true)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .modifier(EstiloBurbujaAsistente(esError: mensaje.esError))
        .contextMenu {
            Button {
                UIPasteboard.general.string = mensaje.texto
            } label: {
                Label("Copiar respuesta", systemImage: "doc.on.doc")
            }
        }
    }
}

private struct EstiloBurbujaAsistente: ViewModifier {
    let esError: Bool

    func body(content: Content) -> some View {
        let forma = RoundedRectangle(cornerRadius: 20, style: .continuous)
        if esError {
            content
                .vidrio(en: forma)
                .overlay(forma.stroke(Color.red.opacity(0.45), lineWidth: 1))
        } else {
            content
                .vidrio(en: forma)
        }
    }
}
