import SwiftUI
import UserNotifications

@main
struct AgendaApp: App {
    @StateObject private var almacen = Almacen()
    @Environment(\.scenePhase) private var fase
    private let delegadoAvisos = DelegadoAvisos()

    init() {
        UNUserNotificationCenter.current().delegate = delegadoAvisos
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(almacen)
                .tint(Theme.accent)
                .task {
                    await almacen.arrancar()
                }
                .onChange(of: fase) { nueva in
                    if nueva == .background {
                        almacen.bloquearCiclo()
                    }
                }
        }
    }
}
