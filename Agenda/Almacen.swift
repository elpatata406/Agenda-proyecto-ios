import SwiftUI
import UIKit
import UserNotifications
import LocalAuthentication

/// Contenido completo del archivo de datos. Lectura tolerante: los campos nuevos son opcionales.
fileprivate struct CopiaDatos: Codable {
    var eventos: [Evento] = []
    var tareas: [Tarea] = []
    var rutinas: [RutinaDia] = []
    var entrenos: [RegistroEntreno] = []
    var periodos: [Periodo] = []
    var registrosCiclo: [RegistroDia] = []
    var ajustesCiclo = AjustesCiclo()

    enum CodingKeys: String, CodingKey {
        case eventos, tareas, rutinas, entrenos, periodos, registrosCiclo, ajustesCiclo
    }
}

extension CopiaDatos {
    init(from decoder: Decoder) throws {
        self.init()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        eventos = try c.decodeIfPresent([Evento].self, forKey: .eventos) ?? []
        tareas = try c.decodeIfPresent([Tarea].self, forKey: .tareas) ?? []
        rutinas = try c.decodeIfPresent([RutinaDia].self, forKey: .rutinas) ?? []
        entrenos = try c.decodeIfPresent([RegistroEntreno].self, forKey: .entrenos) ?? []
        periodos = try c.decodeIfPresent([Periodo].self, forKey: .periodos) ?? []
        registrosCiclo = try c.decodeIfPresent([RegistroDia].self, forKey: .registrosCiclo) ?? []
        ajustesCiclo = try c.decodeIfPresent(AjustesCiclo.self, forKey: .ajustesCiclo) ?? AjustesCiclo()
    }
}

@MainActor
final class Almacen: ObservableObject {
    @Published private(set) var eventos: [Evento] = []
    @Published private(set) var tareas: [Tarea] = []
    @Published private(set) var rutinas: [RutinaDia] = []
    @Published private(set) var entrenos: [RegistroEntreno] = []
    @Published private(set) var periodos: [Periodo] = []
    @Published private(set) var registrosCiclo: [RegistroDia] = []
    @Published private(set) var ajustesCiclo = AjustesCiclo()
    @Published var cicloDesbloqueado = false
    @Published var estadoAvisos: UNAuthorizationStatus = .notDetermined

    init() {
        leerDisco()
        escribirDisco()
    }

    // MARK: - Disco

    /// Archivo JSON con todos los datos (también visible en la app Archivos del iPhone).
    var archivo: URL {
        let carpeta = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return carpeta.appendingPathComponent("agenda-datos.json")
    }

    private static func codificador() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }

    private static func decodificador() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private func leerDisco() {
        guard let datos = try? Data(contentsOf: archivo) else { return }
        if let copia = try? Almacen.decodificador().decode(CopiaDatos.self, from: datos) {
            aplicar(copia)
        } else {
            // Si el archivo está dañado, se conserva una copia antes de sobrescribirlo.
            let respaldo = archivo.deletingLastPathComponent().appendingPathComponent("agenda-datos-danado.json")
            try? FileManager.default.removeItem(at: respaldo)
            try? FileManager.default.copyItem(at: archivo, to: respaldo)
        }
    }

    private func escribirDisco() {
        let copia = CopiaDatos(
            eventos: eventos,
            tareas: tareas,
            rutinas: rutinas,
            entrenos: entrenos,
            periodos: periodos,
            registrosCiclo: registrosCiclo,
            ajustesCiclo: ajustesCiclo
        )
        do {
            let datos = try Almacen.codificador().encode(copia)
            try datos.write(to: archivo, options: .atomic)
        } catch {
            print("Error al guardar: \(error)")
        }
    }

    private func confirmar() {
        escribirDisco()
        reprogramarAvisos()
    }

    private func aplicar(_ copia: CopiaDatos) {
        eventos = copia.eventos
        tareas = copia.tareas
        rutinas = copia.rutinas
        entrenos = copia.entrenos
        periodos = copia.periodos
        registrosCiclo = copia.registrosCiclo
        ajustesCiclo = copia.ajustesCiclo
    }

    func importar(_ datos: Data) throws {
        let copia = try Almacen.decodificador().decode(CopiaDatos.self, from: datos)
        aplicar(copia)
        confirmar()
    }

    // MARK: - Eventos

    func guardar(_ evento: Evento) {
        if let i = eventos.firstIndex(where: { $0.id == evento.id }) {
            eventos[i] = evento
        } else {
            eventos.append(evento)
        }
        confirmar()
        pedirPermisoSiHaceFalta(evento.aviso != .ninguno)
    }

    func borrar(_ evento: Evento) {
        eventos.removeAll { $0.id == evento.id }
        confirmar()
    }

    func eventosDelDia(_ dia: Date) -> [Evento] {
        eventos
            .filter { $0.ocurre(en: dia) }
            .sorted { a, b in
                if a.todoElDia != b.todoElDia { return a.todoElDia }
                return a.horaInicio(en: dia) < b.horaInicio(en: dia)
            }
    }

    func proximosEventos(dias: Int, limite: Int) -> [Ocurrencia] {
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: Date())
        var resultado: [Ocurrencia] = []
        for desfase in 1...max(1, dias) {
            guard let dia = cal.date(byAdding: .day, value: desfase, to: hoy) else { continue }
            for e in eventosDelDia(dia) {
                resultado.append(Ocurrencia(dia: dia, evento: e))
            }
            if resultado.count >= limite { break }
        }
        return Array(resultado.prefix(limite))
    }

    // MARK: - Tareas

    func guardar(_ tarea: Tarea) {
        if let i = tareas.firstIndex(where: { $0.id == tarea.id }) {
            tareas[i] = tarea
        } else {
            tareas.append(tarea)
        }
        confirmar()
        pedirPermisoSiHaceFalta(tarea.avisar)
    }

    func borrar(_ tarea: Tarea) {
        tareas.removeAll { $0.id == tarea.id }
        confirmar()
    }

    func alternar(_ tarea: Tarea) {
        guard let i = tareas.firstIndex(where: { $0.id == tarea.id }) else { return }
        tareas[i].hecha.toggle()
        tareas[i].completadaEl = tareas[i].hecha ? Date() : nil
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        confirmar()
    }

    func borrarCompletadas() {
        tareas.removeAll { $0.hecha }
        confirmar()
    }

    func borrarTodo() {
        eventos = []
        tareas = []
        confirmar()
    }

    func tareasDelDia(_ dia: Date) -> [Tarea] {
        tareas
            .filter { t in
                guard let f = t.fecha else { return false }
                return Calendar.app.isDate(f, inSameDayAs: dia)
            }
            .sorted { a, b in
                if a.hecha != b.hecha { return !a.hecha }
                return ordenarPorFecha(a, b)
            }
    }

    func tareasVencidas() -> [Tarea] {
        let ahora = Date()
        return tareas
            .filter { $0.estaVencida(ahora: ahora) }
            .sorted(by: ordenarPorFecha)
    }

    /// Para los puntitos del calendario mensual.
    func marcasDelDia(_ dia: Date) -> (colores: [Color], tareas: Int) {
        let colores = eventosDelDia(dia).map { $0.categoria.color }
        let pendientes = tareasDelDia(dia).filter { !$0.hecha }.count
        return (colores, pendientes)
    }

    // MARK: - Gimnasio

    func rutina(para diaSemana: Int) -> RutinaDia? {
        rutinas.first { $0.diaSemana == diaSemana }
    }

    func guardar(_ rutina: RutinaDia) {
        rutinas.removeAll { $0.diaSemana == rutina.diaSemana || $0.id == rutina.id }
        rutinas.append(rutina)
        confirmar()
    }

    func borrar(_ rutina: RutinaDia) {
        rutinas.removeAll { $0.id == rutina.id }
        confirmar()
    }

    func reemplazarRutinas(_ nuevas: [RutinaDia]) {
        rutinas = nuevas
        confirmar()
    }

    func registrar(_ entreno: RegistroEntreno) {
        entrenos.append(entreno)
        entrenos.sort { $0.fecha > $1.fecha }
        confirmar()
    }

    func borrar(_ entreno: RegistroEntreno) {
        entrenos.removeAll { $0.id == entreno.id }
        confirmar()
    }

    func entrenosDeLaSemana() -> [RegistroEntreno] {
        guard let semana = Calendar.app.dateInterval(of: .weekOfYear, for: Date()) else { return [] }
        return entrenos.filter { semana.contains($0.fecha) }
    }

    // MARK: - Ciclo

    var motorCiclo: MotorCiclo {
        MotorCiclo(periodos: periodos, ajustes: ajustesCiclo)
    }

    func registroCiclo(en dia: Date) -> RegistroDia? {
        registrosCiclo.first { Calendar.app.isDate($0.dia, inSameDayAs: dia) }
    }

    func guardarRegistroCiclo(_ registro: RegistroDia) {
        var r = registro
        r.dia = Calendar.app.startOfDay(for: registro.dia)
        registrosCiclo.removeAll { Calendar.app.isDate($0.dia, inSameDayAs: r.dia) }
        if !r.estaVacio {
            registrosCiclo.append(r)
        }
        confirmar()
    }

    func agregarPeriodo(inicio: Date, fin: Date? = nil) {
        let cal = Calendar.app
        let ini = cal.startOfDay(for: inicio)
        let yaCubierto = periodos.contains { p in
            let a = cal.startOfDay(for: p.inicio)
            let b = p.fin.map { cal.startOfDay(for: $0) } ?? a
            return ini >= a && ini <= b
        }
        if yaCubierto { return }
        var nuevo = Periodo()
        nuevo.inicio = ini
        nuevo.fin = fin.map { cal.startOfDay(for: $0) }
        periodos.append(nuevo)
        periodos.sort { $0.inicio < $1.inicio }
        confirmar()
    }

    func terminarPeriodo(en dia: Date) {
        let cal = Calendar.app
        let d = cal.startOfDay(for: dia)
        guard let i = periodos.lastIndex(where: { cal.startOfDay(for: $0.inicio) <= d }) else { return }
        periodos[i].fin = d
        confirmar()
    }

    func quitarPeriodo(_ id: UUID) {
        periodos.removeAll { $0.id == id }
        confirmar()
    }

    func actualizarAjustesCiclo(_ nuevos: AjustesCiclo) {
        if nuevos.bloquear && !ajustesCiclo.bloquear {
            cicloDesbloqueado = true
        }
        ajustesCiclo = nuevos
        confirmar()
        pedirPermisoSiHaceFalta(nuevos.avisarRegla || nuevos.avisarFertil)
    }

    func borrarDatosCiclo() {
        periodos = []
        registrosCiclo = []
        confirmar()
    }

    func desbloquearCiclo() {
        let contexto = LAContext()
        var error: NSError?
        guard contexto.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            // Sin código en el iPhone no se puede proteger: se deja abierto.
            cicloDesbloqueado = true
            return
        }
        contexto.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Ver tus datos de ciclo") { ok, _ in
            Task { @MainActor in
                if ok { self.cicloDesbloqueado = true }
            }
        }
    }

    func bloquearCiclo() {
        cicloDesbloqueado = false
    }

    // MARK: - Datos de ejemplo

    func cargarEjemplo() {
        let cal = Calendar.app
        let hoy = cal.startOfDay(for: Date())

        func dia(_ desfase: Int) -> Date {
            cal.date(byAdding: .day, value: desfase, to: hoy) ?? hoy
        }
        func hora(_ desfase: Int, _ h: Int, _ m: Int = 0) -> Date {
            cal.date(bySettingHour: h, minute: m, second: 0, of: dia(desfase)) ?? dia(desfase)
        }

        eventos.append(contentsOf: [
            Evento(titulo: "Reunión de equipo", notas: "Revisar prioridades de la semana", inicio: hora(0, 10), fin: hora(0, 11), categoria: .trabajo, aviso: .min10),
            Evento(titulo: "Gimnasio", inicio: hora(0, 18), fin: hora(0, 19, 30), categoria: .salud, aviso: .min30, repeticion: .semanal),
            Evento(titulo: "Clase de inglés", inicio: hora(1, 17), fin: hora(1, 18, 30), categoria: .estudios, repeticion: .semanal),
            Evento(titulo: "Cena con amigos", inicio: hora(3, 21), fin: hora(3, 23), categoria: .ocio)
        ])

        tareas.append(contentsOf: [
            Tarea(titulo: "Comprar para la semana", fecha: dia(0), prioridad: .media, categoria: .casa,
                  subtareas: [Subtarea(titulo: "Fruta y verdura"), Subtarea(titulo: "Limpieza"), Subtarea(titulo: "Pan")]),
            Tarea(titulo: "Enviar el informe", fecha: hora(0, 17), conHora: true, prioridad: .alta, categoria: .trabajo, avisar: true),
            Tarea(titulo: "Pedir cita en el dentista", fecha: dia(2), prioridad: .baja, categoria: .salud),
            Tarea(titulo: "Preparar la presentación", fecha: dia(4), prioridad: .alta, categoria: .estudios),
            Tarea(titulo: "Ideas para el fin de semana", prioridad: .baja, categoria: .ocio)
        ])

        confirmar()
    }

    // MARK: - Avisos (notificaciones locales)

    func arrancar() async {
        await actualizarEstadoAvisos()
        reprogramarAvisos()
    }

    func actualizarEstadoAvisos() async {
        let ajustes = await UNUserNotificationCenter.current().notificationSettings()
        estadoAvisos = ajustes.authorizationStatus
    }

    func pedirPermisoAvisos() async {
        let centro = UNUserNotificationCenter.current()
        _ = try? await centro.requestAuthorization(options: [.alert, .sound, .badge])
        await actualizarEstadoAvisos()
        reprogramarAvisos()
    }

    private func pedirPermisoSiHaceFalta(_ necesario: Bool) {
        guard necesario, estadoAvisos == .notDetermined else { return }
        Task { await pedirPermisoAvisos() }
    }

    private struct AvisoPendiente {
        let id: String
        let titulo: String
        let cuerpo: String
        let fecha: Date
    }

    /// Programa los avisos de los próximos 30 días (iOS permite como máximo 64 a la vez).
    func reprogramarAvisos() {
        let centro = UNUserNotificationCenter.current()
        centro.removeAllPendingNotificationRequests()

        guard estadoAvisos == .authorized || estadoAvisos == .provisional else { return }

        let cal = Calendar.app
        let ahora = Date()
        let hoy = cal.startOfDay(for: ahora)
        var pendientes: [AvisoPendiente] = []

        for desfase in 0..<30 {
            guard let dia = cal.date(byAdding: .day, value: desfase, to: hoy) else { continue }
            for e in eventos where e.aviso != .ninguno && e.ocurre(en: dia) {
                let nueve = cal.date(bySettingHour: 9, minute: 0, second: 0, of: dia) ?? dia
                let comienzo = e.todoElDia ? nueve : e.horaInicio(en: dia)
                let disparo = comienzo.addingTimeInterval(-e.aviso.segundos)
                if disparo > ahora {
                    let cuerpo = e.todoElDia ? "Todo el día" : "Empieza a las \(Fmt.hora.string(from: comienzo))"
                    pendientes.append(AvisoPendiente(
                        id: "evento-\(e.id.uuidString)-\(desfase)",
                        titulo: e.titulo.isEmpty ? "Evento" : e.titulo,
                        cuerpo: cuerpo,
                        fecha: disparo
                    ))
                }
            }
        }

        for t in tareas where t.avisar && !t.hecha {
            guard let f = t.fecha else { continue }
            let nueve = cal.date(bySettingHour: 9, minute: 0, second: 0, of: f) ?? f
            let disparo = t.conHora ? f : nueve
            if disparo > ahora {
                pendientes.append(AvisoPendiente(
                    id: "tarea-\(t.id.uuidString)",
                    titulo: t.titulo.isEmpty ? "Tarea" : t.titulo,
                    cuerpo: "Tienes una tarea pendiente",
                    fecha: disparo
                ))
            }
        }

        let motor = MotorCiclo(periodos: periodos, ajustes: ajustesCiclo)
        if motor.hayDatos && (ajustesCiclo.avisarRegla || ajustesCiclo.avisarFertil) {
            let discreto = ajustesCiclo.avisosDiscretos
            for (k, previsto) in motor.proximosCiclos(3).enumerated() {
                if ajustesCiclo.avisarRegla {
                    let diaAviso = cal.date(byAdding: .day, value: -2, to: previsto.inicio) ?? previsto.inicio
                    let disparo = cal.date(bySettingHour: 9, minute: 0, second: 0, of: diaAviso) ?? diaAviso
                    if disparo > ahora {
                        pendientes.append(AvisoPendiente(
                            id: "ciclo-regla-\(k)",
                            titulo: discreto ? "Recordatorio" : "Ciclo",
                            cuerpo: discreto ? "Abre Agenda para ver tu resumen." : "Tu regla podría llegar en 2 días.",
                            fecha: disparo
                        ))
                    }
                }
                if ajustesCiclo.avisarFertil {
                    let disparo = cal.date(bySettingHour: 9, minute: 0, second: 0, of: previsto.ventanaInicio) ?? previsto.ventanaInicio
                    if disparo > ahora {
                        pendientes.append(AvisoPendiente(
                            id: "ciclo-fertil-\(k)",
                            titulo: discreto ? "Recordatorio" : "Ciclo",
                            cuerpo: discreto ? "Abre Agenda para ver tu resumen." : "Hoy empieza tu ventana fértil.",
                            fecha: disparo
                        ))
                    }
                }
            }
        }

        pendientes.sort { $0.fecha < $1.fecha }

        for aviso in pendientes.prefix(60) {
            let contenido = UNMutableNotificationContent()
            contenido.title = aviso.titulo
            contenido.body = aviso.cuerpo
            contenido.sound = .default
            let componentes = cal.dateComponents([.year, .month, .day, .hour, .minute], from: aviso.fecha)
            let disparador = UNCalendarNotificationTrigger(dateMatching: componentes, repeats: false)
            centro.add(UNNotificationRequest(identifier: aviso.id, content: contenido, trigger: disparador))
        }
    }
}

/// Permite que los avisos también se vean con la app abierta.
final class DelegadoAvisos: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
