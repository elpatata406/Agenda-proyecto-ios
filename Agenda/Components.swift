import SwiftUI

// MARK: - Pequeños elementos

struct TituloSeccion: View {
    let texto: String
    var icono: String? = nil
    var color: Color = Color.secondary

    var body: some View {
        HStack(spacing: 6) {
            if let icono = icono {
                Image(systemName: icono)
            }
            Text(texto)
        }
        .font(.system(.subheadline, design: .rounded).weight(.bold))
        .foregroundStyle(color)
        .textCase(nil)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }
}

struct EstadoVacio: View {
    let icono: String
    let titulo: String
    let subtitulo: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icono)
                .font(.system(size: 38, weight: .semibold))
                .foregroundStyle(Theme.gradiente)
            Text(titulo)
                .font(.system(.headline, design: .rounded))
            Text(subtitulo)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

struct Etiqueta: View {
    let texto: String
    let icono: String
    let color: Color

    var body: some View {
        Label(texto, systemImage: icono)
            .font(.system(.caption2, design: .rounded).weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(color)
            .background(color.opacity(0.12), in: Capsule())
    }
}

struct AnilloProgreso: View {
    var progreso: Double
    var fondo: Color = Color.primary.opacity(0.08)
    var relleno: Color = Theme.accent
    var grosor: CGFloat = 10

    var body: some View {
        ZStack {
            Circle()
                .stroke(fondo, lineWidth: grosor)
            Circle()
                .trim(from: 0, to: CGFloat(max(0.001, min(progreso, 1))))
                .stroke(relleno, style: StrokeStyle(lineWidth: grosor, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: progreso)
        }
    }
}

struct BotonAnadir: View {
    var onEvento: () -> Void
    var onTarea: () -> Void

    var body: some View {
        Menu {
            Button {
                onEvento()
            } label: {
                Label("Nuevo evento", systemImage: "calendar.badge.plus")
            }
            Button {
                onTarea()
            } label: {
                Label("Nueva tarea", systemImage: "checklist")
            }
        } label: {
            Image(systemName: "plus")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Color.white)
                .frame(width: 58, height: 58)
                .vidrioTinte(Theme.accent, en: Circle(), interactivo: true)
                .shadow(color: Theme.accent.opacity(0.45), radius: 10, x: 0, y: 6)
        }
    }
}

struct SelectorCategoria: View {
    @Binding var seleccion: Categoria

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Categoria.allCases) { cat in
                    Button {
                        seleccion = cat
                    } label: {
                        Label(cat.nombre, systemImage: cat.icono)
                            .font(.system(.footnote, design: .rounded).weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .foregroundStyle(seleccion == cat ? Color.white : cat.color)
                            .background(seleccion == cat ? cat.color : cat.color.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }
}

// MARK: - Tarjeta de evento

struct TarjetaEvento: View {
    let evento: Evento
    let dia: Date

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .trailing, spacing: 3) {
                if evento.todoElDia {
                    Text("Todo\nel día")
                        .font(.system(.caption, design: .rounded).weight(.bold))
                        .multilineTextAlignment(.trailing)
                } else {
                    Text(Fmt.hora.string(from: evento.horaInicio(en: dia)))
                        .font(.system(.subheadline, design: .rounded).weight(.bold))
                    Text(Fmt.hora.string(from: evento.horaFin(en: dia)))
                        .font(.system(.caption, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 50, alignment: .trailing)

            RoundedRectangle(cornerRadius: 3)
                .fill(evento.categoria.color)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 5) {
                Text(evento.titulo.isEmpty ? "Sin título" : evento.titulo)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .foregroundStyle(.primary)
                HStack(spacing: 6) {
                    Etiqueta(texto: evento.categoria.nombre, icono: evento.categoria.icono, color: evento.categoria.color)
                    if evento.repeticion != .nunca {
                        Image(systemName: "repeat")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if evento.aviso != .ninguno {
                        Image(systemName: "bell.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if !evento.notas.isEmpty {
                    Text(evento.notas)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .fixedSize(horizontal: false, vertical: true)
        .tarjeta()
    }
}

// MARK: - Fila de tarea

struct FilaTarea: View {
    @EnvironmentObject var almacen: Almacen
    let tarea: Tarea
    var onEditar: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    almacen.alternar(tarea)
                }
            } label: {
                Image(systemName: tarea.hecha ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 26))
                    .foregroundStyle(tarea.hecha ? Color.green : tarea.prioridad.color)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                Text(tarea.titulo.isEmpty ? "Sin título" : tarea.titulo)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .strikethrough(tarea.hecha)
                    .foregroundStyle(tarea.hecha ? Color.secondary : Color.primary)

                HStack(spacing: 6) {
                    Etiqueta(texto: tarea.categoria.nombre, icono: tarea.categoria.icono, color: tarea.categoria.color)
                    if let fecha = tarea.etiquetaFecha {
                        Etiqueta(
                            texto: fecha,
                            icono: "clock",
                            color: tarea.estaVencida() ? Color.red : Color.secondary
                        )
                    }
                    if !tarea.subtareas.isEmpty {
                        Etiqueta(
                            texto: "\(tarea.subtareas.filter { $0.hecha }.count)/\(tarea.subtareas.count)",
                            icono: "checklist",
                            color: Color.secondary
                        )
                    }
                    if tarea.prioridad == .alta && !tarea.hecha {
                        Image(systemName: "flag.fill")
                            .font(.caption)
                            .foregroundStyle(Color.red)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .tarjeta()
        .contentShape(Rectangle())
        .onTapGesture(perform: onEditar)
    }
}
