import SwiftUI

struct ContentView: View {
    @ObservedObject var asrManager: TinyASRManager
    @State private var testText = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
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

                ScrollView {
                    Text(asrManager.fullText.isEmpty ? "Pulsa el botón para dictar en español..." : asrManager.fullText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .frame(minHeight: 140)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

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
        }
    }
}
