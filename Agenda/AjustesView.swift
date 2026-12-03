import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

struct AjustesView: View {
    @EnvironmentObject var almacen: Almacen
    @Environment(\.dismiss) private var cerrar
    @State private var importando = false
    @State private var confirmarBorrado = false
    @State private var mensaje: String? = nil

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
}
