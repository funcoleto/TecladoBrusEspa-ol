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
                    }
                }
        }
    }
}
