import AVFoundation
import Foundation
import Combine

@MainActor
final class TinyASRManager: ObservableObject {
    @Published var isRecording = false
    @Published var committedText = ""
    @Published var partialText = ""
    @Published var statusMessage = "Listo para escuchar (español)"
    @Published var errorMessage: String?
    @Published var isTranscribingFile = false
    @Published var transcriptionProgress: Double = 0

    /// Idioma de reconocimiento: el modelo `en-es-it-pt` soporta estos cuatro.
    /// tinyasr exige exactamente un código por sesión y nunca lo adivina.
    @Published var selectedLanguage: String = UserDefaults.standard.string(forKey: "asrLanguage") ?? "es" {
        didSet {
            UserDefaults.standard.set(selectedLanguage, forKey: "asrLanguage")
            statusMessage = "Idioma de reconocimiento: \(Self.languageDisplayName(for: selectedLanguage))"
        }
    }

    static func languageDisplayName(for code: String) -> String {
        switch code {
        case "en": return "inglés"
        case "it": return "italiano"
        case "pt": return "portugués"
        default: return "español"
        }
    }

    var fullText: String {
        get {
            if partialText.isEmpty { return committedText }
            if committedText.isEmpty { return partialText }
            return committedText + " " + partialText
        }
        set {
            committedText = newValue
            partialText = ""
        }
    }

    func clearText() {
        committedText = ""
        partialText = ""
    }

    private var models: OpaquePointer?
    private var session: OpaquePointer?
    private var audioEngine: AVAudioEngine?
    private var converter: AVAudioConverter?
    private let targetFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!

    private let appGroupID = "group.com.desarrolloswebapp.Teclado-Brus"

    init() {
        loadModels()
    }

    deinit {
        if let session {
            tinyasr_session_free(session)
        }
        if let models {
            tinyasr_free(models)
        }
    }

    private func loadModels() {
        guard let asrPath = Bundle.main.path(forResource: "en-es-it-pt", ofType: "tzf"),
              let vadPath = Bundle.main.path(forResource: "silero_vad", ofType: "onnx") else {
            errorMessage = "No se encontraron los modelos en-es-it-pt.tzf o silero_vad.onnx en el bundle."
            statusMessage = "Error de modelos"
            return
        }

        var errBuf = [CChar](repeating: 0, count: 512)
        guard let loaded = tinyasr_load_file(asrPath, vadPath, &errBuf, errBuf.count) else {
            let reason = String(cString: errBuf)
            errorMessage = "Error al cargar tinyasr: \(reason)"
            statusMessage = "Error al cargar"
            return
        }

        tinyasr_set_threads(loaded, 2)
        self.models = loaded
        self.statusMessage = "Modelo tinyasr cargado (\(Self.languageDisplayName(for: selectedLanguage)))"
    }

    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    func startRecording() {
        guard let models else {
            errorMessage = "El modelo tinyasr no está cargado."
            return
        }

        AVAudioApplication.requestRecordPermission { [weak self] granted in
            Task { @MainActor in
                guard let self else { return }
                if !granted {
                    self.errorMessage = "Permiso de micrófono denegado. Actívalo en Ajustes."
                    return
                }
                self.beginAudioCapture(models: models)
            }
        }
    }

    private func beginAudioCapture(models: OpaquePointer) {
        errorMessage = nil
        committedText = ""
        partialText = ""

        var errBuf = [CChar](repeating: 0, count: 512)
        guard let newSession = tinyasr_session_new(models, selectedLanguage, nil, 0, 0, &errBuf, errBuf.count) else {
            errorMessage = "No se pudo iniciar sesión: \(String(cString: errBuf))"
            return
        }
        self.session = newSession

        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true)

            let engine = AVAudioEngine()
            let inputNode = engine.inputNode
            let inputFormat = inputNode.outputFormat(forBus: 0)
            guard let audioConverter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
                errorMessage = "No se pudo crear el convertidor de audio a 16 kHz."
                return
            }
            self.converter = audioConverter

            inputNode.installTap(onBus: 0, bufferSize: 2048, format: inputFormat) { [weak self] buffer, _ in
                self?.processAudioBuffer(buffer)
            }

            engine.prepare()
            try engine.start()
            self.audioEngine = engine
            self.isRecording = true
            self.statusMessage = "Escuchando en \(Self.languageDisplayName(for: self.selectedLanguage))..."
        } catch {
            errorMessage = "Error de audio: \(error.localizedDescription)"
            tinyasr_session_free(newSession)
            self.session = nil
        }
    }

    func stopRecording() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        converter = nil

        if let session {
            if let cStr = tinyasr_session_finish(session) {
                parseEvents(jsonString: String(cString: cStr))
            }
            tinyasr_session_free(session)
            self.session = nil
        }

        isRecording = false
        statusMessage = "Dictado finalizado"
        saveTextForKeyboard(fullText)
    }

    func saveTextForKeyboard(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let defaults = UserDefaults(suiteName: appGroupID) {
            defaults.set(trimmed, forKey: "pendingDictationText")
            defaults.set(Date().timeIntervalSince1970, forKey: "dictationTimestamp")
        }
    }

    /// Transcribe un archivo de audio en segundo plano (no bloquea la UI),
    /// publicando el progreso en `transcriptionProgress`.
    func transcribeAudioFile(url: URL) async {
        guard let models, !isTranscribingFile else {
            if models == nil { errorMessage = "El modelo tinyasr no está cargado." }
            return
        }
        errorMessage = nil
        statusMessage = "Transcribiendo audio…"
        committedText = ""
        partialText = ""
        isTranscribingFile = true
        transcriptionProgress = 0
        defer { isTranscribingFile = false }

        let (progressStream, progressContinuation) = AsyncStream<Double>.makeStream()
        let targetFormat = self.targetFormat
        let language = selectedLanguage
        let work = Task.detached(priority: .userInitiated) { () -> Result<[String], Error> in
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            do {
                var errBuf = [CChar](repeating: 0, count: 512)
                guard let fileSession = tinyasr_session_new(models, language, nil, 0, 0, &errBuf, errBuf.count) else {
                    throw NSError(domain: "TinyASR", code: 1, userInfo: [NSLocalizedDescriptionKey: "No se pudo iniciar sesión: \(String(cString: errBuf))"])
                }
                defer { tinyasr_session_free(fileSession) }

                let audioFile = try AVAudioFile(forReading: url)
                let inputFormat = audioFile.processingFormat
                guard let audioConverter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
                    throw NSError(domain: "TinyASR", code: 2, userInfo: [NSLocalizedDescriptionKey: "No se pudo convertir el formato del audio."])
                }
                let chunkFrames: AVAudioFrameCount = 4096
                guard let readBuffer = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: chunkFrames) else {
                    throw NSError(domain: "TinyASR", code: 3, userInfo: [NSLocalizedDescriptionKey: "No se pudo crear el búfer de lectura."])
                }
                var events: [String] = []
                let totalFrames = max(1, audioFile.length)
                while audioFile.framePosition < audioFile.length {
                    try audioFile.read(into: readBuffer, frameCount: chunkFrames)
                    if readBuffer.frameLength == 0 { break }
                    let ratio = 16000.0 / inputFormat.sampleRate
                    let outCapacity = AVAudioFrameCount(Double(readBuffer.frameLength) * ratio) + 64
                    guard let outBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outCapacity) else { continue }
                    var convError: NSError?
                    var inputProvided = false
                    audioConverter.convert(to: outBuffer, error: &convError) { _, outStatus in
                        if inputProvided { outStatus.pointee = .noDataNow; return nil }
                        inputProvided = true
                        outStatus.pointee = .haveData
                        return readBuffer
                    }
                    if convError == nil, outBuffer.frameLength > 0, let floatData = outBuffer.floatChannelData?[0],
                       let cStr = tinyasr_session_push(fileSession, floatData, Int(outBuffer.frameLength)) {
                        events.append(String(cString: cStr))
                    }
                    progressContinuation.yield(min(1, Double(audioFile.framePosition) / Double(totalFrames)))
                }
                if let cStr = tinyasr_session_finish(fileSession) {
                    events.append(String(cString: cStr))
                }
                progressContinuation.yield(1)
                progressContinuation.finish()
                return .success(events)
            } catch {
                progressContinuation.finish()
                return .failure(error)
            }
        }
        for await progress in progressStream {
            transcriptionProgress = progress
        }
        switch await work.value {
        case .success(let events):
            events.forEach { parseEvents(jsonString: $0) }
            statusMessage = "Audio transcrito"
        case .failure(let error):
            errorMessage = "Error al leer el audio: \(error.localizedDescription)"
            statusMessage = "Error al transcribir"
        }
    }

    /// Si la Share Extension dejó un audio en el App Group (Inbox/), lo transcribe y lo borra.
    func processPendingSharedAudio() async {
        guard !isTranscribingFile,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else { return }
        let inbox = container.appendingPathComponent("Inbox", isDirectory: true)
        let audioExtensions: Set<String> = ["m4a", "mp3", "wav", "aac", "aiff", "aif", "caf", "mp4", "mov", "flac", "ogg"]
        guard let files = try? FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]),
              let pending = files
                .filter({ audioExtensions.contains($0.pathExtension.lowercased()) })
                .sorted(by: {
                    let d1 = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                    let d2 = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                    return d1 < d2
                })
                .first
        else { return }
        statusMessage = "Audio recibido, transcribiendo…"
        await transcribeAudioFile(url: pending)
        try? FileManager.default.removeItem(at: pending)
    }

    private nonisolated func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        Task { @MainActor in
            guard let converter = self.converter,
                  let session = self.session,
                  self.isRecording else { return }

            let ratio = 16000.0 / buffer.format.sampleRate
            let outCapacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 64
            guard let outBuffer = AVAudioPCMBuffer(pcmFormat: self.targetFormat, frameCapacity: outCapacity) else { return }

            var error: NSError?
            var inputProvided = false
            converter.convert(to: outBuffer, error: &error) { _, outStatus in
                if inputProvided {
                    outStatus.pointee = .noDataNow
                    return nil
                }
                inputProvided = true
                outStatus.pointee = .haveData
                return buffer
            }

            guard error == nil,
                  outBuffer.frameLength > 0,
                  let floatData = outBuffer.floatChannelData?[0] else { return }

            if let cStr = tinyasr_session_push(session, floatData, Int(outBuffer.frameLength)) {
                self.parseEvents(jsonString: String(cString: cStr))
            }
        }
    }

    private func parseEvents(jsonString: String) {
        guard let data = jsonString.data(using: .utf8),
              let events = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return }

        for event in events {
            guard let type = event["type"] as? String else { continue }
            switch type {
            case "commit":
                if let words = event["words"] as? [[String: Any]] {
                    let text = words.compactMap { $0["text"] as? String }.joined(separator: " ")
                    if !text.isEmpty {
                        committedText = committedText.isEmpty ? text : "\(committedText) \(text)"
                        partialText = ""
                    }
                }
            case "replace":
                if let words = event["words"] as? [[String: Any]] {
                    committedText = words.compactMap { $0["text"] as? String }.joined(separator: " ")
                    partialText = ""
                }
            case "partial":
                let openWords = (event["open"] as? [[String: Any]])?.compactMap { $0["text"] as? String } ?? []
                let tailWords = (event["tail"] as? [[String: Any]])?.compactMap { $0["text"] as? String } ?? []
                partialText = (openWords + tailWords).joined(separator: " ")
            default:
                break
            }
        }
    }
}
