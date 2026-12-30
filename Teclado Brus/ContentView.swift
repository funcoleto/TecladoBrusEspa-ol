import SwiftUI
import UniformTypeIdentifiers
#if canImport(Translation)
import Translation
#endif

struct ContentView: View {
    @ObservedObject var asrManager: TinyASRManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var testText = ""
    @State private var showAudioImporter = false
    @State private var copiedFeedback = false
    #if canImport(Translation)
    @State private var translationConfiguration: TranslationSession.Configuration?
    #endif
    @State private var isTranslating = false
    @State private var translationSuccessMessage = "Traducido ES → EN"
    @State private var translationSource = "es"
    @State private var translationTarget = "en"
    @State private var translationGeneration = 0

    #if canImport(Translation)
    private let translationLanguageCodes = ["es", "en", "it", "pt", "fr", "de"]

    private func translationLanguageName(_ code: String) -> String {
        switch code {
        case "en": return "English (EN)"
        case "it": return "Italiano (IT)"
        case "pt": return "Português (PT)"
        case "fr": return "Français (FR)"
        case "de": return "Deutsch (DE)"
        default: return "Español (ES)"
        }
    }

    private func selectTranslationSource(_ code: String) {
        if code == translationTarget { translationTarget = translationSource }
        translationSource = code
    }

    private func selectTranslationTarget(_ code: String) {
        if code == translationSource { translationSource = translationTarget }
        translationTarget = code
    }

    private func cancelTranslation() {
        // Invalidar la generación en curso: su resultado tardío se descartará.
        // Poner la configuración a nil cancela la tarea de `.translationTask`.
        translationGeneration += 1
        isTranslating = false
        translationConfiguration = nil
        asrManager.statusMessage = "Traducción cancelada"
    }

    private func startTranslation() {
        guard translationSource != translationTarget else { return }
        // Disparador correcto: asignar una nueva Configuration es lo que
        // hace que `.translationTask` ejecute su acción.
        translationGeneration += 1
        let generation = translationGeneration
        let label = "\(translationSource.uppercased()) → \(translationTarget.uppercased())"
        asrManager.statusMessage = "Traduciendo \(label)…"
        translationSuccessMessage = "Traducido \(label)"
        isTranslating = true
        translationConfiguration = TranslationSession.Configuration(
            source: Locale.Language(identifier: translationSource),
            target: Locale.Language(identifier: translationTarget)
        )
        // Watchdog: si la sesión no responde en 30 s (p. ej. esperando la
        // descarga de un idioma), se cancela y se desbloquea la UI.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            if isTranslating && translationGeneration == generation {
                translationGeneration += 1
                isTranslating = false
                translationConfiguration = nil
                asrManager.statusMessage = "La traducción tardó demasiado (30 s); inténtalo de nuevo. Puede estar descargando el paquete de idioma."
            }
        }
    }
    #endif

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
                    if asrManager.isTranscribingFile {
                        ProgressView(value: asrManager.transcriptionProgress) {
                            Text("Transcribiendo audio… \(Int(asrManager.transcriptionProgress * 100))%")
                                .font(.caption)
                        }
                    }
                    Picker("Idioma de reconocimiento", selection: $asrManager.selectedLanguage) {
                        Text("ES").tag("es")
                        Text("EN").tag("en")
                        Text("IT").tag("it")
                        Text("PT").tag("pt")
                    }
                    .pickerStyle(.segmented)
                    .disabled(asrManager.isTranscribingFile || asrManager.isRecording)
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
                    .disabled(asrManager.isTranscribingFile)

                }
                #if canImport(Translation)
                HStack(spacing: 8) {
                    Menu {
                        ForEach(translationLanguageCodes, id: \.self) { code in
                            Button(translationLanguageName(code)) { selectTranslationSource(code) }
                        }
                    } label: {
                        Label("Origen: \(translationSource.uppercased())", systemImage: "chevron.down")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isTranslating)

                    Button {
                        swap(&translationSource, &translationTarget)
                    } label: {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isTranslating)

                    Menu {
                        ForEach(translationLanguageCodes, id: \.self) { code in
                            Button(translationLanguageName(code)) { selectTranslationTarget(code) }
                        }
                    } label: {
                        Label("Destino: \(translationTarget.uppercased())", systemImage: "chevron.down")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .disabled(isTranslating)

                    if isTranslating {
                        Button(role: .destructive) {
                            cancelTranslation()
                        } label: {
                            Label("Cancelar", systemImage: "xmark.circle")
                                .font(.caption)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    } else {
                        Button {
                            startTranslation()
                        } label: {
                            Label("Traducir", systemImage: "translate")
                                .font(.caption)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(asrManager.fullText.isEmpty || translationSource == translationTarget)
                    }
                }
                #endif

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

                    ShareLink(item: asrManager.fullText) {
                        Label("Compartir", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.bordered)
                    .disabled(asrManager.fullText.isEmpty)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Prueba el teclado aquí")
                        .font(.subheadline.bold())
                    TextField("Escribe o pega aquí para probar…", text: $testText)
                        .textFieldStyle(.roundedBorder)
                    Text("También puedes compartir un audio a Teclado Brus desde cualquier app y se transcribirá aquí. El teclado nativo de iOS no se modifica: copia el texto y pégalo donde quieras.")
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
                    Task { await asrManager.transcribeAudioFile(url: url) }
                }
            }
            .task {
                // Audio recibido vía Share Extension mientras la app no estaba en primer plano.
                await asrManager.processPendingSharedAudio()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task { await asrManager.processPendingSharedAudio() }
                }
            }
            #if canImport(Translation)
            .translationTask(translationConfiguration) { session in
                let generation = translationGeneration
                let sourceText = asrManager.fullText
                guard !sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    await MainActor.run {
                        guard translationGeneration == generation else { return }
                        isTranslating = false
                        translationConfiguration = nil
                    }
                    return
                }
                do {
                    let response = try await session.translate(sourceText)
                    await MainActor.run {
                        // Si el watchdog ya canceló esta traducción, ignorar su resultado tardío.
                        guard translationGeneration == generation else { return }
                        asrManager.fullText = response.targetText
                        asrManager.statusMessage = translationSuccessMessage
                        isTranslating = false
                        translationConfiguration = nil
                    }
                } catch {
                    await MainActor.run {
                        guard translationGeneration == generation else { return }
                        asrManager.statusMessage = "Error al traducir: \(error.localizedDescription)"
                        isTranslating = false
                        translationConfiguration = nil
                    }
                }
            }
            #endif
        }
    }
}
