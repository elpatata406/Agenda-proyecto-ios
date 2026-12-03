import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HoyView()
                .tabItem { Label("Hoy", systemImage: "sun.max.fill") }
            CalendarioView()
                .tabItem { Label("Calendario", systemImage: "calendar") }
            TareasView()
                .tabItem { Label("Tareas", systemImage: "checklist") }
            GimnasioView()
                .tabItem { Label("Gimnasio", systemImage: "dumbbell.fill") }
            CicloView()
                .tabItem { Label("Ciclo", systemImage: "drop.fill") }
        }
    }
}
