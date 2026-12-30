import UIKit
import SwiftUI
import UniformTypeIdentifiers

/// Share Extension: recibe un audio compartido desde otra app (Archivos,
/// mensajería, notas de voz…), lo copia al contenedor compartido (App Group)
/// y abre la app contenedora para que transcriba con tinyasr.
/// La transcripción NO se hace aquí: las extensiones tienen límites estrictos
/// de memoria/tiempo y el modelo ocupa ~39 MB.
final class ShareState: ObservableObject {
    @Published var status: String = "Recibiendo audio…"
}

final class ShareViewController: UIViewController {
    private var hostingController: UIHostingController<ShareView>?
    private let state = ShareState()
    private let appGroupID = "group.com.desarrolloswebapp.Teclado-Brus"

    override func viewDidLoad() {
        super.viewDidLoad()
        let shareView = ShareView(
            state: state,
            onTranscribe: { [weak self] in self?.copyAudioAndOpenApp() },
            onCancel: { [weak self] in self?.extensionContext?.cancelRequest(withError: CancellationError()) }
        )
        let hosting = UIHostingController(rootView: shareView)
        hosting.view.backgroundColor = .clear
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        addChild(hosting)
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hosting.didMove(toParent: self)
        hostingController = hosting

        Task { await copyAudioAndOpenApp() }
    }

    private func inboxDirectory() -> URL? {
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else { return nil }
        let inbox = container.appendingPathComponent("Inbox", isDirectory: true)
        try? FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        return inbox
    }

    private func audioProvider() -> NSItemProvider? {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else { return nil }
        for item in items {
            for provider in item.attachments ?? [] where provider.hasItemConformingToTypeIdentifier(UTType.audio.identifier)
                || provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                return provider
            }
        }
        // Respaldo: cualquier proveedor que ofrezca un archivo.
        for item in items {
            for provider in item.attachments ?? [] where provider.hasItemConformingToTypeIdentifier(UTType.data.identifier) {
                return provider
            }
        }
        return nil
    }

    private func copyAudioAndOpenApp() {
        Task {
            guard let provider = audioProvider(), let inbox = inboxDirectory() else {
                await MainActor.run { self.state.status = "No se encontró ningún audio en lo compartido." }
                return
            }
            // Limpiar audios pendientes anteriores para no acumular.
            if let existing = try? FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil) {
                for url in existing { try? FileManager.default.removeItem(at: url) }
            }
            do {
                let copiedURL = try await provider.loadFileRepresentation(forTypeIdentifier: UTType.fileURL.identifier)
                let ext = copiedURL.pathExtension.isEmpty ? "m4a" : copiedURL.pathExtension
                let destination = inbox.appendingPathComponent("pending_audio").appendingPathExtension(ext)
                if FileManager.default.fileExists(atPath: destination.path) {
                    try FileManager.default.removeItem(at: destination)
                }
                try FileManager.default.copyItem(at: copiedURL, to: destination)
                await MainActor.run { self.state.status = "Audio recibido. Abriendo Teclado Brus…" }
                openContainingApp()
                extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
            } catch {
                await MainActor.run { self.state.status = "No se pudo leer el audio compartido: \(error.localizedDescription)" }
            }
        }
    }

    private func openContainingApp() {
        guard let url = URL(string: "tecladobrus://transcribe") else { return }
        // Truco habitual en extensiones: buscar UIApplication en la cadena de responders.
        var responder: UIResponder? = self
        while let current = responder {
            if let application = current as? UIApplication {
                application.open(url, options: [:], completionHandler: nil)
                return
            }
            responder = current.next
        }
        extensionContext?.open(url, completionHandler: nil)
    }
}

private struct ShareView: View {
    @ObservedObject var state: ShareState
    let onTranscribe: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(.tint)
            Text("Transcribir con Teclado Brus")
                .font(.headline)
            Text(state.status)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 12) {
                Button("Cancelar", role: .cancel, action: onCancel)
                    .buttonStyle(.bordered)
                Button("Transcribir", action: onTranscribe)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
    }
}

// Extensión para cargar archivos desde un NSItemProvider.
extension NSItemProvider {
    func loadFileRepresentation(forTypeIdentifier typeIdentifier: String) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            loadFileRepresentation(forTypeIdentifier: typeIdentifier) { url, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if let url {
                    continuation.resume(returning: url)
                } else {
                    continuation.resume(throwing: CancellationError())
                }
            }
        }
    }
}
