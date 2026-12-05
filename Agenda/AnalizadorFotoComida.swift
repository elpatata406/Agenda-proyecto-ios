import SwiftUI
import UIKit
import Vision
import AVFoundation

// MARK: - Resultado unificado de análisis fotográfico

struct ResultadoAnalisisFoto {
    var nombrePlato: String
    var referenciaDetectada: String
    var notasGenerales: String
    var origen: OrigenAnalisisComida
    var ingredientes: [IngredienteComida]
}

enum ErrorAnalisisComida: LocalizedError {
    case imagenInvalida
    case claveFaltante
    case claveInvalida(String)
    case sinModelo(String)
    case cupoAgotado
    case red(String)
    case respuestaInvalida(String)

    var errorDescription: String? {
        switch self {
        case .imagenInvalida:
            return "No se pudo procesar la imagen seleccionada."
        case .claveFaltante:
            return "No hay clave API de Gemini configurada."
        case .claveInvalida(let msg):
            return "Google no acepta esta clave (\(msg)). Copia la clave completa desde aistudio.google.com/apikey y pégala sin espacios."
        case .sinModelo(let msg):
            return "Ningún modelo gratuito de Gemini respondió con tu clave (\(msg)). Prueba de nuevo en unos minutos."
        case .cupoAgotado:
            return "Has alcanzado el límite gratuito de Gemini por ahora. Espera unos minutos (o hasta mañana) y vuelve a intentarlo."
        case .red(let msg):
            return "Error de conexión: \(msg)"
        case .respuestaInvalida(let msg):
            return "No se pudo interpretar la respuesta del análisis: \(msg)"
        }
    }
}

// MARK: - Modelos de Gemini con capa gratuita y soporte de imágenes

struct OpcionModeloGemini: Identifiable {
    let id: String
    let nombre: String
}

enum ModeloGemini {
    /// Valor guardado cuando la app elige sola el modelo.
    static let automatico = "auto"

    /// Último modelo que funcionó con la clave (para no probar de nuevo los que fallan).
    static let claveUltimoOk = "agenda.gemini.ultimoModeloOk"

    /// Modelos con capa gratuita que aceptan fotos, de más a menos preferido.
    /// Si uno no está disponible para tu cuenta (404), agotó su cupo (429) o Google lo retira,
    /// se prueba el siguiente automáticamente.
    static let gratuitos: [String] = [
        "gemini-3.8-flash",
        "gemini-3.6-flash",
        "gemini-3.5-flash-lite",
        "gemini-3.1-flash-lite"
    ]

    static let opciones: [OpcionModeloGemini] = [
        OpcionModeloGemini(id: automatico, nombre: "Automático (recomendado)"),
        OpcionModeloGemini(id: "gemini-3.8-flash", nombre: "Gemini 3.8 Flash (más preciso)"),
        OpcionModeloGemini(id: "gemini-3.6-flash", nombre: "Gemini 3.6 Flash"),
        OpcionModeloGemini(id: "gemini-3.5-flash-lite", nombre: "Gemini 3.5 Flash-Lite (más cupo gratis)"),
        OpcionModeloGemini(id: "gemini-3.1-flash-lite", nombre: "Gemini 3.1 Flash-Lite")
    ]

    /// Los ajustes antiguos guardaban gemini-2.5-*, que Google ya no ofrece a cuentas nuevas:
    /// cualquier valor que no esté en la lista pasa a "automático".
    static func normalizar(_ guardado: String?) -> String {
        let id = (guardado ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if id.isEmpty { return automatico }
        return opciones.contains(where: { $0.id == id }) ? id : automatico
    }

    static func nombreLegible(_ id: String) -> String {
        if id == automatico { return "modelo automático" }
        if let o = opciones.first(where: { $0.id == id }) { return o.nombre }
        return id
    }

    /// Nombre sin la aclaración entre paréntesis ("Gemini 3.8 Flash").
    static func nombreCorto(_ id: String) -> String {
        let completo = nombreLegible(id)
        if let r = completo.range(of: " (") {
            return String(completo[..<r.lowerBound])
        }
        return completo
    }

    /// Quita espacios, saltos de línea y comillas que se cuelan al copiar y pegar la clave.
    static func limpiarClave(_ texto: String) -> String {
        String(texto.filter { caracter in
            !caracter.isWhitespace && caracter != "\"" && caracter != "'" && caracter != "“" && caracter != "”"
        })
    }

    /// Orden en que se prueban los modelos.
    static func candidatos(preferido: String) -> [String] {
        var lista: [String] = []
        let elegido = normalizar(preferido)
        if elegido != automatico {
            lista.append(elegido)
        } else if let ok = UserDefaults.standard.string(forKey: claveUltimoOk), !ok.isEmpty {
            lista.append(ok)
        }
        for m in gratuitos where !lista.contains(m) {
            lista.append(m)
        }
        return lista
    }
}

// MARK: - Motor híbrido: IA Multimodal (Gemini Vision) + Apple Vision Offline + Open Food Facts

enum AnalizadorFotoComida {

    /// Punto de entrada principal: usa Gemini Vision si hay API Key y red; en caso contrario cae con elegancia a Apple Vision local + USDA.
    static func analizar(
        imagen: UIImage,
        referencia: ReferenciaFotoPlato,
        notaUsuario: String,
        ajustes: AjustesNutricion
    ) async -> ResultadoAnalisisFoto {
        let clave = ModeloGemini.limpiarClave(ajustes.claveGemini)
        if !clave.isEmpty {
            do {
                return try await analizarConGemini(
                    imagen: imagen,
                    referencia: referencia,
                    notaUsuario: notaUsuario,
                    apiKey: clave,
                    modelo: ajustes.modeloGemini
                )
            } catch {
                var offline = await analizarOfflineConVision(imagen: imagen, referencia: referencia, notaUsuario: notaUsuario)
                offline.notasGenerales = "No se pudo conectar con Gemini (\(error.localizedDescription)). Se usó el analizador local offline (Apple Vision + USDA)."
                return offline
            }
        }
        return await analizarOfflineConVision(imagen: imagen, referencia: referencia, notaUsuario: notaUsuario)
    }

    // MARK: - 1. Gemini Vision API (estimación volumétrica de gramos y micronutrientes USDA)

    static func analizarConGemini(
        imagen: UIImage,
        referencia: ReferenciaFotoPlato,
        notaUsuario: String,
        apiKey: String,
        modelo: String = ModeloGemini.automatico
    ) async throws -> ResultadoAnalisisFoto {
        let normalizada = AlmacenFotos.redimensionar(imagen, maxLado: 1536)
        guard let jpegData = normalizada.jpegData(compressionQuality: 0.86) else {
            throw ErrorAnalisisComida.imagenInvalida
        }

        let clavesCatalogo = NutricionDB.alimentos.map(\.clave).joined(separator: ", ")

        let prompt = """
        Eres un nutricionista clínico y experto en fotogrametría de alimentos. Analiza la foto de esta comida para calcular con la máxima precisión posible:
        1) Cada ingrediente o alimento visible por separado (incluyendo aceites de cocción, salsas, aderezos o guarniciones si se aprecian por brillo, fritura o mezcla).
        2) El peso neto comestible en GRAMOS de cada ingrediente mediante estimación geométrica y volumétrica:
           - Usa referencias visuales presentes en la imagen (diámetro del plato, cubiertos, manos, vasos, tupper) y la referencia indicada por el usuario: "\(referencia.nombre)".
           - Estima las dimensiones visibles aproximadas en cm (largo × ancho × grosor/altura) y multiplícalas por la densidad real del alimento cocinado (g/cm³, ej.: pechuga plancha ~1.05, arroz cocido ~0.78, pasta cocida ~0.65, ensalada hoja ~0.20, patata ~0.95, salmón ~1.02).
           - Descuenta partes no comestibles (huesos, cáscaras, piel de plátano o hueso de aguacate).
           - Distingue siempre alimento CRUDO frente a COCINADO (el arroz o pasta cocidos pesan ~2.5-3× más que en seco y tienen ~130 kcal/100g).
        3) Valores nutricionales reales POR CADA 100 g de porción comestible en ese estado de cocción, basados en USDA FoodData Central / BEDCA (incluyendo macronutrientes, fibra, azúcares, grasas saturadas, las 11 vitaminas A, C, D, E, K, B1, B2, B3, B6, B9, B12 y los 6 minerales Calcio, Hierro, Magnesio, Potasio, Zinc y Sodio).
        4) Si un alimento coincide con una de estas claves de nuestro catálogo USDA verificado, indícala exactamente en `claveCatalogo`:
           [\(clavesCatalogo)]

        Nota adicional del usuario: "\(notaUsuario.isEmpty ? "Ninguna" : notaUsuario)"

        Responde únicamente en español con el JSON del esquema solicitado.
        """

        let payload: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        [
                            "inline_data": [
                                "mime_type": "image/jpeg",
                                "data": jpegData.base64EncodedString()
                            ]
                        ]
                    ]
                ]
            ],
            "generationConfig": [
                "responseMimeType": "application/json",
                "responseSchema": esquemaRespuestaGemini()
            ]
        ]

        let cuerpo = try JSONSerialization.data(withJSONObject: payload)
        let (texto, modeloUsado) = try await ejecutarEnModelos(
            clave: ModeloGemini.limpiarClave(apiKey),
            preferido: modelo,
            cuerpo: cuerpo,
            timeout: 60
        )

        guard let jsonData = limpiarJSON(texto).data(using: .utf8) else {
            throw ErrorAnalisisComida.respuestaInvalida("Respuesta vacía")
        }
        let decoded: RespuestaGeminiComida
        do {
            decoded = try JSONDecoder().decode(RespuestaGeminiComida.self, from: jsonData)
        } catch {
            throw ErrorAnalisisComida.respuestaInvalida("formato inesperado; inténtalo de nuevo")
        }

        let ingredientes = decoded.alimentos.map { item -> IngredienteComida in
            let gramos = max(1, item.gramosEstimados)
            let gmin = max(1, min(gramos, item.gramosMin > 0 ? item.gramosMin : gramos * 0.85))
            let gmax = max(gramos, item.gramosMax > 0 ? item.gramosMax : gramos * 1.15)
            let conf = min(1, max(0.2, item.confianza))

            var perfil = ValoresNutricionales(
                calorias: max(0, item.nutrientesPor100g.calorias),
                proteinas: max(0, item.nutrientesPor100g.proteinas),
                carbohidratos: max(0, item.nutrientesPor100g.carbohidratos),
                azucares: max(0, item.nutrientesPor100g.azucares),
                fibra: max(0, item.nutrientesPor100g.fibra),
                grasas: max(0, item.nutrientesPor100g.grasas),
                grasasSaturadas: max(0, item.nutrientesPor100g.grasasSaturadas),
                vitaminaA: max(0, item.nutrientesPor100g.vitaminaA),
                vitaminaC: max(0, item.nutrientesPor100g.vitaminaC),
                vitaminaD: max(0, item.nutrientesPor100g.vitaminaD),
                vitaminaE: max(0, item.nutrientesPor100g.vitaminaE),
                vitaminaK: max(0, item.nutrientesPor100g.vitaminaK),
                vitaminaB1: max(0, item.nutrientesPor100g.vitaminaB1),
                vitaminaB2: max(0, item.nutrientesPor100g.vitaminaB2),
                vitaminaB3: max(0, item.nutrientesPor100g.vitaminaB3),
                vitaminaB6: max(0, item.nutrientesPor100g.vitaminaB6),
                vitaminaB9: max(0, item.nutrientesPor100g.vitaminaB9),
                vitaminaB12: max(0, item.nutrientesPor100g.vitaminaB12),
                calcio: max(0, item.nutrientesPor100g.calcio),
                hierro: max(0, item.nutrientesPor100g.hierro),
                magnesio: max(0, item.nutrientesPor100g.magnesio),
                potasio: max(0, item.nutrientesPor100g.potasio),
                zinc: max(0, item.nutrientesPor100g.zinc),
                sodio: max(0, item.nutrientesPor100g.sodio)
            ).normalizadoAtwater()

            var claveUsada = item.claveCatalogo
            // Cruce con base USDA real integrada si hay coincidencia fiable de clave o nombre + estado compatible.
            if let match = NutricionDB.buscarPorClaveONombre(clave: item.claveCatalogo, nombre: item.nombre) {
                claveUsada = match.clave
                let estadoCompat = NutricionDB.normalizar(match.estadoCoccion) == NutricionDB.normalizar(item.estadoCoccion)
                    || abs(match.por100g.calorias - perfil.calorias) < max(35, match.por100g.calorias * 0.25)
                if estadoCompat {
                    perfil = match.por100g
                } else {
                    perfil = completarMicronutrientesSiFaltan(base: perfil, referencia: match.por100g)
                }
            }

            return IngredienteComida(
                claveCatalogo: claveUsada,
                nombre: item.nombre,
                estadoCoccion: item.estadoCoccion,
                gramos: gramos.rounded(),
                gramosMin: gmin.rounded(),
                gramosMax: gmax.rounded(),
                confianza: conf,
                dimensionesCm: item.dimensionesCm,
                densidadGPorCm3: max(0.1, item.densidadGPorCm3),
                metodoCalculo: item.metodoCalculo,
                por100g: perfil
            )
        }

        return ResultadoAnalisisFoto(
            nombrePlato: decoded.nombrePlato.isEmpty ? "Comida analizada" : decoded.nombrePlato,
            referenciaDetectada: decoded.referenciaDetectada,
            notasGenerales: decoded.notasGenerales.isEmpty
                ? "Analizado con \(ModeloGemini.nombreCorto(modeloUsado))."
                : "\(decoded.notasGenerales) · \(ModeloGemini.nombreCorto(modeloUsado))",
            origen: .iaGemini,
            ingredientes: ingredientes
        )
    }

    static func probarClaveGemini(_ apiKey: String, modelo: String = ModeloGemini.automatico) async -> Result<String, Error> {
        let clave = ModeloGemini.limpiarClave(apiKey)
        guard !clave.isEmpty else {
            return .failure(ErrorAnalisisComida.claveFaltante)
        }
        let cuerpoPrueba: [String: Any] = ["contents": [["parts": [["text": "Responde solo OK."]]]]]
        guard let cuerpo = try? JSONSerialization.data(withJSONObject: cuerpoPrueba) else {
            return .failure(ErrorAnalisisComida.respuestaInvalida("No se pudo preparar la prueba"))
        }
        do {
            let (_, usado) = try await ejecutarEnModelos(clave: clave, preferido: modelo, cuerpo: cuerpo, timeout: 30)
            return .success("Conexión verificada correctamente con \(ModeloGemini.nombreCorto(usado)). Ya puedes analizar fotos gratis.")
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Llamadas a la API de Gemini (clave por cabecera, modelos alternativos)

    private struct RespuestaHTTP {
        let datos: Data
        let codigo: Int
    }

    private static let baseGemini = "https://generativelanguage.googleapis.com/v1beta"

    private static func peticionGemini(
        url: URL,
        metodo: String,
        clave: String,
        cuerpo: Data?,
        timeout: TimeInterval
    ) async throws -> RespuestaHTTP {
        var req = URLRequest(url: url)
        req.httpMethod = metodo
        req.setValue(clave, forHTTPHeaderField: "x-goog-api-key")
        if let cuerpo = cuerpo {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = cuerpo
        }
        req.timeoutInterval = timeout
        do {
            let (datos, resp) = try await URLSession.shared.data(for: req)
            let codigo = (resp as? HTTPURLResponse)?.statusCode ?? 0
            return RespuestaHTTP(datos: datos, codigo: codigo)
        } catch {
            throw ErrorAnalisisComida.red(error.localizedDescription)
        }
    }

    private static func mensajeDeError(_ datos: Data) -> (mensaje: String, estado: String) {
        guard let raiz = try? JSONSerialization.jsonObject(with: datos) as? [String: Any],
              let err = raiz["error"] as? [String: Any] else {
            return ("", "")
        }
        return ((err["message"] as? String) ?? "", (err["status"] as? String) ?? "")
    }

    private static func esClaveInvalida(codigo: Int, mensaje: String) -> Bool {
        if mensaje.contains("api key not valid") || mensaje.contains("api_key_invalid")
            || mensaje.contains("api key expired") || mensaje.contains("leaked") {
            return true
        }
        if codigo == 401 { return true }
        if codigo == 403 { return !mensaje.contains("model") }
        return false
    }

    private static func extraerTexto(_ datos: Data) -> String? {
        guard let raiz = try? JSONSerialization.jsonObject(with: datos) as? [String: Any],
              let candidatos = raiz["candidates"] as? [[String: Any]],
              let contenido = candidatos.first?["content"] as? [String: Any],
              let partes = contenido["parts"] as? [[String: Any]] else {
            return nil
        }
        var texto = ""
        for parte in partes {
            if (parte["thought"] as? Bool) == true { continue }
            if let t = parte["text"] as? String { texto += t }
        }
        return texto.isEmpty ? nil : texto
    }

    private static func motivoSinTexto(_ datos: Data) -> String {
        guard let raiz = try? JSONSerialization.jsonObject(with: datos) as? [String: Any] else {
            return "respuesta vacía"
        }
        if let fb = raiz["promptFeedback"] as? [String: Any], let r = fb["blockReason"] as? String {
            return "bloqueada por seguridad (\(r))"
        }
        if let c = (raiz["candidates"] as? [[String: Any]])?.first, let f = c["finishReason"] as? String {
            return "respuesta sin contenido (\(f))"
        }
        return "respuesta vacía"
    }

    private static func limpiarJSON(_ texto: String) -> String {
        var s = texto.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("```") {
            s = s.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "")
            s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return s
    }

    /// Prueba los modelos gratuitos por orden hasta que uno responda.
    /// - 400/401/403 de clave: se detiene y avisa de que la clave no vale.
    /// - 404 (modelo retirado o sin acceso), 429 (cupo agotado) o 5xx (saturado): pasa al siguiente.
    /// - Si todos fallan, consulta la lista de modelos de tu cuenta y prueba los Flash más recientes.
    private static func ejecutarEnModelos(
        clave: String,
        preferido: String,
        cuerpo: Data,
        timeout: TimeInterval
    ) async throws -> (texto: String, modelo: String) {
        var cola = ModeloGemini.candidatos(preferido: preferido)
        var intentados: [String] = []
        var yaDescubiertos = false
        var cupos = 0
        var ultimoDetalle = "sin respuesta"
        var indice = 0

        while indice < cola.count {
            let modelo = cola[indice]
            indice += 1
            intentados.append(modelo)

            guard let url = URL(string: "\(baseGemini)/models/\(modelo):generateContent") else { continue }
            let resp = try await peticionGemini(url: url, metodo: "POST", clave: clave, cuerpo: cuerpo, timeout: timeout)

            if (200...299).contains(resp.codigo) {
                if let texto = extraerTexto(resp.datos) {
                    UserDefaults.standard.set(modelo, forKey: ModeloGemini.claveUltimoOk)
                    return (texto, modelo)
                }
                ultimoDetalle = "\(modelo): \(motivoSinTexto(resp.datos))"
            } else {
                let (mensaje, _) = mensajeDeError(resp.datos)
                if esClaveInvalida(codigo: resp.codigo, mensaje: mensaje.lowercased()) {
                    throw ErrorAnalisisComida.claveInvalida(mensaje.isEmpty ? "HTTP \(resp.codigo)" : mensaje)
                }
                if resp.codigo == 429 { cupos += 1 }
                ultimoDetalle = "\(modelo): HTTP \(resp.codigo)" + (mensaje.isEmpty ? "" : " · \(mensaje)")
            }

            if indice >= cola.count && !yaDescubiertos {
                yaDescubiertos = true
                let nuevos = await descubrirModelos(clave: clave, excluyendo: intentados)
                cola.append(contentsOf: nuevos)
            }
        }

        if cupos > 0 && cupos == intentados.count {
            throw ErrorAnalisisComida.cupoAgotado
        }
        throw ErrorAnalisisComida.sinModelo(ultimoDetalle)
    }

    /// Versiones estables tipo gemini-3.5-flash o gemini-3.1-flash-lite (sin sufijos preview, live, tts...).
    private static func versionFlash(_ id: String) -> (mayor: Int, menor: Int, lite: Bool)? {
        let partes = id.split(separator: "-").map { String($0) }
        guard partes.count >= 3, partes[0] == "gemini", partes[2] == "flash" else { return nil }
        if partes.count == 4 && partes[3] != "lite" { return nil }
        if partes.count > 4 { return nil }
        let numeros = partes[1].split(separator: ".").compactMap { Int($0) }
        guard let mayor = numeros.first else { return nil }
        let menor = numeros.count > 1 ? numeros[1] : 0
        return (mayor, menor, partes.count == 4)
    }

    /// Consulta los modelos que Google ofrece a tu clave y devuelve los Flash más recientes.
    private static func descubrirModelos(clave: String, excluyendo: [String]) async -> [String] {
        guard let url = URL(string: "\(baseGemini)/models?pageSize=200") else { return [] }
        guard let resp = try? await peticionGemini(url: url, metodo: "GET", clave: clave, cuerpo: nil, timeout: 20),
              (200...299).contains(resp.codigo),
              let raiz = try? JSONSerialization.jsonObject(with: resp.datos) as? [String: Any],
              let modelos = raiz["models"] as? [[String: Any]] else {
            return []
        }

        var encontrados: [(id: String, mayor: Int, menor: Int, lite: Bool)] = []
        for m in modelos {
            guard let nombre = m["name"] as? String else { continue }
            let metodos = (m["supportedGenerationMethods"] as? [String]) ?? []
            guard metodos.contains("generateContent") else { continue }
            let id = nombre.replacingOccurrences(of: "models/", with: "")
            guard let v = versionFlash(id), v.mayor >= 3, !excluyendo.contains(id) else { continue }
            encontrados.append((id: id, mayor: v.mayor, menor: v.menor, lite: v.lite))
        }
        encontrados.sort { a, b in
            if a.mayor != b.mayor { return a.mayor > b.mayor }
            if a.menor != b.menor { return a.menor > b.menor }
            return !a.lite && b.lite
        }
        return Array(encontrados.prefix(3).map { $0.id })
    }

    private static func completarMicronutrientesSiFaltan(base: ValoresNutricionales, referencia: ValoresNutricionales) -> ValoresNutricionales {
        var r = base
        if r.vitaminaA == 0 { r.vitaminaA = referencia.vitaminaA }
        if r.vitaminaC == 0 { r.vitaminaC = referencia.vitaminaC }
        if r.vitaminaD == 0 { r.vitaminaD = referencia.vitaminaD }
        if r.vitaminaE == 0 { r.vitaminaE = referencia.vitaminaE }
        if r.vitaminaK == 0 { r.vitaminaK = referencia.vitaminaK }
        if r.vitaminaB1 == 0 { r.vitaminaB1 = referencia.vitaminaB1 }
        if r.vitaminaB2 == 0 { r.vitaminaB2 = referencia.vitaminaB2 }
        if r.vitaminaB3 == 0 { r.vitaminaB3 = referencia.vitaminaB3 }
        if r.vitaminaB6 == 0 { r.vitaminaB6 = referencia.vitaminaB6 }
        if r.vitaminaB9 == 0 { r.vitaminaB9 = referencia.vitaminaB9 }
        if r.vitaminaB12 == 0 { r.vitaminaB12 = referencia.vitaminaB12 }
        if r.calcio == 0 { r.calcio = referencia.calcio }
        if r.hierro == 0 { r.hierro = referencia.hierro }
        if r.magnesio == 0 { r.magnesio = referencia.magnesio }
        if r.potasio == 0 { r.potasio = referencia.potasio }
        if r.zinc == 0 { r.zinc = referencia.zinc }
        if r.sodio == 0 { r.sodio = referencia.sodio }
        return r
    }

    // MARK: - 2. Analizador local offline (Apple Vision + Saliency + USDA)

    static func analizarOfflineConVision(
        imagen: UIImage,
        referencia: ReferenciaFotoPlato,
        notaUsuario: String
    ) async -> ResultadoAnalisisFoto {
        await Task.detached(priority: .userInitiated) {
            guard let cgImage = imagen.cgImage else {
                return ResultadoAnalisisFoto(
                    nombrePlato: "Comida nueva",
                    referenciaDetectada: referencia.nombre,
                    notasGenerales: "Añade los alimentos del catálogo USDA para calcular calorías, proteínas y vitaminas.",
                    origen: .visionOffline,
                    ingredientes: []
                )
            }

            let orientacion = CGImagePropertyOrientation(imagen.imageOrientation)
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientacion, options: [:])
            let clasificador = VNClassifyImageRequest()
            let saliencia = VNGenerateAttentionBasedSaliencyImageRequest()
            try? handler.perform([clasificador, saliencia])

            // Estimación visual de ocupación del plato mediante mapa de atención de Apple Vision
            var areaSaliente: Double = 0.35
            if let obs = saliencia.results?.first,
               let cajas = obs.salientObjects, !cajas.isEmpty {
                let sumaAreas = cajas.reduce(0.0) { $0 + Double($1.boundingBox.width * $1.boundingBox.height) }
                areaSaliente = min(0.85, max(0.10, sumaAreas))
            }

            let factorArea: Double
            if areaSaliente < 0.24 {
                factorArea = 0.78
            } else if areaSaliente < 0.45 {
                factorArea = 1.0
            } else {
                factorArea = 1.28
            }
            let escala = factorArea * referencia.factorEscalaOffline

            var encontrados: [IngredienteComida] = []
            var clavesVistas = Set<String>()

            // 1) Si el usuario escribió texto orientativo, prioriza coincidencias directas en USDA DB
            if !notaUsuario.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let palabras = notaUsuario
                    .components(separatedBy: CharacterSet(charactersIn: ",;+ "))
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { $0.count >= 3 }
                for palabra in palabras {
                    if let match = NutricionDB.buscar(palabra).first, !clavesVistas.contains(match.clave) {
                        clavesVistas.insert(match.clave)
                        let g = (match.porcionEstandarG * escala).rounded()
                        encontrados.append(IngredienteComida(
                            claveCatalogo: match.clave,
                            nombre: match.nombre,
                            estadoCoccion: match.estadoCoccion,
                            gramos: g,
                            gramosMin: (g * 0.80).rounded(),
                            gramosMax: (g * 1.25).rounded(),
                            confianza: 0.75,
                            dimensionesCm: match.descripcionPorcion,
                            densidadGPorCm3: match.densidadGPorCm3,
                            metodoCalculo: "Detectado por nota + área visual (\(Int((areaSaliente * 100).rounded()))%) en \(referencia.nombre).",
                            por100g: match.por100g
                        ))
                    }
                }
            }

            // 2) Clasificador visual local de Apple Vision
            let observaciones = (clasificador.results ?? [])
                .filter { $0.confidence >= 0.12 }
                .prefix(15)

            for obs in observaciones {
                if let match = NutricionDB.buscarPorEtiquetaVision(obs.identifier),
                   !clavesVistas.contains(match.clave) {
                    clavesVistas.insert(match.clave)
                    let g = (match.porcionEstandarG * escala).rounded()
                    encontrados.append(IngredienteComida(
                        claveCatalogo: match.clave,
                        nombre: match.nombre,
                        estadoCoccion: match.estadoCoccion,
                        gramos: g,
                        gramosMin: (g * 0.78).rounded(),
                        gramosMax: (g * 1.25).rounded(),
                        confianza: Double(obs.confidence),
                        dimensionesCm: match.descripcionPorcion,
                        densidadGPorCm3: match.densidadGPorCm3,
                        metodoCalculo: "Apple Vision (\(obs.identifier), \(Int(obs.confidence * 100))%) × área visual (\(Int((areaSaliente * 100).rounded()))%) · USDA.",
                        por100g: match.por100g
                    ))
                    if encontrados.count >= 4 { break }
                }
            }

            let nombreResumen = encontrados.isEmpty
                ? "Comida fotografiada"
                : encontrados.prefix(2).map(\.nombre).joined(separator: " + ")

            let nota = encontrados.isEmpty
                ? "Modo offline: no se identificaron ingredientes claros en la foto. Añádelos abajo desde la tabla USDA o configura tu clave gratuita de Gemini en Ajustes de Nutrición para análisis automático completo."
                : "Modo offline (Apple Vision + tabla USDA real): ajusta o añade ingredientes si hace falta. Para platos complejos y estimación exacta por volumen, puedes añadir tu clave gratuita de Gemini en Ajustes de Nutrición."

            return ResultadoAnalisisFoto(
                nombrePlato: nombreResumen,
                referenciaDetectada: "\(referencia.nombre) · área \(Int((areaSaliente * 100).rounded()))%",
                notasGenerales: nota,
                origen: .visionOffline,
                ingredientes: encontrados
            )
        }.value
    }

    // MARK: - 3. Búsqueda real en Open Food Facts (código de barras y productos envasados)

    static func buscarPorCodigoBarras(_ codigo: String) async throws -> IngredienteComida? {
        let limpio = codigo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty,
              let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(limpio).json") else {
            return nil
        }

        var req = URLRequest(url: url)
        req.timeoutInterval = 15
        req.setValue("AgendaIOS/1.0", forHTTPHeaderField: "User-Agent")

        let (data, _) = try await URLSession.shared.data(for: req)
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let status = root["status"] as? Int, status == 1,
              let product = root["product"] as? [String: Any] else {
            return nil
        }

        let nombre = (product["product_name_es"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (product["product_name"] as? String)
            ?? "Producto \(limpio)"
        let marca = (product["brands"] as? String) ?? ""
        let nombreCompleto = marca.isEmpty ? nombre : "\(nombre) (\(marca))"
        let nut = (product["nutriments"] as? [String: Any]) ?? [:]

        func val(_ keys: [String], factor: Double = 1.0) -> Double {
            for k in keys {
                if let n = nut[k] as? Double { return max(0, n * factor) }
                if let n = nut[k] as? Int { return max(0, Double(n) * factor) }
            }
            return 0
        }

        // Open Food Facts suele guardar vitaminas y minerales en g o mg en unidad SI; usamos _100g con conversión segura.
        let perfil = ValoresNutricionales(
            calorias: val(["energy-kcal_100g"]),
            proteinas: val(["proteins_100g"]),
            carbohidratos: val(["carbohydrates_100g"]),
            azucares: val(["sugars_100g"]),
            fibra: val(["fiber_100g"]),
            grasas: val(["fat_100g"]),
            grasasSaturadas: val(["saturated-fat_100g"]),
            vitaminaA: val(["vitamin-a_100g"], factor: 1_000_000),   // g -> µg
            vitaminaC: val(["vitamin-c_100g"], factor: 1_000),       // g -> mg
            vitaminaD: val(["vitamin-d_100g"], factor: 1_000_000),   // g -> µg
            vitaminaE: val(["vitamin-e_100g"], factor: 1_000),
            vitaminaK: val(["vitamin-k_100g"], factor: 1_000_000),
            vitaminaB1: val(["vitamin-b1_100g"], factor: 1_000),
            vitaminaB2: val(["vitamin-b2_100g"], factor: 1_000),
            vitaminaB3: val(["vitamin-pp_100g"], factor: 1_000),
            vitaminaB6: val(["vitamin-b6_100g"], factor: 1_000),
            vitaminaB9: val(["vitamin-b9_100g"], factor: 1_000_000),
            vitaminaB12: val(["vitamin-b12_100g"], factor: 1_000_000),
            calcio: val(["calcium_100g"], factor: 1_000),
            hierro: val(["iron_100g"], factor: 1_000),
            magnesio: val(["magnesium_100g"], factor: 1_000),
            potasio: val(["potassium_100g"], factor: 1_000),
            zinc: val(["zinc_100g"], factor: 1_000),
            sodio: val(["sodium_100g"], factor: 1_000)
        ).normalizadoAtwater()

        let racion = (product["serving_quantity"] as? Double) ?? 100
        return IngredienteComida(
            claveCatalogo: nil,
            nombre: nombreCompleto,
            estadoCoccion: "Envasado",
            gramos: max(1, racion.rounded()),
            gramosMin: max(1, racion.rounded()),
            gramosMax: max(1, racion.rounded()),
            confianza: 0.98,
            dimensionesCm: "Etiqueta Open Food Facts",
            densidadGPorCm3: 1.0,
            metodoCalculo: "Datos reales por 100 g de Open Food Facts (código \(limpio)).",
            por100g: perfil
        )
    }

    // MARK: - Esquema JSON estricto para Gemini

    private struct RespuestaGeminiComida: Decodable {
        let nombrePlato: String
        let referenciaDetectada: String
        let notasGenerales: String
        let alimentos: [AlimentoGemini]
    }

    private struct AlimentoGemini: Decodable {
        let nombre: String
        let claveCatalogo: String?
        let estadoCoccion: String
        let dimensionesCm: String
        let densidadGPorCm3: Double
        let gramosEstimados: Double
        let gramosMin: Double
        let gramosMax: Double
        let confianza: Double
        let metodoCalculo: String
        let nutrientesPor100g: ValoresNutricionales
    }

    private static func esquemaRespuestaGemini() -> [String: Any] {
        let num: [String: Any] = ["type": "NUMBER"]
        let str: [String: Any] = ["type": "STRING"]

        let nutrientesProps: [String: Any] = [
            "calorias": num, "proteinas": num, "carbohidratos": num,
            "azucares": num, "fibra": num, "grasas": num, "grasasSaturadas": num,
            "vitaminaA": num, "vitaminaC": num, "vitaminaD": num, "vitaminaE": num, "vitaminaK": num,
            "vitaminaB1": num, "vitaminaB2": num, "vitaminaB3": num, "vitaminaB6": num, "vitaminaB9": num, "vitaminaB12": num,
            "calcio": num, "hierro": num, "magnesio": num, "potasio": num, "zinc": num, "sodio": num
        ]

        let alimentoSchema: [String: Any] = [
            "type": "OBJECT",
            "properties": [
                "nombre": str,
                "claveCatalogo": ["type": "STRING", "nullable": true],
                "estadoCoccion": str,
                "dimensionesCm": str,
                "densidadGPorCm3": num,
                "gramosEstimados": num,
                "gramosMin": num,
                "gramosMax": num,
                "confianza": num,
                "metodoCalculo": str,
                "nutrientesPor100g": [
                    "type": "OBJECT",
                    "properties": nutrientesProps,
                    "required": ["calorias", "proteinas", "carbohidratos", "grasas", "fibra"]
                ]
            ],
            "required": [
                "nombre", "estadoCoccion", "dimensionesCm", "densidadGPorCm3",
                "gramosEstimados", "gramosMin", "gramosMax", "confianza",
                "metodoCalculo", "nutrientesPor100g"
            ]
        ]

        return [
            "type": "OBJECT",
            "properties": [
                "nombrePlato": str,
                "referenciaDetectada": str,
                "notasGenerales": str,
                "alimentos": [
                    "type": "ARRAY",
                    "items": alimentoSchema
                ]
            ],
            "required": ["nombrePlato", "referenciaDetectada", "notasGenerales", "alimentos"]
        ]
    }
}

extension CGImagePropertyOrientation {
    init(_ uiOrientation: UIImage.Orientation) {
        switch uiOrientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

// MARK: - Escáner de código de barras (AVFoundation)

struct EscanerCodigoBarrasView: View {
    @Environment(\.dismiss) private var dismiss
    var onCodigo: (String) -> Void
    @State private var codigoManual = ""
    @State private var errorCamara: String? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let err = errorCamara {
                    EstadoVacio(icono: "barcode.viewfinder", titulo: "Cámara no disponible", subtitulo: err)
                        .tarjeta()
                } else {
                    ZStack {
                        RepresentableEscaner(
                            onDetectado: { code in
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                onCodigo(code)
                                dismiss()
                            },
                            onError: { err in
                                errorCamara = err
                            }
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Theme.nutricion, lineWidth: 3)
                            .frame(width: 240, height: 130)
                    }
                    .frame(height: 300)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("O introduce el código manualmente")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    HStack {
                        TextField("Ej. 8410000810004", text: $codigoManual)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                        Button("Buscar") {
                            let c = codigoManual.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !c.isEmpty else { return }
                            onCodigo(c)
                            dismiss()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.nutricion)
                    }
                }
                .tarjeta()

                Spacer()
            }
            .padding(16)
            .fondoApp()
            .navigationTitle("Escanear código")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }
}

private struct RepresentableEscaner: UIViewControllerRepresentable {
    var onDetectado: (String) -> Void
    var onError: (String) -> Void

    func makeUIViewController(context: Context) -> EscanerController {
        let vc = EscanerController()
        vc.onDetectado = onDetectado
        vc.onError = onError
        return vc
    }

    func updateUIViewController(_ uiViewController: EscanerController, context: Context) {}
}

private final class EscanerController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onDetectado: ((String) -> Void)?
    var onError: ((String) -> Void)?

    private let sesion = AVCaptureSession()
    private var preview: AVCaptureVideoPreviewLayer?
    private var yaDetectado = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        guard let dispositivo = AVCaptureDevice.default(for: .video),
              let entrada = try? AVCaptureDeviceInput(device: dispositivo),
              sesion.canAddInput(entrada) else {
            onError?("No se pudo acceder a la cámara de este dispositivo.")
            return
        }
        sesion.addInput(entrada)

        let salida = AVCaptureMetadataOutput()
        guard sesion.canAddOutput(salida) else {
            onError?("El escáner de códigos no es compatible en este dispositivo.")
            return
        }
        sesion.addOutput(salida)
        salida.setMetadataObjectsDelegate(self, queue: .main)
        salida.metadataObjectTypes = [.ean13, .ean8, .upce]

        let layer = AVCaptureVideoPreviewLayer(session: sesion)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        preview = layer

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.sesion.startRunning()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        preview?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if sesion.isRunning {
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                self?.sesion.stopRunning()
            }
        }
    }

    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard !yaDetectado,
              let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let valor = obj.stringValue else { return }
        yaDetectado = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.sesion.stopRunning()
        }
        onDetectado?(valor)
    }
}
