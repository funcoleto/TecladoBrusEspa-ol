import SwiftUI
import UniformTypeIdentifiers
#if canImport(Translation)
import Translation
#endif

struct ContentView: View {
    @ObservedObject var asrManager: TinyASRManager
    @State private var testText = ""
    @State private var showAudioImporter = false
    @State private var copiedFeedback = false
    @State private var translateTrigger = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Reconocimiento de Voz (tinyasr)")
                        .font(.headline)
                    Text(asrManager.statusMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let error = asrManager.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $asrManager.fullText)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                        .frame(minHeight: 140, maxHeight: 200)

                    if asrManager.fullText.isEmpty {
                        Text("Pulsa Dictar, importa un audio o escribe aquí...")
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                // Acciones rápidas del cajetín: Copiar, Borrar, Importar audio, Traducir ES->EN
                HStack(spacing: 8) {
                    Button {
                        UIPasteboard.general.string = asrManager.fullText
                        copiedFeedback = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            copiedFeedback = false
                        }
                    } label: {
                        Label(copiedFeedback ? "Copiado" : "Copiar", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .disabled(asrManager.fullText.isEmpty)

                    Button(role: .destructive) {
                        asrManager.clearText()
                    } label: {
                        Label("Borrar", systemImage: "trash")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .disabled(asrManager.fullText.isEmpty)

                    Button {
                        showAudioImporter = true
                    } label: {
                        Label("Audio", systemImage: "waveform")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)

                    #if canImport(Translation)
                    if #available(iOS 18.0, *) {
                        Button {
                            translateTrigger.toggle()
                        } label: {
                            Label("ES→EN", systemImage: "translate")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .disabled(asrManager.fullText.isEmpty)
                    }
                    #endif
                }

                HStack(spacing: 12) {
                    Button {
                        asrManager.toggleRecording()
                    } label: {
                        Label(
                            asrManager.isRecording ? "Detener" : "Dictar (tinyasr)",
                            systemImage: asrManager.isRecording ? "stop.circle.fill" : "mic.circle.fill"
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(asrManager.isRecording ? .red : .blue)

                    Button("Enviar al teclado") {
                        asrManager.saveTextForKeyboard(asrManager.fullText)
                    }
                    .buttonStyle(.bordered)
                    .disabled(asrManager.fullText.isEmpty)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Prueba el teclado aquí")
                        .font(.subheadline.bold())
                    TextField("Toca aquí y cambia al Teclado Brus...", text: $testText)
                        .textFieldStyle(.roundedBorder)
                    Text("Para activarlo: Ajustes > General > Teclado > Teclados > Añadir nuevo teclado > Teclado Brus.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Teclado Brus")
            .fileImporter(
                isPresented: $showAudioImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    asrManager.transcribeAudioFile(url: url)
                }
            }
            #if canImport(Translation)
            .modifier(TranslationHelperModifier(
                trigger: $translateTrigger,
                text: $asrManager.fullText,
                statusMessage: $asrManager.statusMessage
            ))
            #endif
        }
    }
}

#if canImport(Translation)
private struct TranslationHelperModifier: ViewModifier {
    @Binding var trigger: Bool
    @Binding var text: String
    @Binding var statusMessage: String

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .translationTask(
                    TranslationSession.Configuration(
                        source: Locale.Language(identifier: "es"),
                        target: Locale.Language(identifier: "en")
                    )
                ) { session in
                    guard trigger, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                    do {
                        let response = try await session.translate(text)
                        await MainActor.run {
                            text = response.targetText
                            statusMessage = "Traducido ES → EN"
                            trigger = false
                        }
                    } catch {
                        await MainActor.run {
                            statusMessage = "Error al traducir: \(error.localizedDescription)"
                            trigger = false
                        }
                    }
                }
        } else {
            content
        }
    }
}
#endif
