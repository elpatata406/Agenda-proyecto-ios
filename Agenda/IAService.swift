import Foundation
import NaturalLanguage
import SwiftUI

// MARK: - Modos y proveedores de IA

enum ModoIA: String, CaseIterable, Identifiable, Codable {
    case online
    case offline

    var id: String { rawValue }

    var titulo: String {
        switch self {
        case .online: return "Online"
        case .offline: return "Sin cobertura"
        }
    }

    var icono: String {
        switch self {
        case .online: return "sparkles"
        case .offline: return "wifi.slash"
        }
    }
}

struct OpcionModeloIA: Identifiable, Hashable {
    let id: String
    let nombre: String
}

enum ProveedorIA: String, CaseIterable, Identifiable, Codable {
    case openRouter
    case groq
    case gemini
    case openai

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .openRouter: return "OpenRouter"
        case .groq: return "Groq"
        case .gemini: return "Google Gemini"
        case .openai: return "OpenAI / Compatible"
        }
    }

    var descripcionCorta: String {
        switch self {
        case .openRouter: return "Modelos gratis (Llama, DeepSeek, Gemma, Qwen)"
        case .groq: return "Muy rápido con capa gratuita (Llama 3.3)"
        case .gemini: return "API gratuita de Google AI Studio"
        case .openai: return "OpenAI o endpoint compatible personalizado"
        }
    }

    var icono: String {
        switch self {
        case .openRouter: return "arrow.triangle.branch"
        case .groq: return "bolt.fill"
        case .gemini: return "sparkles"
        case .openai: return "network"
        }
    }

    var urlPortalClaves: URL {
        switch self {
        case .openRouter: return URL(string: "https://openrouter.ai/keys")!
        case .groq: return URL(string: "https://console.groq.com/keys")!
        case .gemini: return URL(string: "https://aistudio.google.com/apikey")!
        case .openai: return URL(string: "https://platform.openai.com/api-keys")!
        }
    }

    var textoEnlacePortal: String {
        switch self {
        case .openRouter: return "Conseguir clave gratis en OpenRouter"
        case .groq: return "Conseguir clave gratis en Groq"
        case .gemini: return "Conseguir clave gratis en Google AI Studio"
        case .openai: return "Gestionar clave en OpenAI"
        }
    }

    var placeholderClave: String {
        switch self {
        case .openRouter: return "sk-or-v1-..."
        case .groq: return "gsk_..."
        case .gemini: return "AIza..."
        case .openai: return "sk-..."
        }
    }

    var endpointPorDefecto: String {
        switch self {
        case .openRouter: return "https://openrouter.ai/api/v1/chat/completions"
        case .groq: return "https://api.groq.com/openai/v1/chat/completions"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta"
        case .openai: return "https://api.openai.com/v1/chat/completions"
        }
    }

    static let idPersonalizado = "__custom__"

    var modelosDisponibles: [OpcionModeloIA] {
        switch self {
        case .openRouter:
            return [
                OpcionModeloIA(id: "openrouter/free", nombre: "Auto Gratis (OpenRouter Free)"),
                OpcionModeloIA(id: "meta-llama/llama-3.3-70b-instruct:free", nombre: "Llama 3.3 70B (Gratis)"),
                OpcionModeloIA(id: "deepseek/deepseek-chat-v3-0324:free", nombre: "DeepSeek V3 (Gratis)"),
                OpcionModeloIA(id: "google/gemma-3-27b-it:free", nombre: "Gemma 3 27B (Gratis)"),
                OpcionModeloIA(id: "qwen/qwen-2.5-72b-instruct:free", nombre: "Qwen 2.5 72B (Gratis)"),
                OpcionModeloIA(id: Self.idPersonalizado, nombre: "Modelo personalizado…")
            ]
        case .groq:
            return [
                OpcionModeloIA(id: "llama-3.3-70b-versatile", nombre: "Llama 3.3 70B Versatile"),
                OpcionModeloIA(id: "llama-3.1-8b-instant", nombre: "Llama 3.1 8B Instant (ultrarrápido)"),
                OpcionModeloIA(id: "meta-llama/llama-4-scout-17b-16e-instruct", nombre: "Llama 4 Scout 17B"),
                OpcionModeloIA(id: Self.idPersonalizado, nombre: "Modelo personalizado…")
            ]
        case .gemini:
            return [
                OpcionModeloIA(id: "auto", nombre: "Automático (recomendado)"),
                OpcionModeloIA(id: "gemini-3.8-flash", nombre: "Gemini 3.8 Flash"),
                OpcionModeloIA(id: "gemini-3.6-flash", nombre: "Gemini 3.6 Flash"),
                OpcionModeloIA(id: "gemini-3.5-flash-lite", nombre: "Gemini 3.5 Flash-Lite"),
                OpcionModeloIA(id: "gemini-2.5-flash", nombre: "Gemini 2.5 Flash"),
                OpcionModeloIA(id: Self.idPersonalizado, nombre: "Modelo personalizado…")
            ]
        case .openai:
            return [
                OpcionModeloIA(id: "gpt-4o-mini", nombre: "GPT-4o mini"),
                OpcionModeloIA(id: "gpt-4.1-mini", nombre: "GPT-4.1 mini"),
                OpcionModeloIA(id: Self.idPersonalizado, nombre: "Modelo personalizado…")
            ]
        }
    }

    var modeloPorDefecto: String {
        modelosDisponibles.first?.id ?? "auto"
    }
}

// MARK: - Configuración persistente (UserDefaults / @AppStorage)

enum ConfiguracionIA {
    static let kModo = "agenda.ia.modo"
    static let kProveedor = "agenda.ia.proveedor"
    static let kIncluirContexto = "agenda.ia.incluirContexto"
    static let kEndpointOpenAI = "agenda.ia.endpointOpenAI"
    static let kHistorial = "agenda.ia.historial"

    static func kClave(_ proveedor: ProveedorIA) -> String {
        "agenda.ia.clave.\(proveedor.rawValue)"
    }

    static func kModelo(_ proveedor: ProveedorIA) -> String {
        "agenda.ia.modelo.\(proveedor.rawValue)"
    }

    static func kModeloPersonalizado(_ proveedor: ProveedorIA) -> String {
        "agenda.ia.modeloCustom.\(proveedor.rawValue)"
    }

    static func limpiarClave(_ texto: String) -> String {
        String(texto.filter { c in
            !c.isWhitespace && c != "\"" && c != "'" && c != "“" && c != "”"
        })
    }

    static var proveedorActual: ProveedorIA {
        let raw = UserDefaults.standard.string(forKey: kProveedor) ?? ProveedorIA.openRouter.rawValue
        return ProveedorIA(rawValue: raw) ?? .openRouter
    }

    static func clave(para proveedor: ProveedorIA) -> String {
        limpiarClave(UserDefaults.standard.string(forKey: kClave(proveedor)) ?? "")
    }

    static func guardarClave(_ clave: String, para proveedor: ProveedorIA) {
        UserDefaults.standard.set(limpiarClave(clave), forKey: kClave(proveedor))
    }

    static func modeloSeleccionado(para proveedor: ProveedorIA) -> String {
        let guardado = (UserDefaults.standard.string(forKey: kModelo(proveedor)) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if guardado.isEmpty { return proveedor.modeloPorDefecto }
        if proveedor.modelosDisponibles.contains(where: { $0.id == guardado }) {
            return guardado
        }
        return proveedor.modeloPorDefecto
    }

    static func modeloEfectivo(para proveedor: ProveedorIA) -> String {
        let sel = modeloSeleccionado(para: proveedor)
        if sel == ProveedorIA.idPersonalizado {
            let custom = (UserDefaults.standard.string(forKey: kModeloPersonalizado(proveedor)) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return custom.isEmpty ? proveedor.modeloPorDefecto : custom
        }
        return sel
    }

    static func endpoint(para proveedor: ProveedorIA) -> String {
        if proveedor == .openai {
            let custom = (UserDefaults.standard.string(forKey: kEndpointOpenAI) ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return custom.isEmpty ? proveedor.endpointPorDefecto : custom
        }
        return proveedor.endpointPorDefecto
    }

    static var incluirContexto: Bool {
        if UserDefaults.standard.object(forKey: kIncluirContexto) == nil { return true }
        return UserDefaults.standard.bool(forKey: kIncluirContexto)
    }
}

// MARK: - Modelos de Chat y Errores

struct MensajeIA: Identifiable, Codable, Equatable {
    var id = UUID()
    var esUsuario: Bool
    var texto: String
    var fecha = Date()
    var modo: ModoIA
    var etiquetaModelo: String? = nil
    var esError = false
}

enum ErrorIA: LocalizedError {
    case claveFaltante(ProveedorIA)
    case claveInvalida(String)
    case sinConexion
    case limiteUso(String)
    case urlInvalida
    case respuestaInvalida(String)
    case servidor(Int, String)

    var errorDescription: String? {
        switch self {
        case .claveFaltante(let proveedor):
            return "No hay API Key configurada para \(proveedor.nombre). Añádela en Ajustes (icono de engranaje arriba) o cambia al modo «Sin cobertura»."
        case .claveInvalida(let detalle):
            return "API Key rechazada (\(detalle)). Revisa que la clave de tu proveedor sea correcta y no tenga espacios."
        case .sinConexion:
            return "Sin conexión a internet o tiempo de espera agotado. Puedes activar el modo «Sin cobertura» arriba para consultar tu agenda 100% offline."
        case .limiteUso(let detalle):
            return "Se ha alcanzado el límite de uso del modelo (\(detalle)). Espera un momento o cambia a otro modelo gratuito en Ajustes."
        case .urlInvalida:
            return "La URL del endpoint configurado no es válida."
        case .respuestaInvalida(let detalle):
            return "No se pudo interpretar la respuesta del servidor (\(detalle))."
        case .servidor(let codigo, let detalle):
            let extra = detalle.isEmpty ? "" : ": \(detalle)"
            return "El proveedor respondió con error HTTP \(codigo)\(extra)."
        }
    }
}

// MARK: - Servicio de IA (Online + Contexto + Offline)

@MainActor
final class IAService: ObservableObject {
    @Published var mensajes: [MensajeIA] = []
    @Published var cargando = false

    private static let maxMensajesGuardados = 80
    private static let maxMensajesContexto = 26

    init() {
        cargarHistorial()
    }

    func limpiarHistorial() {
        mensajes = []
        UserDefaults.standard.removeObject(forKey: ConfiguracionIA.kHistorial)
    }

    func enviar(texto: String, modo: ModoIA, almacen: Almacen) async {
        let limpio = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty, !cargando else { return }

        let historialPrevio = Array(mensajes.filter { !$0.esError }.suffix(Self.maxMensajesContexto))
        let pregunta = MensajeIA(esUsuario: true, texto: limpio, modo: modo)
        mensajes.append(pregunta)
        guardarHistorial()

        cargando = true
        defer { cargando = false }

        switch modo {
        case .offline:
            let respuestaTexto = MotorIAOffline.responder(
                pregunta: limpio,
                historial: historialPrevio,
                almacen: almacen
            )
            let respuesta = MensajeIA(
                esUsuario: false,
                texto: respuestaTexto,
                modo: .offline,
                etiquetaModelo: "Local · NaturalLanguage"
            )
            mensajes.append(respuesta)
            guardarHistorial()

        case .online:
            let proveedor = ConfiguracionIA.proveedorActual
            let clave = ConfiguracionIA.clave(para: proveedor)
            let modelo = ConfiguracionIA.modeloEfectivo(para: proveedor)
            let endpoint = ConfiguracionIA.endpoint(para: proveedor)
            let contexto = ConfiguracionIA.incluirContexto
                ? ContextoAgendaBuilder.resumen(almacen: almacen)
                : nil

            do {
                let (textoRespuesta, modeloUsado) = try await Self.consultarOnline(
                    proveedor: proveedor,
                    apiKey: clave,
                    modelo: modelo,
                    endpoint: endpoint,
                    historial: historialPrevio,
                    preguntaActual: limpio,
                    contextoAgenda: contexto
                )
                let etiqueta = "\(proveedor.nombre) · \(Self.nombreCortoModelo(modeloUsado))"
                mensajes.append(MensajeIA(
                    esUsuario: false,
                    texto: textoRespuesta,
                    modo: .online,
                    etiquetaModelo: etiqueta
                ))
                guardarHistorial()
            } catch {
                mensajes.append(MensajeIA(
                    esUsuario: false,
                    texto: error.localizedDescription,
                    modo: .online,
                    etiquetaModelo: proveedor.nombre,
                    esError: true
                ))
                guardarHistorial()
            }
        }
    }

    private func cargarHistorial() {
        guard let datos = UserDefaults.standard.data(forKey: ConfiguracionIA.kHistorial),
              let lista = try? JSONDecoder().decode([MensajeIA].self, from: datos) else {
            return
        }
        mensajes = lista
    }

    private func guardarHistorial() {
        let recorte = Array(mensajes.suffix(Self.maxMensajesGuardados))
        if let datos = try? JSONEncoder().encode(recorte) {
            UserDefaults.standard.set(datos, forKey: ConfiguracionIA.kHistorial)
        }
    }

    private static func nombreCortoModelo(_ id: String) -> String {
        let sinSufijo = id.replacingOccurrences(of: ":free", with: "")
        if let ultimaBarra = sinSufijo.lastIndex(of: "/") {
            return String(sinSufijo[sinSufijo.index(after: ultimaBarra)...])
        }
        return sinSufijo
    }

    // MARK: - Prueba de conexión para Ajustes

    static func probarConexion(
        proveedor: ProveedorIA,
        apiKey: String,
        modelo: String,
        endpointPersonalizado: String
    ) async -> Result<String, ErrorIA> {
        let clave = ConfiguracionIA.limpiarClave(apiKey)
        guard !clave.isEmpty else {
            return .failure(.claveFaltante(proveedor))
        }
        let endpoint = proveedor == .openai
            ? (endpointPersonalizado.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? proveedor.endpointPorDefecto
                : endpointPersonalizado.trimmingCharacters(in: .whitespacesAndNewlines))
            : proveedor.endpointPorDefecto
        let modeloFinal = modelo == ProveedorIA.idPersonalizado
            ? proveedor.modeloPorDefecto
            : modelo

        do {
            let (_, usado) = try await consultarOnline(
                proveedor: proveedor,
                apiKey: clave,
                modelo: modeloFinal,
                endpoint: endpoint,
                historial: [],
                preguntaActual: "Responde únicamente con: OK",
                contextoAgenda: nil,
                timeout: 25
            )
            return .success("Conexión verificada correctamente con \(proveedor.nombre) (\(nombreCortoModelo(usado))).")
        } catch let err as ErrorIA {
            return .failure(err)
        } catch {
            return .failure(.respuestaInvalida(error.localizedDescription))
        }
    }

    // MARK: - Cliente HTTP unificado (async/await + URLSession)

    private static func promptSistema(contextoAgenda: String?) -> String {
        var base = """
        Eres el asistente de IA personal del usuario, integrado en la app Agenda (iOS).
        Puedes conversar libremente y con total naturalidad sobre cualquier tema (ciencia, programación, escritura, ideas, consejos, traducciones, dudas cotidianas, etc.), manteniendo siempre la coherencia y memoria de todo el hilo de la conversación.
        Responde en español claro, cercano y útil.
        Además, tienes acceso al contexto real de la agenda del usuario: úsalo con precisión cuando pregunte por su día, eventos, tareas, dinero, gimnasio, nutrición o ciclo. Si un dato de su agenda no aparece o está vacío, indícalo con sinceridad sin inventar cifras ni eventos.
        """
        if let contexto = contextoAgenda, !contexto.isEmpty {
            base += "\n\n--- CONTEXTO ACTUAL DE LA AGENDA DEL USUARIO ---\n\(contexto)"
        }
        return base
    }

    private static func consultarOnline(
        proveedor: ProveedorIA,
        apiKey: String,
        modelo: String,
        endpoint: String,
        historial: [MensajeIA],
        preguntaActual: String,
        contextoAgenda: String?,
        timeout: TimeInterval = 45
    ) async throws -> (texto: String, modeloUsado: String) {
        let clave = ConfiguracionIA.limpiarClave(apiKey)
        guard !clave.isEmpty else {
            throw ErrorIA.claveFaltante(proveedor)
        }

        if proveedor == .gemini {
            return try await consultarGemini(
                apiKey: clave,
                modeloPreferido: modelo,
                historial: historial,
                preguntaActual: preguntaActual,
                contextoAgenda: contextoAgenda,
                timeout: timeout
            )
        }

        return try await consultarOpenAICompatible(
            proveedor: proveedor,
            endpoint: endpoint,
            apiKey: clave,
            modelo: modelo,
            historial: historial,
            preguntaActual: preguntaActual,
            contextoAgenda: contextoAgenda,
            timeout: timeout
        )
    }

    private static func consultarOpenAICompatible(
        proveedor: ProveedorIA,
        endpoint: String,
        apiKey: String,
        modelo: String,
        historial: [MensajeIA],
        preguntaActual: String,
        contextoAgenda: String?,
        timeout: TimeInterval
    ) async throws -> (texto: String, modeloUsado: String) {
        guard let url = URL(string: endpoint), url.scheme?.hasPrefix("http") == true else {
            throw ErrorIA.urlInvalida
        }

        var mensajesPayload: [[String: String]] = [
            ["role": "system", "content": promptSistema(contextoAgenda: contextoAgenda)]
        ]
        for msg in historial {
            mensajesPayload.append([
                "role": msg.esUsuario ? "user" : "assistant",
                "content": msg.texto
            ])
        }
        mensajesPayload.append(["role": "user", "content": preguntaActual])

        let payload: [String: Any] = [
            "model": modelo,
            "messages": mensajesPayload,
            "temperature": 0.6
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = timeout
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        if proveedor == .openRouter {
            req.setValue("https://agenda.local", forHTTPHeaderField: "HTTP-Referer")
            req.setValue("Agenda Liquid Glass", forHTTPHeaderField: "X-Title")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (datos, codigo) = try await ejecutarPeticion(req)
        if !(200..<300).contains(codigo) {
            throw mapearErrorHTTP(codigo: codigo, datos: datos)
        }

        guard let json = try? JSONSerialization.jsonObject(with: datos) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let primero = choices.first,
              let message = primero["message"] as? [String: Any] else {
            throw ErrorIA.respuestaInvalida("formato JSON inesperado")
        }

        let texto = extraerContenidoOpenAI(message["content"])
        guard !texto.isEmpty else {
            throw ErrorIA.respuestaInvalida("respuesta vacía")
        }

        let modeloUsado = (json["model"] as? String) ?? modelo
        return (texto, modeloUsado)
    }

    private static func extraerContenidoOpenAI(_ valor: Any?) -> String {
        if let str = valor as? String {
            return str.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let partes = valor as? [[String: Any]] {
            let unido = partes.compactMap { $0["text"] as? String }.joined()
            return unido.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return ""
    }

    private static func consultarGemini(
        apiKey: String,
        modeloPreferido: String,
        historial: [MensajeIA],
        preguntaActual: String,
        contextoAgenda: String?,
        timeout: TimeInterval
    ) async throws -> (texto: String, modeloUsado: String) {
        let candidatos: [String]
        if modeloPreferido == "auto" || modeloPreferido.isEmpty {
            candidatos = [
                "gemini-3.8-flash",
                "gemini-3.6-flash",
                "gemini-3.5-flash-lite",
                "gemini-2.5-flash",
                "gemini-2.5-flash-lite"
            ]
        } else {
            candidatos = [modeloPreferido]
        }

        var contents: [[String: Any]] = []
        for msg in historial {
            contents.append([
                "role": msg.esUsuario ? "user" : "model",
                "parts": [["text": msg.texto]]
            ])
        }
        contents.append([
            "role": "user",
            "parts": [["text": preguntaActual]]
        ])

        let payload: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": promptSistema(contextoAgenda: contextoAgenda)]]
            ],
            "contents": contents,
            "generationConfig": [
                "temperature": 0.6
            ]
        ]
        let cuerpo = try JSONSerialization.data(withJSONObject: payload)

        var ultimoError: ErrorIA?
        for modelo in candidatos {
            let urlStr = "\(ProveedorIA.gemini.endpointPorDefecto)/models/\(modelo):generateContent"
            guard let url = URL(string: urlStr) else { throw ErrorIA.urlInvalida }

            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = timeout
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
            req.httpBody = cuerpo

            let (datos, codigo) = try await ejecutarPeticion(req)
            if (200..<300).contains(codigo) {
                if let texto = extraerTextoGemini(datos) {
                    return (texto, modelo)
                }
                throw ErrorIA.respuestaInvalida("sin texto en la respuesta")
            }

            let err = mapearErrorHTTP(codigo: codigo, datos: datos)
            if case .claveInvalida = err { throw err }
            ultimoError = err
            // Si hay más candidatos (modo automático) y el modelo falló por 404/429, probamos el siguiente.
            if codigo != 404 && codigo != 429 && codigo != 503 {
                throw err
            }
        }

        throw ultimoError ?? ErrorIA.respuestaInvalida("ningún modelo de Gemini respondió")
    }

    private static func extraerTextoGemini(_ datos: Data) -> String? {
        guard let raiz = try? JSONSerialization.jsonObject(with: datos) as? [String: Any],
              let candidatos = raiz["candidates"] as? [[String: Any]],
              let contenido = candidatos.first?["content"] as? [String: Any],
              let partes = contenido["parts"] as? [[String: Any]] else {
            return nil
        }
        var acumulado = ""
        for parte in partes {
            if (parte["thought"] as? Bool) == true { continue }
            if let t = parte["text"] as? String { acumulado += t }
        }
        let limpio = acumulado.trimmingCharacters(in: .whitespacesAndNewlines)
        return limpio.isEmpty ? nil : limpio
    }

    private static func ejecutarPeticion(_ request: URLRequest) async throws -> (Data, Int) {
        do {
            let (datos, respuesta) = try await URLSession.shared.data(for: request)
            let codigo = (respuesta as? HTTPURLResponse)?.statusCode ?? 0
            return (datos, codigo)
        } catch let urlErr as URLError {
            switch urlErr.code {
            case .notConnectedToInternet, .networkConnectionLost, .timedOut,
                 .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed:
                throw ErrorIA.sinConexion
            default:
                throw ErrorIA.respuestaInvalida(urlErr.localizedDescription)
            }
        } catch {
            throw ErrorIA.respuestaInvalida(error.localizedDescription)
        }
    }

    private static func mapearErrorHTTP(codigo: Int, datos: Data) -> ErrorIA {
        var mensaje = ""
        if let json = try? JSONSerialization.jsonObject(with: datos) as? [String: Any] {
            if let err = json["error"] as? [String: Any] {
                mensaje = (err["message"] as? String) ?? ""
            } else if let msg = json["message"] as? String {
                mensaje = msg
            }
        }
        let minMsg = mensaje.lowercased()
        if codigo == 401 || codigo == 403
            || minMsg.contains("api key not valid")
            || minMsg.contains("api_key_invalid")
            || minMsg.contains("invalid api key")
            || minMsg.contains("unauthorized") {
            return .claveInvalida(mensaje.isEmpty ? "HTTP \(codigo)" : mensaje)
        }
        if codigo == 429 || minMsg.contains("rate limit") || minMsg.contains("quota") {
            return .limiteUso(mensaje.isEmpty ? "HTTP 429" : mensaje)
        }
        return .servidor(codigo, mensaje)
    }
}

// MARK: - Constructor de Contexto Real de la Agenda

enum ContextoAgendaBuilder {
    @MainActor
    static func resumen(almacen: Almacen) -> String {
        let ahora = Date()
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: ahora)
        var lineas: [String] = []

        lineas.append("Fecha y hora actual: \(Fmt.diaLargo.string(from: ahora).primeraMayuscula), \(Fmt.hora.string(from: ahora)).")

        // Eventos hoy
        let eventosHoy = almacen.eventosDelDia(hoy)
        if eventosHoy.isEmpty {
            lineas.append("Eventos de hoy: ninguno.")
        } else {
            lineas.append("Eventos de hoy (\(eventosHoy.count)):")
            for e in eventosHoy {
                let horario = e.todoElDia
                    ? "Todo el día"
                    : "\(Fmt.hora.string(from: e.horaInicio(en: hoy)))–\(Fmt.hora.string(from: e.horaFin(en: hoy)))"
                let notas = e.notas.isEmpty ? "" : " | Notas: \(e.notas)"
                lineas.append("- [\(horario)] \(e.titulo.isEmpty ? "Sin título" : e.titulo) (\(e.categoria.nombre))\(notas)")
            }
        }

        // Próximos eventos (7 días)
        let proximos = almacen.proximosEventos(dias: 7, limite: 12)
        if !proximos.isEmpty {
            lineas.append("Próximos eventos (7 días):")
            for o in proximos {
                let diaTxt = Fmt.diaCorto.string(from: o.dia)
                let horaTxt = o.evento.todoElDia ? "todo el día" : Fmt.hora.string(from: o.evento.horaInicio(en: o.dia))
                lineas.append("- \(diaTxt) \(horaTxt): \(o.evento.titulo.isEmpty ? "Sin título" : o.evento.titulo) (\(o.evento.categoria.nombre))")
            }
        }

        // Tareas
        let vencidas = almacen.tareasVencidas()
        let pendientes = almacen.tareas.filter { !$0.hecha }.sorted(by: ordenarPorFecha)
        let hechasCount = almacen.tareas.filter { $0.hecha }.count
        lineas.append("Tareas: \(pendientes.count) pendientes (\(vencidas.count) vencidas), \(hechasCount) completadas.")
        for t in pendientes.prefix(20) {
            let fechaTxt = t.etiquetaFecha ?? "Sin fecha"
            let vencidaTag = t.estaVencida(ahora: ahora) ? " [VENCIDA]" : ""
            let sub = t.subtareas.isEmpty
                ? ""
                : " [subtareas \(t.subtareas.filter { $0.hecha }.count)/\(t.subtareas.count)]"
            lineas.append("- \(t.titulo.isEmpty ? "Sin título" : t.titulo) | \(fechaTxt) | Prioridad: \(t.prioridad.nombre) | \(t.categoria.nombre)\(vencidaTag)\(sub)")
        }

        // Gimnasio
        let diaSemana = cal.component(.weekday, from: ahora)
        if let rutinaHoy = almacen.rutina(para: diaSemana) {
            if rutinaHoy.descanso {
                lineas.append("Gimnasio hoy (\(DiasSemana.nombre(diaSemana))): día de descanso.")
            } else {
                let ejs = rutinaHoy.ejercicios.map { "\($0.nombre) (\($0.resumen))" }.joined(separator: ", ")
                lineas.append("Gimnasio hoy (\(DiasSemana.nombre(diaSemana))): \(rutinaHoy.nombre.isEmpty ? "Entreno" : rutinaHoy.nombre) (~ \(rutinaHoy.minutosEstimados) min). Ejercicios: \(ejs).")
            }
        }
        let entrenosSemana = almacen.entrenosDeLaSemana()
        lineas.append("Entrenos completados esta semana: \(entrenosSemana.count).")

        // Dinero
        let sim = almacen.ajustesDinero.moneda.simbolo
        let resumenMes = almacen.resumenPeriodoDinero(.mes, referencia: hoy)
        lineas.append("Dinero - Saldo total: \(Fmt.moneda(almacen.saldoTotalDinero, simbolo: sim)). Mes actual: ingresos \(Fmt.moneda(resumenMes.ingresos, simbolo: sim)), gastos \(Fmt.moneda(resumenMes.gastos, simbolo: sim)), balance \(Fmt.moneda(resumenMes.neto, simbolo: sim, conSigno: true)).")
        let carterasTxt = almacen.carteras.filter { !$0.archivada }.map {
            "\($0.nombre): \(Fmt.moneda(almacen.saldoCartera($0), simbolo: sim))"
        }.joined(separator: " | ")
        if !carterasTxt.isEmpty {
            lineas.append("Carteras: \(carterasTxt)")
        }
        if !almacen.presupuestosDinero.isEmpty {
            let presTxt = almacen.presupuestosDinero.map { p in
                let gastado = almacen.gastadoEnPresupuesto(p, referencia: hoy)
                return "\(p.nombre): \(Fmt.moneda(gastado, simbolo: sim)) / \(Fmt.moneda(p.limite, simbolo: sim)) (\(p.periodo.nombre))"
            }.joined(separator: " | ")
            lineas.append("Presupuestos: \(presTxt)")
        }
        let ultimosMovs = almacen.movimientosDinero.sorted { $0.fecha > $1.fecha }.prefix(10)
        if !ultimosMovs.isEmpty {
            lineas.append("Últimos movimientos de dinero:")
            for m in ultimosMovs {
                let cat = almacen.categoriaDinero(por: m.categoriaId).nombre
                let signo = m.tipo == .gasto ? "-" : (m.tipo == .ingreso ? "+" : "↔")
                lineas.append("- \(Fmt.diaCorto.string(from: m.fecha)): \(m.titulo.isEmpty ? cat : m.titulo) \(signo)\(Fmt.moneda(m.importe, simbolo: sim)) (\(cat))")
            }
        }

        // Nutrición
        let nutriHoy = almacen.totalesNutricion(en: hoy)
        let obj = almacen.ajustesNutricion
        let comidasHoy = almacen.comidasDelDia(hoy)
        lineas.append("Nutrición hoy: \(Int(nutriHoy.calorias.rounded()))/\(Int(obj.caloriasObjetivo)) kcal, Prot \(Fmt.numero(nutriHoy.proteinas))/\(Int(obj.proteinasObjetivoG)) g, Carbs \(Fmt.numero(nutriHoy.carbohidratos))/\(Int(obj.carbohidratosObjetivoG)) g, Grasas \(Fmt.numero(nutriHoy.grasas))/\(Int(obj.grasasObjetivoG)) g. Comidas hoy: \(comidasHoy.count).")
        for c in comidasHoy {
            lineas.append("- \(c.tipo.nombre): \(c.nombre) (\(Int(c.nutrientes.calorias.rounded())) kcal, \(Fmt.numero(c.nutrientes.proteinas)) g prot)")
        }

        // Ciclo (solo si no está bloqueado por Face ID)
        if !almacen.ajustesCiclo.bloquear || almacen.cicloDesbloqueado {
            let motor = almacen.motorCiclo
            if motor.hayDatos {
                var partesCiclo: [String] = ["Ciclo medio \(motor.cicloMedio) días"]
                if let prox = motor.proximaRegla {
                    partesCiclo.append("próxima regla prevista \(Fmt.diaCorto.string(from: prox))")
                }
                if let ov = motor.proximaOvulacion {
                    partesCiclo.append("ovulación prevista \(Fmt.diaCorto.string(from: ov))")
                }
                lineas.append("Ciclo: \(partesCiclo.joined(separator: ", ")).")
            }
        }

        return lineas.joined(separator: "\n")
    }
}

// MARK: - Motor IA Offline 100% Local (Apple NaturalLanguage + Datos de Almacen)

enum MotorIAOffline {

    private enum Intencion {
        case saludo
        case agradecimiento
        case ayuda
        case resumen
        case agenda
        case tareas
        case dinero
        case gimnasio
        case nutricion
        case ciclo
        case conversacionLibre
    }

    private enum RangoTiempo: Equatable {
        case hoy
        case manana
        case ayer
        case semana
        case mes
        case diaSemana(Int)
        case general
    }

    private struct AnalisisConsulta {
        let textoOriginal: String
        let textoNormalizado: String
        let tokensNormalizados: [String]
        let lemas: [String]
        let palabrasClave: [String]
        let intencion: Intencion
        let rango: RangoTiempo
        let sentimiento: Double
    }

    private static let palabrasVacias: Set<String> = [
        "el", "la", "los", "las", "un", "una", "unos", "unas", "de", "del", "al", "a",
        "en", "con", "por", "para", "sin", "sobre", "entre", "y", "o", "u", "e", "que",
        "cual", "cuales", "como", "cuando", "donde", "cuanto", "cuanta", "cuantos", "cuantas",
        "me", "mi", "mis", "te", "tu", "tus", "se", "su", "sus", "lo", "le", "les",
        "ser", "estar", "tener", "haber", "hacer", "ir", "poder", "querer", "ver", "dar",
        "hoy", "manana", "ayer", "semana", "mes", "dia", "dias", "este", "esta", "estos",
        "todo", "toda", "todos", "todas", "muy", "mas", "menos", "algo", "nada", "hay",
        "dime", "muestra", "resumen", "puedes", "favor", "porfa", "hola", "buenos", "buenas"
    ]

    @MainActor
    static func responder(pregunta: String, historial: [MensajeIA] = [], almacen: Almacen) -> String {
        let analisis = analizar(pregunta)
        var intencionFinal = analisis.intencion

        // Memoria de hilo: si es un seguimiento breve ("¿y mañana?", "¿y esta semana?", "cuéntame más"),
        // heredamos la intención reciente de la conversación.
        if intencionFinal == .conversacionLibre,
           esSeguimientoDeHilo(analisis),
           let intencionPrevia = inferirIntencionReciente(en: historial) {
            intencionFinal = intencionPrevia
        }

        switch intencionFinal {
        case .saludo:
            return respuestaSaludo(almacen: almacen, historial: historial)
        case .agradecimiento:
            return respuestaAgradecimiento(historial: historial)
        case .ayuda:
            return respuestaAyuda()
        case .resumen:
            return respuestaResumen(almacen: almacen, rango: analisis.rango)
        case .agenda:
            return respuestaAgenda(almacen: almacen, rango: analisis.rango, palabras: analisis.palabrasClave)
        case .tareas:
            return respuestaTareas(almacen: almacen, rango: analisis.rango, palabras: analisis.palabrasClave)
        case .dinero:
            return respuestaDinero(almacen: almacen, rango: analisis.rango, palabras: analisis.palabrasClave)
        case .gimnasio:
            return respuestaGimnasio(almacen: almacen, rango: analisis.rango, palabras: analisis.palabrasClave)
        case .nutricion:
            return respuestaNutricion(almacen: almacen, rango: analisis.rango, palabras: analisis.palabrasClave)
        case .ciclo:
            return respuestaCiclo(almacen: almacen)
        case .conversacionLibre:
            return respuestaConversacionAbierta(analisis: analisis, historial: historial, almacen: almacen)
        }
    }

    private static func esSeguimientoDeHilo(_ analisis: AnalisisConsulta) -> Bool {
        if analisis.rango != .general && analisis.palabrasClave.count <= 2 {
            return true
        }
        let frasesSeguimiento = [
            "y ", "mas", "detalla", "profundiza", "amplia", "continua", "sigue",
            "otro", "otra", "tambien", "entonces", "cual", "cuales", "cuanto", "como"
        ]
        if analisis.tokensNormalizados.count <= 5 {
            return frasesSeguimiento.contains { analisis.textoNormalizado.hasPrefix($0) || analisis.tokensNormalizados.contains($0) }
        }
        return false
    }

    private static func inferirIntencionReciente(en historial: [MensajeIA]) -> Intencion? {
        for msg in historial.reversed() where msg.esUsuario {
            let prev = analizar(msg.texto)
            switch prev.intencion {
            case .agenda, .tareas, .dinero, .gimnasio, .nutricion, .ciclo, .resumen:
                return prev.intencion
            case .saludo, .agradecimiento, .ayuda, .conversacionLibre:
                continue
            }
        }
        return nil
    }

    // MARK: - Análisis lingüístico con NaturalLanguage (NLTagger + NLEmbedding opcional)

    private static func analizar(_ texto: String) -> AnalisisConsulta {
        let plegado = normalizar(texto)
        guard !texto.isEmpty else {
            return AnalisisConsulta(
                textoOriginal: texto,
                textoNormalizado: plegado,
                tokensNormalizados: [],
                lemas: [],
                palabrasClave: [],
                intencion: .conversacionLibre,
                rango: .general,
                sentimiento: 0.0
            )
        }
        var lemas: [String] = []
        var tokens: [String] = []
        var palabrasClave: [String] = []

        let tagger = NLTagger(tagSchemes: [.lemma, .lexicalClass, .sentimentScore])
        tagger.string = texto
        tagger.setLanguage(.spanish, range: texto.startIndex..<texto.endIndex)

        let (sentTag, _) = tagger.tag(at: texto.startIndex, unit: .paragraph, scheme: .sentimentScore)
        let sentimiento = Double(sentTag?.rawValue ?? "") ?? 0.0

        let opciones: NLTagger.Options = [.omitWhitespace, .omitPunctuation, .omitOther]
        tagger.enumerateTags(in: texto.startIndex..<texto.endIndex, unit: .word, scheme: .lemma, options: opciones) { tag, rango in
            let bruto = String(texto[rango])
            let tokenNorm = normalizar(bruto)
            guard !tokenNorm.isEmpty else { return true }
            tokens.append(tokenNorm)

            let lemaNorm = normalizar(tag?.rawValue ?? tokenNorm)
            lemas.append(lemaNorm)

            let (clase, _) = tagger.tag(at: rango.lowerBound, unit: .word, scheme: .lexicalClass)
            let esContenido = clase == .noun || clase == .verb || clase == .adjective || clase == .number || clase == .otherWord
            if !palabrasVacias.contains(tokenNorm) && !palabrasVacias.contains(lemaNorm) && (esContenido || tokenNorm.count >= 3) {
                if !palabrasClave.contains(tokenNorm) { palabrasClave.append(tokenNorm) }
                if lemaNorm != tokenNorm && !palabrasClave.contains(lemaNorm) { palabrasClave.append(lemaNorm) }
            }
            return true
        }

        let conjunto = Set(tokens + lemas)
        let rango = detectarRango(en: plegado, conjunto: conjunto)
        let intencion = detectarIntencion(textoNormalizado: plegado, conjunto: conjunto, palabras: palabrasClave)

        return AnalisisConsulta(
            textoOriginal: texto,
            textoNormalizado: plegado,
            tokensNormalizados: tokens,
            lemas: lemas,
            palabrasClave: palabrasClave,
            intencion: intencion,
            rango: rango,
            sentimiento: sentimiento
        )
    }

    private static func normalizar(_ texto: String) -> String {
        texto
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func detectarRango(en texto: String, conjunto: Set<String>) -> RangoTiempo {
        if conjunto.contains("manana") || texto.contains("manana") { return .manana }
        if conjunto.contains("ayer") { return .ayer }
        if conjunto.contains("semana") || texto.contains("proximos dias") { return .semana }
        if conjunto.contains("mes") { return .mes }
        if conjunto.contains("hoy") { return .hoy }

        let mapaDias: [(String, Int)] = [
            ("domingo", 1), ("lunes", 2), ("martes", 3), ("miercoles", 4),
            ("jueves", 5), ("viernes", 6), ("sabado", 7)
        ]
        for (nombre, num) in mapaDias where conjunto.contains(nombre) {
            return .diaSemana(num)
        }
        return .general
    }

    private static func detectarIntencion(
        textoNormalizado: String,
        conjunto: Set<String>,
        palabras: [String]
    ) -> Intencion {
        if conjunto.intersection(["ayuda", "funcionar", "haces", "capacidad", "comando"]).isEmpty == false
            || textoNormalizado.contains("que puedes hacer")
            || textoNormalizado.contains("como funciona") {
            return .ayuda
        }

        let agradecimientos: Set<String> = ["gracias", "muchas", "perfecto", "genial", "vale", "ok", "entendido", "adios", "chao"]
        if !conjunto.intersection(["gracias", "adios", "chao"]).isEmpty && conjunto.count <= 6 {
            return .agradecimiento
        }
        if !conjunto.intersection(agradecimientos).isEmpty && conjunto.count <= 2 {
            return .agradecimiento
        }

        let saludos: Set<String> = ["hola", "hey", "buenas"]
        if !conjunto.intersection(saludos).isEmpty && conjunto.count <= 4 {
            return .saludo
        }

        let semResumen: Set<String> = ["resumen", "resumir", "briefing", "organizar", "plan", "panorama", "agenda"]
        if textoNormalizado.contains("que tengo") || textoNormalizado.contains("mi dia") || !conjunto.intersection(["resumen", "resumir", "briefing", "organizar", "plan", "panorama"]).isEmpty {
            return .resumen
        }

        let tablas: [(Intencion, Set<String>)] = [
            (.dinero, ["dinero", "gasto", "gastar", "ingreso", "ingresar", "saldo", "cartera", "banco", "efectivo", "presupuesto", "balance", "pago", "pagar", "costar", "precio", "euro", "euros", "nomina", "compra", "supermercado", "movimiento", "movimientos", "ahorro", "ahorros"]),
            (.tareas, ["tarea", "tareas", "pendiente", "pendientes", "hacer", "vencida", "vencidas", "vencido", "completada", "completadas", "subtarea", "prioridad", "recordatorio", "lista"]),
            (.agenda, ["evento", "eventos", "calendario", "agenda", "reunion", "reuniones", "cita", "citas", "horario", "libre", "ocupado", "programado", "clase", "cena"]),
            (.gimnasio, ["gimnasio", "gym", "entreno", "entrenar", "entrenamiento", "rutina", "ejercicio", "ejercicios", "serie", "series", "repeticion", "repeticiones", "pesa", "pesas", "musculo", "descanso"]),
            (.nutricion, ["nutricion", "comida", "comidas", "comer", "caloria", "calorias", "kcal", "proteina", "proteinas", "carbohidrato", "carbohidratos", "grasa", "grasas", "fibra", "desayuno", "almuerzo", "cena", "merienda", "vitamina", "macro", "macros", "alimento", "alimentos"]),
            (.ciclo, ["ciclo", "regla", "periodo", "ovulacion", "fertil", "fertilidad", "sintoma", "sintomas", "menstruacion"])
        ]

        var mejor: (Intencion, Double) = (.conversacionLibre, 0)
        let embedding = NLEmbedding.wordEmbedding(for: .spanish)

        for (intent, vocabulario) in tablas {
            var score = Double(conjunto.intersection(vocabulario).count) * 2.0
            for palabra in palabras where !vocabulario.contains(palabra) {
                for clave in vocabulario {
                    if palabra.contains(clave) || clave.contains(palabra) {
                        score += 1.0
                        break
                    }
                    if let emb = embedding {
                        let dist = emb.distance(between: palabra, and: clave)
                        if dist < 0.75 {
                            score += (1.0 - dist) * 0.8
                            break
                        }
                    }
                }
            }
            if score > mejor.1 {
                mejor = (intent, score)
            }
        }

        if mejor.1 >= 1.5 {
            return mejor.0
        }

        if !conjunto.intersection(semResumen).isEmpty {
            return .resumen
        }

        return .conversacionLibre
    }

    // MARK: - Generadores de respuestas con datos reales y conversación abierta

    @MainActor
    private static func respuestaSaludo(almacen: Almacen, historial: [MensajeIA]) -> String {
        let cal = Calendar.app
        let hora = cal.component(.hour, from: Date())
        let saludo = (6..<13).contains(hora) ? "¡Buenos días!" : ((13..<21).contains(hora) ? "¡Buenas tardes!" : "¡Buenas noches!")
        let hoy = cal.startOfDay(for: Date())
        let ev = almacen.eventosDelDia(hoy).count
        let tar = almacen.tareasDelDia(hoy).filter { !$0.hecha }.count
        let continuacion = historial.isEmpty ? "" : " Seguimos con la conversación cuando quieras."
        return """
        \(saludo) Aquí estoy, funcionando en local sin necesidad de cobertura.\(continuacion)

        Por cierto, hoy tienes \(plural(ev, "evento", "eventos")) y \(plural(tar, "tarea pendiente", "tareas pendientes")). Puedes charlar conmigo de cualquier tema o preguntarme por tu agenda, gastos, entreno o nutrición.
        """
    }

    private static func respuestaAgradecimiento(historial: [MensajeIA]) -> String {
        if let ultimo = historial.last(where: { $0.esUsuario }) {
            let previo = ultimo.texto.prefix(48)
            return "¡De nada! Si quieres seguir profundizando sobre «\(previo)\(ultimo.texto.count > 48 ? "…" : "")» o hablar de cualquier otra cosa, aquí me tienes."
        }
        return "¡De nada! Aquí sigo para lo que necesites."
    }

    private static func respuestaAyuda() -> String {
        """
        Puedes escribirme con total libertad sobre cualquier tema:

        • **Conversación abierta**: ideas, planificación, redacción, consejos o charlar manteniendo el hilo de mensajes anteriores.
        • **Tus datos reales** (100% offline): resumen del día, eventos de cualquier fecha, tareas pendientes o vencidas, saldos y gastos, rutina de gimnasio, comidas o catálogo nutricional USDA.

        En modo **Sin cobertura** proceso todo en tu iPhone con Apple `NaturalLanguage`. Cuando tengas conexión y quieras un modelo generativo completo en la nube, puedes alternar a **Online** en el selector superior.
        """
    }

    @MainActor
    private static func respuestaResumen(almacen: Almacen, rango: RangoTiempo) -> String {
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: Date())
        let diaObjetivo: Date
        let etiquetaDia: String
        switch rango {
        case .manana:
            diaObjetivo = cal.date(byAdding: .day, value: 1, to: hoy) ?? hoy
            etiquetaDia = "Mañana (\(Fmt.diaCorto.string(from: diaObjetivo)))"
        case .ayer:
            diaObjetivo = cal.date(byAdding: .day, value: -1, to: hoy) ?? hoy
            etiquetaDia = "Ayer (\(Fmt.diaCorto.string(from: diaObjetivo)))"
        case .diaSemana(let wd):
            diaObjetivo = proximoDiaSemana(wd, desde: hoy)
            etiquetaDia = Fmt.diaLargo.string(from: diaObjetivo).primeraMayuscula
        default:
            diaObjetivo = hoy
            etiquetaDia = "Hoy (\(Fmt.diaLargo.string(from: hoy).primeraMayuscula))"
        }

        let eventos = almacen.eventosDelDia(diaObjetivo)
        let tareasDia = almacen.tareasDelDia(diaObjetivo)
        let pendientesDia = tareasDia.filter { !$0.hecha }
        let vencidas = almacen.tareasVencidas()
        let wdObjetivo = cal.component(.weekday, from: diaObjetivo)
        let rutina = almacen.rutina(para: wdObjetivo)
        let sim = almacen.ajustesDinero.moneda.simbolo
        let resMes = almacen.resumenPeriodoDinero(.mes, referencia: hoy)
        let nutri = almacen.totalesNutricion(en: diaObjetivo)

        var partes: [String] = ["Resumen para **\(etiquetaDia)**:"]

        if eventos.isEmpty {
            partes.append("\n📅 **Agenda**: Día libre, sin eventos.")
        } else {
            partes.append("\n📅 **Agenda (\(eventos.count))**:")
            for e in eventos {
                let h = e.todoElDia ? "Todo el día" : "\(Fmt.hora.string(from: e.horaInicio(en: diaObjetivo)))–\(Fmt.hora.string(from: e.horaFin(en: diaObjetivo)))"
                partes.append("• \(h) · \(e.titulo.isEmpty ? "Sin título" : e.titulo)")
            }
        }

        if pendientesDia.isEmpty && vencidas.isEmpty {
            partes.append("\n✅ **Tareas**: Todo al día.")
        } else {
            partes.append("\n✅ **Tareas**: \(pendientesDia.count) pendientes para este día" + (vencidas.isEmpty ? "." : " (y \(vencidas.count) vencidas en total)."))
            for t in pendientesDia.prefix(5) {
                partes.append("• [\(t.prioridad.nombre)] \(t.titulo.isEmpty ? "Sin título" : t.titulo)")
            }
        }

        if let r = rutina {
            if r.descanso {
                partes.append("\n🏋️ **Gimnasio**: Día de descanso.")
            } else if !r.ejercicios.isEmpty {
                partes.append("\n🏋️ **Gimnasio**: \(r.nombre.isEmpty ? "Rutina" : r.nombre) (\(plural(r.ejercicios.count, "ejercicio", "ejercicios")), ~\(r.minutosEstimados) min).")
            }
        }

        if cal.isDateInToday(diaObjetivo) {
            partes.append("\n🥗 **Nutrición hoy**: \(Int(nutri.calorias.rounded()))/\(Int(almacen.ajustesNutricion.caloriasObjetivo)) kcal · \(Fmt.numero(nutri.proteinas))/\(Int(almacen.ajustesNutricion.proteinasObjetivoG)) g prot.")
        }

        let textoDinero = almacen.ajustesDinero.ocultarSaldos
            ? "Saldos ocultos (actívalos en Dinero si quieres verlos)."
            : "Saldo \(Fmt.moneda(almacen.saldoTotalDinero, simbolo: sim)) · Gastos del mes \(Fmt.moneda(resMes.gastos, simbolo: sim))."
        partes.append("\n💶 **Dinero**: \(textoDinero)")

        return partes.joined(separator: "\n")
    }

    @MainActor
    private static func respuestaAgenda(almacen: Almacen, rango: RangoTiempo, palabras: [String]) -> String {
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: Date())

        switch rango {
        case .semana:
            var lista: [String] = []
            for d in 0..<7 {
                guard let fecha = cal.date(byAdding: .day, value: d, to: hoy) else { continue }
                for e in almacen.eventosDelDia(fecha) {
                    let h = e.todoElDia ? "Todo el día" : Fmt.hora.string(from: e.horaInicio(en: fecha))
                    lista.append("• \(Fmt.diaCorto.string(from: fecha)) \(h): \(e.titulo.isEmpty ? "Sin título" : e.titulo) (\(e.categoria.nombre))")
                }
            }
            if lista.isEmpty {
                return "No tienes eventos programados para los próximos 7 días."
            }
            return "Eventos de los próximos 7 días:\n" + lista.joined(separator: "\n")

        case .manana, .ayer, .diaSemana:
            let dia: Date
            switch rango {
            case .manana: dia = cal.date(byAdding: .day, value: 1, to: hoy) ?? hoy
            case .ayer: dia = cal.date(byAdding: .day, value: -1, to: hoy) ?? hoy
            case .diaSemana(let wd): dia = proximoDiaSemana(wd, desde: hoy)
            default: dia = hoy
            }
            let evs = almacen.eventosDelDia(dia)
            if evs.isEmpty {
                return "No tienes ningún evento para \(Fmt.diaRelativo(dia).lowercased())."
            }
            let lineas = evs.map { e in
                let h = e.todoElDia ? "Todo el día" : "\(Fmt.hora.string(from: e.horaInicio(en: dia)))–\(Fmt.hora.string(from: e.horaFin(en: dia)))"
                return "• \(h) · \(e.titulo.isEmpty ? "Sin título" : e.titulo) (\(e.categoria.nombre))"
            }
            return "Agenda de \(Fmt.diaRelativo(dia)):\n" + lineas.joined(separator: "\n")

        default:
            let filtrados = palabras.filter { !["evento", "eventos", "agenda", "calendario", "cita", "citas", "reunion", "reuniones"].contains($0) }
            if !filtrados.isEmpty {
                let coincidencias = almacen.eventos.filter { e in
                    let haystack = normalizar("\(e.titulo) \(e.notas) \(e.categoria.nombre)")
                    return filtrados.contains { haystack.contains($0) }
                }
                if !coincidencias.isEmpty {
                    let lineas = coincidencias.prefix(8).map { e in
                        "• \(Fmt.diaCorto.string(from: e.inicio)) \(Fmt.hora.string(from: e.inicio)) · \(e.titulo)"
                    }
                    return "Eventos encontrados:\n" + lineas.joined(separator: "\n")
                }
            }

            let evHoy = almacen.eventosDelDia(hoy)
            let prox = almacen.proximosEventos(dias: 7, limite: 5)
            var out: [String] = []
            if evHoy.isEmpty {
                out.append("Hoy no tienes eventos.")
            } else {
                out.append("Hoy (\(evHoy.count)):")
                for e in evHoy {
                    let h = e.todoElDia ? "Todo el día" : "\(Fmt.hora.string(from: e.horaInicio(en: hoy)))–\(Fmt.hora.string(from: e.horaFin(en: hoy)))"
                    out.append("• \(h) · \(e.titulo.isEmpty ? "Sin título" : e.titulo)")
                }
            }
            if !prox.isEmpty {
                out.append("\nPróximos días:")
                for o in prox {
                    let h = o.evento.todoElDia ? "todo el día" : Fmt.hora.string(from: o.evento.horaInicio(en: o.dia))
                    out.append("• \(Fmt.diaCorto.string(from: o.dia)) \(h) · \(o.evento.titulo)")
                }
            }
            return out.joined(separator: "\n")
        }
    }

    @MainActor
    private static func respuestaTareas(almacen: Almacen, rango: RangoTiempo, palabras: [String]) -> String {
        let ahora = Date()
        let cal = Calendar.app
        let pendientes = almacen.tareas.filter { !$0.hecha }.sorted(by: ordenarPorFecha)
        let vencidas = almacen.tareasVencidas()

        let filtroPalabras = palabras.filter {
            !["tarea", "tareas", "pendiente", "pendientes", "hacer", "lista", "prioridad"].contains($0)
        }
        if !filtroPalabras.isEmpty && !filtroPalabras.contains("vencida") && !filtroPalabras.contains("vencidas") {
            let coincidencias = pendientes.filter { t in
                let hay = normalizar("\(t.titulo) \(t.notas) \(t.categoria.nombre)")
                return filtroPalabras.contains { hay.contains($0) }
            }
            if !coincidencias.isEmpty {
                let lineas = coincidencias.prefix(10).map { t in
                    "• [\(t.prioridad.nombre)] \(t.titulo) · \(t.etiquetaFecha ?? "Sin fecha")"
                }
                return "Tareas pendientes relacionadas:\n" + lineas.joined(separator: "\n")
            }
        }

        if palabras.contains("vencida") || palabras.contains("vencidas") {
            if vencidas.isEmpty { return "No tienes ninguna tarea vencida. ¡Buen trabajo!" }
            let lineas = vencidas.map { "• \($0.titulo) (\($0.etiquetaFecha ?? "vencida"))" }
            return "Tienes \(plural(vencidas.count, "tarea vencida", "tareas vencidas")):\n" + lineas.joined(separator: "\n")
        }

        if case .hoy = rango {
            let deHoy = almacen.tareasDelDia(cal.startOfDay(for: ahora)).filter { !$0.hecha }
            if deHoy.isEmpty { return "No tienes tareas pendientes con fecha de hoy." }
            return "Tareas para hoy (\(deHoy.count)):\n" + deHoy.map { "• [\($0.prioridad.nombre)] \($0.titulo)" }.joined(separator: "\n")
        }

        if case .manana = rango {
            let manana = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: ahora)) ?? ahora
            let deManana = almacen.tareasDelDia(manana).filter { !$0.hecha }
            if deManana.isEmpty { return "No tienes tareas pendientes para mañana." }
            return "Tareas para mañana (\(deManana.count)):\n" + deManana.map { "• [\($0.prioridad.nombre)] \($0.titulo)" }.joined(separator: "\n")
        }

        if pendientes.isEmpty {
            let hechas = almacen.tareas.filter { $0.hecha }.count
            return "No tienes tareas pendientes ahora mismo (\(hechas) completadas)."
        }

        var out = ["Tienes **\(plural(pendientes.count, "tarea pendiente", "tareas pendientes"))**" + (vencidas.isEmpty ? ":" : " (\(vencidas.count) vencidas):")]
        for t in pendientes.prefix(10) {
            let marca = t.estaVencida(ahora: ahora) ? "⚠️ " : ""
            out.append("• \(marca)[\(t.prioridad.nombre)] \(t.titulo.isEmpty ? "Sin título" : t.titulo) · \(t.etiquetaFecha ?? "Sin fecha")")
        }
        if pendientes.count > 10 {
            out.append("… y \(pendientes.count - 10) más en la pestaña Tareas.")
        }
        return out.joined(separator: "\n")
    }

    @MainActor
    private static func respuestaDinero(almacen: Almacen, rango: RangoTiempo, palabras: [String]) -> String {
        if almacen.ajustesDinero.ocultarSaldos {
            return "Tienes activado «Ocultar saldos» en la pestaña Dinero (icono del ojo). Desactívalo un momento si quieres que consulte y muestre tus importes."
        }

        let sim = almacen.ajustesDinero.moneda.simbolo
        let hoy = Date()

        // Búsqueda de gastos/movimientos por concepto o categoría
        let ignorar: Set<String> = ["dinero", "gasto", "gastar", "ingreso", "ingresar", "saldo", "cartera", "balance", "movimiento", "movimientos", "presupuesto", "euro", "euros", "mes", "semana"]
        let terminos = palabras.filter { !ignorar.contains($0) }
        if !terminos.isEmpty {
            let encontrados = almacen.movimientosDinero.filter { m in
                let cat = almacen.categoriaDinero(por: m.categoriaId).nombre
                let hay = normalizar("\(m.titulo) \(m.notas) \(m.subcategoria) \(cat)")
                return terminos.contains { hay.contains($0) }
            }
            if !encontrados.isEmpty {
                let totalGasto = encontrados.filter { $0.tipo == .gasto }.reduce(0.0) { $0 + $1.importe }
                let totalIngreso = encontrados.filter { $0.tipo == .ingreso }.reduce(0.0) { $0 + $1.importe }
                var out = ["Movimientos relacionados (\(encontrados.count)):"]
                if totalGasto > 0 { out.append("Total gastado: **\(Fmt.moneda(totalGasto, simbolo: sim))**") }
                if totalIngreso > 0 { out.append("Total ingresado: **\(Fmt.moneda(totalIngreso, simbolo: sim))**") }
                for m in encontrados.prefix(8) {
                    let signo = m.tipo == .gasto ? "−" : "+"
                    out.append("• \(Fmt.diaCorto.string(from: m.fecha)): \(m.titulo) (\(signo)\(Fmt.moneda(m.importe, simbolo: sim)))")
                }
                return out.joined(separator: "\n")
            }
        }

        let periodo: PeriodoDinero
        let etiquetaPeriodo: String
        switch rango {
        case .semana:
            periodo = .semana
            etiquetaPeriodo = "esta semana"
        default:
            periodo = .mes
            etiquetaPeriodo = "este mes"
        }

        let resumen = almacen.resumenPeriodoDinero(periodo, referencia: hoy)
        var out: [String] = [
            "💶 **Saldo total**: \(Fmt.moneda(almacen.saldoTotalDinero, simbolo: sim))",
            "**Resumen de \(etiquetaPeriodo)**:",
            "• Ingresos: \(Fmt.moneda(resumen.ingresos, simbolo: sim))",
            "• Gastos: \(Fmt.moneda(resumen.gastos, simbolo: sim))",
            "• Balance: \(Fmt.moneda(resumen.neto, simbolo: sim, conSigno: true))"
        ]

        let activas = almacen.carteras.filter { !$0.archivada }
        if !activas.isEmpty {
            out.append("\n**Carteras**:")
            for c in activas {
                out.append("• \(c.nombre): \(Fmt.moneda(almacen.saldoCartera(c), simbolo: sim))")
            }
        }

        if !almacen.presupuestosDinero.isEmpty {
            out.append("\n**Presupuestos**:")
            for p in almacen.presupuestosDinero {
                let gastado = almacen.gastadoEnPresupuesto(p, referencia: hoy)
                let pct = p.limite > 0 ? Int(((gastado / p.limite) * 100).rounded()) : 0
                out.append("• \(p.nombre): \(Fmt.moneda(gastado, simbolo: sim)) de \(Fmt.moneda(p.limite, simbolo: sim)) (\(pct)%)")
            }
        }

        return out.joined(separator: "\n")
    }

    @MainActor
    private static func respuestaGimnasio(almacen: Almacen, rango: RangoTiempo, palabras: [String]) -> String {
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: Date())
        let wd: Int
        switch rango {
        case .manana:
            let d = cal.date(byAdding: .day, value: 1, to: hoy) ?? hoy
            wd = cal.component(.weekday, from: d)
        case .diaSemana(let num):
            wd = num
        default:
            wd = cal.component(.weekday, from: hoy)
        }

        var out: [String] = []
        if let r = almacen.rutina(para: wd) {
            if r.descanso {
                out.append("🏋️ El **\(DiasSemana.nombre(wd))** tienes marcado **día de descanso**.")
            } else if r.ejercicios.isEmpty {
                out.append("🏋️ La rutina del **\(DiasSemana.nombre(wd))** (\(r.nombre)) aún no tiene ejercicios.")
            } else {
                out.append("🏋️ **\(DiasSemana.nombre(wd)) — \(r.nombre.isEmpty ? "Entreno" : r.nombre)** (~\(r.minutosEstimados) min):")
                for ej in r.ejercicios {
                    out.append("• \(ej.nombre): \(ej.resumen)")
                }
            }
        } else {
            out.append("No tienes ninguna rutina configurada para el **\(DiasSemana.nombre(wd))**.")
        }

        let semana = almacen.entrenosDeLaSemana()
        out.append("\nEntrenos registrados esta semana: \(semana.count).")
        return out.joined(separator: "\n")
    }

    @MainActor
    private static func respuestaNutricion(almacen: Almacen, rango: RangoTiempo, palabras: [String]) -> String {
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: Date())
        let obj = almacen.ajustesNutricion

        // Si pregunta por un alimento concreto del catálogo USDA offline
        let ignorar: Set<String> = ["nutricion", "comida", "comidas", "comer", "caloria", "calorias", "kcal", "proteina", "proteinas", "carbohidrato", "carbohidratos", "grasa", "grasas", "macro", "macros", "hoy", "ayer", "cuanto", "tiene", "tienen", "llevo"]
        let terminosAlimento = palabras.filter { !ignorar.contains($0) }
        if !terminosAlimento.isEmpty && !palabras.contains("llevo") && !palabras.contains("hoy") {
            let encontrados = NutricionDB.alimentos.filter { item in
                let hay = normalizar(([item.nombre, item.estadoCoccion] + item.sinonimos).joined(separator: " "))
                return terminosAlimento.contains { hay.contains($0) }
            }
            if !encontrados.isEmpty {
                var out = ["Valores del catálogo USDA integrado (por 100 g):"]
                for a in encontrados.prefix(4) {
                    let v = a.por100g
                    out.append("• **\(a.nombre)** (\(a.estadoCoccion)): \(Int(v.calorias.rounded())) kcal · Prot \(Fmt.numero(v.proteinas)) g · Carbs \(Fmt.numero(v.carbohidratos)) g · Grasas \(Fmt.numero(v.grasas)) g")
                }
                return out.joined(separator: "\n")
            }
        }

        let dia: Date = (rango == .ayer) ? (cal.date(byAdding: .day, value: -1, to: hoy) ?? hoy) : hoy
        let comidas = almacen.comidasDelDia(dia)
        let tot = almacen.totalesNutricion(en: dia)
        let restanteKcal = max(0, obj.caloriasObjetivo - tot.calorias)
        let restanteProt = max(0, obj.proteinasObjetivoG - tot.proteinas)

        var out: [String] = [
            "🥗 **Nutrición (\(Fmt.diaRelativo(dia)))**:",
            "• Calorías: **\(Int(tot.calorias.rounded()))** / \(Int(obj.caloriasObjetivo)) kcal (restan \(Int(restanteKcal.rounded())) kcal)",
            "• Proteínas: **\(Fmt.numero(tot.proteinas))** / \(Int(obj.proteinasObjetivoG)) g (restan \(Fmt.numero(restanteProt)) g)",
            "• Carbohidratos: \(Fmt.numero(tot.carbohidratos)) / \(Int(obj.carbohidratosObjetivoG)) g",
            "• Grasas: \(Fmt.numero(tot.grasas)) / \(Int(obj.grasasObjetivoG)) g"
        ]

        if comidas.isEmpty {
            out.append("\nNo hay comidas registradas \(Fmt.diaRelativo(dia).lowercased()).")
        } else {
            out.append("\n**Comidas registradas (\(comidas.count))**:")
            for c in comidas {
                out.append("• \(c.tipo.nombre): \(c.nombre) (\(Int(c.nutrientes.calorias.rounded())) kcal)")
            }
        }
        return out.joined(separator: "\n")
    }

    @MainActor
    private static func respuestaCiclo(almacen: Almacen) -> String {
        if almacen.ajustesCiclo.bloquear && !almacen.cicloDesbloqueado {
            return "Tus datos de Ciclo están protegidos con Face ID / código. Desbloquéalos primero en la pestaña **Ciclo** si deseas consultarlos."
        }
        let motor = almacen.motorCiclo
        guard motor.hayDatos else {
            return "Aún no tienes periodos registrados en la pestaña **Ciclo**."
        }
        var partes = ["🩸 **Resumen de tu ciclo** (media de \(motor.cicloMedio) días):"]
        if let prox = motor.proximaRegla {
            if let dias = motor.diasHastaRegla {
                partes.append("• Próxima regla prevista: \(Fmt.diaCorto.string(from: prox)) (en \(plural(dias, "día", "días")))")
            } else {
                partes.append("• Próxima regla prevista: \(Fmt.diaCorto.string(from: prox))")
            }
        }
        if let ov = motor.proximaOvulacion {
            partes.append("• Ovulación estimada: \(Fmt.diaCorto.string(from: ov))")
        }
        return partes.joined(separator: "\n")
    }

    @MainActor
    private static func respuestaConversacionAbierta(
        analisis: AnalisisConsulta,
        historial: [MensajeIA],
        almacen: Almacen
    ) -> String {
        let palabras = analisis.palabrasClave
        var hallazgos: [String] = []

        if !palabras.isEmpty {
            let eventosMatch = almacen.eventos.filter { e in
                let hay = normalizar("\(e.titulo) \(e.notas) \(e.categoria.nombre)")
                return palabras.contains { hay.contains($0) }
            }
            for e in eventosMatch.prefix(4) {
                hallazgos.append("📅 Evento: \(e.titulo) (\(Fmt.diaCorto.string(from: e.inicio)) \(Fmt.hora.string(from: e.inicio)))")
            }

            let tareasMatch = almacen.tareas.filter { t in
                let hay = normalizar("\(t.titulo) \(t.notas) \(t.categoria.nombre)")
                return palabras.contains { hay.contains($0) }
            }
            for t in tareasMatch.prefix(4) {
                let estado = t.hecha ? "Hecha" : "Pendiente"
                hallazgos.append("✅ Tarea (\(estado)): \(t.titulo)")
            }

            if !almacen.ajustesDinero.ocultarSaldos {
                let sim = almacen.ajustesDinero.moneda.simbolo
                let movsMatch = almacen.movimientosDinero.filter { m in
                    let cat = almacen.categoriaDinero(por: m.categoriaId).nombre
                    let hay = normalizar("\(m.titulo) \(m.notas) \(m.subcategoria) \(cat)")
                    return palabras.contains { hay.contains($0) }
                }
                for m in movsMatch.prefix(4) {
                    hallazgos.append("💶 Movimiento: \(m.titulo) (\(Fmt.moneda(m.importe, simbolo: sim)) · \(Fmt.diaCorto.string(from: m.fecha)))")
                }
            }

            let alimentosMatch = NutricionDB.alimentos.filter { a in
                let hay = normalizar(([a.nombre, a.estadoCoccion] + a.sinonimos).joined(separator: " "))
                return palabras.contains { hay.contains($0) }
            }
            for a in alimentosMatch.prefix(3) {
                hallazgos.append("🥗 Alimento (100 g): \(a.nombre) — \(Int(a.por100g.calorias.rounded())) kcal, \(Fmt.numero(a.por100g.proteinas)) g prot")
            }
        }

        if !hallazgos.isEmpty {
            return "Encontré esto relacionado en tus datos locales:\n\n" + hallazgos.joined(separator: "\n")
        }

        // Respuesta conversacional abierta apoyada en el hilo previo, análisis de sentimiento y contexto local.
        let conjunto = Set(analisis.tokensNormalizados + analisis.lemas)
        let contextoPrevio = historial.last(where: { $0.esUsuario })?.texto
        let notaHilo = contextoPrevio.map { prev -> String in
            let recorte = prev.count > 55 ? "\(prev.prefix(55))…" : prev
            return "Sobre lo que veníamos hablando («\(recorte)») y tu mensaje actual: "
        } ?? ""

        if !conjunto.intersection(["consejo", "recomendar", "recomendacion", "idea", "ideas", "proponer", "sugerir", "sugerencia", "mejorar", "productivo", "productividad", "tiempo"]).isEmpty {
            let hoy = Calendar.app.startOfDay(for: Date())
            let pendientes = almacen.tareas.filter { !$0.hecha }.sorted(by: ordenarPorFecha)
            let nutri = almacen.totalesNutricion(en: hoy)
            let restaProt = max(0, almacen.ajustesNutricion.proteinasObjetivoG - nutri.proteinas)
            var consejos: [String] = ["\(notaHilo)Aquí tienes algunas ideas prácticas basadas en tu momento actual:"]
            if let top = pendientes.first {
                consejos.append("• **Prioridad inmediata**: empieza cerrando «\(top.titulo)» para quitarte peso mental hoy.")
            }
            if almacen.eventosDelDia(hoy).isEmpty {
                consejos.append("• **Tiempo disponible**: tienes el calendario despejado hoy; es buen momento para un bloque de trabajo profundo de 45 minutos.")
            }
            if restaProt > 20 {
                consejos.append("• **Nutrición**: aún te faltan unos \(Fmt.numero(restaProt)) g de proteína hoy; puedes incluir pollo, huevo, atún o yogur griego.")
            }
            consejos.append("\nSi quieres seguir dándole vueltas al tema o prefieres una respuesta generativa extensa sobre cualquier área, puedes cambiar a modo **Online** arriba.")
            return consejos.joined(separator: "\n")
        }

        if analisis.sentimiento <= -0.35 || !conjunto.intersection(["cansado", "cansada", "estres", "estresado", "agobiado", "triste", "mal", "dificil", "liado"]).isEmpty {
            return """
            \(notaHilo)Te entiendo, a veces se acumula todo. Si te ayuda a despejar la mente, podemos ir paso a paso: elige una sola cosa pequeña para resolver ahora y deja el resto aparcado para luego.

            Si quieres, cuéntame qué te preocupa o dime «resumen de hoy» para ver qué puedes aplazar sin problema.
            """
        }

        if analisis.sentimiento >= 0.45 || !conjunto.intersection(["feliz", "contento", "contenta", "motivado", "genial", "bien", "alegre"]).isEmpty {
            return "\(notaHilo)¡Me alegra leer eso! Aprovecha ese buen ritmo. Cuéntame en qué estás pensando o qué te apetece hacer hoy y lo vamos viendo juntos."
        }

        let resumenTema = palabras.isEmpty ? "eso" : "«\(palabras.prefix(4).joined(separator: " "))»"
        return """
        \(notaHilo)Tomo nota sobre \(resumenTema). Como ahora mismo estoy en modo **Sin cobertura** (100% local en tu iPhone sin modelo generativo en la nube), no tengo acceso a internet ni a conocimiento enciclopédico externo para desarrollarlo a fondo.

        Aun así puedo seguir el hilo contigo, ayudarte a cruzar ideas con tus datos reales (agenda, tareas, finanzas, entreno o nutrición) o, cuando tengas conexión, puedes pulsar **Online** arriba para que un modelo LLM continúe exactamente esta misma conversación con todo tu historial.
        """
    }

    private static func proximoDiaSemana(_ weekdayObjetivo: Int, desde base: Date) -> Date {
        let cal = Calendar.app
        let actual = cal.component(.weekday, from: base)
        let delta = (weekdayObjetivo - actual + 7) % 7
        return cal.date(byAdding: .day, value: delta, to: base) ?? base
    }
}
