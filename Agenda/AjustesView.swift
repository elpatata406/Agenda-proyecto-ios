import SwiftUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications

struct AjustesView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var cerrar
    @State private var importando = false
    @State private var confirmarBorrado = false
    @State private var mensaje: String? = nil

    // Configuración persistente del Asistente IA
    @AppStorage(ConfiguracionIA.kProveedor) private var proveedorRaw: String = ProveedorIA.openRouter.rawValue
    @AppStorage(ConfiguracionIA.kIncluirContexto) private var incluirContexto: Bool = true
    @AppStorage(ConfiguracionIA.kEndpointOpenAI) private var endpointOpenAI: String = ProveedorIA.openai.endpointPorDefecto

    @State private var apiKey = ""
    @State private var modeloSeleccionado = ProveedorIA.openRouter.modeloPorDefecto
    @State private var modeloPersonalizado = ""
    @State private var mostrarClave = false
    @State private var probandoConexion = false
    @State private var resultadoPruebaIA: (ok: Bool, texto: String)? = nil

    private var proveedorIA: ProveedorIA {
        ProveedorIA(rawValue: proveedorRaw) ?? .openRouter
    }

    private var textoEstadoAvisos: String {
        switch almacen.estadoAvisos {
        case .authorized, .provisional, .ephemeral: return "Activados"
        case .denied: return "Desactivados"
        default: return "Sin decidir"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Resumen") {
                    LabeledContent("Eventos", value: "\(almacen.eventos.count)")
                    LabeledContent("Tareas pendientes", value: "\(almacen.tareas.filter { !$0.hecha }.count)")
                    LabeledContent("Tareas completadas", value: "\(almacen.tareas.filter { $0.hecha }.count)")
                    LabeledContent("Movimientos de dinero", value: "\(almacen.movimientosDinero.count)")
                    LabeledContent("Comidas registradas", value: "\(almacen.comidasNutricion.count)")
                }

                seccionAsistenteIA

                Section {
                    LabeledContent("Notificaciones", value: textoEstadoAvisos)
                    if almacen.estadoAvisos == .notDetermined {
                        Button("Activar avisos") {
                            Task { await almacen.pedirPermisoAvisos() }
                        }
                    } else if almacen.estadoAvisos == .denied {
                        Button("Abrir ajustes del iPhone") {
                            abrirAjustesDelSistema()
                        }
                    }
                } header: {
                    Text("Avisos")
                } footer: {
                    Text("Los avisos de eventos, tareas y ciclo funcionan sin conexión y se programan para los próximos 30 días.")
                }

                Section {
                    ShareLink(item: almacen.archivo) {
                        Label("Exportar copia", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        importando = true
                    } label: {
                        Label("Importar copia", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Copia de seguridad")
                } footer: {
                    Text("La copia incluye agenda, tareas, gimnasio, ciclo, dinero y nutrición. También está en la app Archivos, en «En mi iPhone» › Agenda. Guárdala en un sitio privado.")
                }

                Section("Datos") {
                    Button("Cargar datos de ejemplo") {
                        almacen.cargarEjemplo()
                    }
                    Button("Borrar tareas completadas") {
                        almacen.borrarCompletadas()
                    }
                    Button("Borrar todo", role: .destructive) {
                        confirmarBorrado = true
                    }
                }

                Section {
                    LabeledContent("Versión", value: "1.0")
                } header: {
                    Text("Acerca de")
                } footer: {
                    Text("Si instalaste la app con Sideloadly y una cuenta de Apple gratuita, caduca a los 7 días. Vuelve a instalarla con el mismo identificador y tus datos se mantienen.")
                }
            }
            .scrollContentBackground(.hidden)
            .fondoApp()
            .navigationTitle("Ajustes")
            .onAppear {
                cargarConfiguracionIA()
            }
            .onChange(of: proveedorRaw) { _ in
                cargarConfiguracionIA()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { cerrar() }
                        .fontWeight(.bold)
                }
            }
            .fileImporter(isPresented: $importando, allowedContentTypes: [.json]) { resultado in
                switch resultado {
                case .success(let url):
                    let acceso = url.startAccessingSecurityScopedResource()
                    defer {
                        if acceso { url.stopAccessingSecurityScopedResource() }
                    }
                    do {
                        let datos = try Data(contentsOf: url)
                        try almacen.importar(datos)
                        mensaje = "Copia importada correctamente."
                    } catch {
                        mensaje = "No se pudo importar el archivo. Comprueba que es una copia de Agenda."
                    }
                case .failure:
                    mensaje = "No se pudo abrir el archivo."
                }
            }
            .confirmationDialog("¿Borrar todos los eventos y tareas?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                Button("Borrar todo", role: .destructive) {
                    almacen.borrarTodo()
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Esta acción no se puede deshacer.")
            }
            .alert(
                "Agenda",
                isPresented: Binding(
                    get: { mensaje != nil },
                    set: { nuevo in
                        if !nuevo { mensaje = nil }
                    }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(mensaje ?? "")
            }
        }
    }

    private func abrirAjustesDelSistema() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    // MARK: - Sección Asistente IA

    private var seccionAsistenteIA: some View {
        let prov = proveedorIA
        let claveLimpia = ConfiguracionIA.limpiarClave(apiKey)

        return Section {
            Picker("Proveedor", selection: $proveedorRaw) {
                ForEach(ProveedorIA.allCases) { p in
                    Label(p.nombre, systemImage: p.icono).tag(p.rawValue)
                }
            }

            Picker("Modelo", selection: $modeloSeleccionado) {
                ForEach(prov.modelosDisponibles) { opcion in
                    Text(opcion.nombre).tag(opcion.id)
                }
            }
            .onChange(of: modeloSeleccionado) { nuevo in
                UserDefaults.standard.set(nuevo, forKey: ConfiguracionIA.kModelo(prov))
                resultadoPruebaIA = nil
            }

            if modeloSeleccionado == ProveedorIA.idPersonalizado {
                TextField("ID del modelo (ej. llama-3.3-70b-versatile)", text: $modeloPersonalizado)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.asciiCapable)
                    .font(.system(.footnote, design: .monospaced))
                    .onChange(of: modeloPersonalizado) { nuevo in
                        UserDefaults.standard.set(
                            nuevo.trimmingCharacters(in: .whitespacesAndNewlines),
                            forKey: ConfiguracionIA.kModeloPersonalizado(prov)
                        )
                    }
            }

            if prov == .openai {
                TextField("Endpoint (OpenAI compatible)", text: $endpointOpenAI)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .font(.system(.footnote, design: .monospaced))
            }

            HStack(spacing: 8) {
                Group {
                    if mostrarClave {
                        TextField(prov.placeholderClave, text: $apiKey)
                    } else {
                        SecureField(prov.placeholderClave, text: $apiKey)
                    }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .font(.system(.footnote, design: .monospaced))
                .onChange(of: apiKey) { nuevo in
                    ConfiguracionIA.guardarClave(nuevo, para: prov)
                    resultadoPruebaIA = nil
                }

                Button {
                    mostrarClave.toggle()
                } label: {
                    Image(systemName: mostrarClave ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
            }

            Button {
                if let texto = UIPasteboard.general.string {
                    let limpia = ConfiguracionIA.limpiarClave(texto)
                    apiKey = limpia
                    ConfiguracionIA.guardarClave(limpia, para: prov)
                    resultadoPruebaIA = nil
                }
            } label: {
                Label("Pegar API Key del portapapeles", systemImage: "doc.on.clipboard")
            }

            if prov == .gemini,
               claveLimpia.isEmpty,
               !ModeloGemini.limpiarClave(almacen.ajustesNutricion.claveGemini).isEmpty {
                Button {
                    let claveNutri = ModeloGemini.limpiarClave(almacen.ajustesNutricion.claveGemini)
                    apiKey = claveNutri
                    ConfiguracionIA.guardarClave(claveNutri, para: .gemini)
                    resultadoPruebaIA = nil
                } label: {
                    Label("Usar clave ya guardada en Nutrición", systemImage: "fork.knife")
                }
            }

            Link(destination: prov.urlPortalClaves) {
                Label(prov.textoEnlacePortal, systemImage: "key.fill")
            }

            Toggle("Enviar contexto de mi agenda", isOn: $incluirContexto)

            Button {
                probarConexionIA()
            } label: {
                HStack {
                    Label("Probar conexión", systemImage: "bolt.horizontal.circle.fill")
                        .foregroundStyle(claveLimpia.isEmpty ? Color.secondary : Theme.ia)
                    Spacer()
                    if probandoConexion {
                        ProgressView()
                    }
                }
            }
            .disabled(claveLimpia.isEmpty || probandoConexion)

            if let res = resultadoPruebaIA {
                Text(res.texto)
                    .font(.caption)
                    .foregroundStyle(res.ok ? Theme.nutricion : Color.red)
            }
        } header: {
            Label("Asistente IA", systemImage: "sparkles")
        } footer: {
            Text("\(prov.descripcionCorta). Tu clave se guarda de forma persistente solo en tu iPhone.\n\nSi estás sin cobertura o prefieres no usar internet, selecciona el modo «Sin cobertura» en la pestaña IA para consultar tu agenda 100% local con Apple NaturalLanguage.")
        }
    }

    private func cargarConfiguracionIA() {
        let prov = proveedorIA
        apiKey = ConfiguracionIA.clave(para: prov)
        modeloSeleccionado = ConfiguracionIA.modeloSeleccionado(para: prov)
        modeloPersonalizado = UserDefaults.standard.string(forKey: ConfiguracionIA.kModeloPersonalizado(prov)) ?? ""
        resultadoPruebaIA = nil
    }

    private func probarConexionIA() {
        let prov = proveedorIA
        let claveLimpia = ConfiguracionIA.limpiarClave(apiKey)
        ConfiguracionIA.guardarClave(claveLimpia, para: prov)
        apiKey = claveLimpia

        let modeloEfectivo: String
        if modeloSeleccionado == ProveedorIA.idPersonalizado {
            let custom = modeloPersonalizado.trimmingCharacters(in: .whitespacesAndNewlines)
            modeloEfectivo = custom.isEmpty ? prov.modeloPorDefecto : custom
        } else {
            modeloEfectivo = modeloSeleccionado
        }

        probandoConexion = true
        resultadoPruebaIA = nil

        Task {
            let resultado = await IAService.probarConexion(
                proveedor: prov,
                apiKey: claveLimpia,
                modelo: modeloEfectivo,
                endpointPersonalizado: endpointOpenAI
            )
            switch resultado {
            case .success(let msg):
                resultadoPruebaIA = (true, msg)
            case .failure(let err):
                resultadoPruebaIA = (false, err.localizedDescription)
            }
            probandoConexion = false
        }
    }
}
