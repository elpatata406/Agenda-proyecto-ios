import SwiftUI
import UIKit

/// Guarda y lee fotos comprimidas (comidas y recibos) en `Documents/agenda-fotos/`
/// para mantener ligero el archivo JSON principal de copias de seguridad.
enum AlmacenFotos {
    private static var carpeta: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("agenda-fotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func guardar(_ imagen: UIImage, maxLado: CGFloat = 1400, calidad: CGFloat = 0.82) -> String? {
        let redimensionada = redimensionar(imagen, maxLado: maxLado)
        guard let data = redimensionada.jpegData(compressionQuality: calidad) else { return nil }
        let nombre = "\(UUID().uuidString).jpg"
        let url = carpeta.appendingPathComponent(nombre)
        do {
            try data.write(to: url, options: .atomic)
            return nombre
        } catch {
            return nil
        }
    }

    static func cargar(_ nombre: String?) -> UIImage? {
        guard let nombre = nombre, !nombre.isEmpty else { return nil }
        let url = carpeta.appendingPathComponent(nombre)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func borrar(_ nombre: String?) {
        guard let nombre = nombre, !nombre.isEmpty else { return }
        let url = carpeta.appendingPathComponent(nombre)
        try? FileManager.default.removeItem(at: url)
    }

    static func redimensionar(_ imagen: UIImage, maxLado: CGFloat) -> UIImage {
        let tam = imagen.size
        let mayor = max(tam.width, tam.height)
        guard mayor > maxLado, mayor > 0 else { return normalizarOrientacion(imagen) }
        let escala = maxLado / mayor
        let nuevoTam = CGSize(width: (tam.width * escala).rounded(), height: (tam.height * escala).rounded())
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        return UIGraphicsImageRenderer(size: nuevoTam, format: formato).image { _ in
            imagen.draw(in: CGRect(origin: .zero, size: nuevoTam))
        }
    }

    private static func normalizarOrientacion(_ imagen: UIImage) -> UIImage {
        guard imagen.imageOrientation != .up else { return imagen }
        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        return UIGraphicsImageRenderer(size: imagen.size, format: formato).image { _ in
            imagen.draw(in: CGRect(origin: .zero, size: imagen.size))
        }
    }
}

/// Selector nativo de cámara para capturar fotos de comidas o tickets.
struct CamaraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    var onCaptura: (UIImage) -> Void

    static var disponible: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeCoordinator() -> Coordinador {
        Coordinador(self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = Self.disponible ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinador: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let padre: CamaraPicker
        init(_ padre: CamaraPicker) { self.padre = padre }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let img = info[.originalImage] as? UIImage {
                padre.onCaptura(img)
            }
            padre.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            padre.dismiss()
        }
    }
}

