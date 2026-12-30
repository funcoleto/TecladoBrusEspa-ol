import SwiftUI

@main
struct Teclado_BrusApp: App {
    @StateObject private var asrManager = TinyASRManager()

    var body: some Scene {
        WindowGroup {
            ContentView(asrManager: asrManager)
                .onOpenURL { url in
                    if url.scheme == "tecladobrus" && url.host == "dictate" {
                        if !asrManager.isRecording {
                            asrManager.startRecording()
                        }
                    } else if url.scheme == "tecladobrus" && url.host == "transcribe" {
                        // La Share Extension dejó el audio en el Inbox del App Group.
                        Task { await asrManager.processPendingSharedAudio() }
                    } else if url.isFileURL {
                        // Audio abierto con "Abrir en…" (tipos de documento de audio).
                        Task { await asrManager.transcribeAudioFile(url: url) }
                    }
                }
        }
    }
}
