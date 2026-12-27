import SwiftUI
import Combine

final class KeyboardState: ObservableObject {
    @Published var voiceText: String = ""
    @Published var isShifted: Bool = false
    @Published var isSymbols: Bool = false
}

struct KeyboardView: View {
    @ObservedObject var state: KeyboardState

    let onInsertText: (String) -> Void
    let onDeleteBackward: () -> Void
    let onNextKeyboard: () -> Void
    let onStartVoice: () -> Void
    let onCommitVoiceField: () -> Void

    private let numberRow = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let spanishRow1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let spanishRow2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ñ"]
    private let spanishRow3 = ["z", "x", "c", "v", "b", "n", "m"]

    private let symbolRow1 = ["á", "é", "í", "ó", "ú", "ü", "¿", "¡", "(", ")"]
    private let symbolRow2 = ["-", "/", ":", ";", "$", "&", "@", "\"", ".", ","]
    private let symbolRow3 = ["!", "?", "'", "#", "%", "*", "+"]

    var body: some View {
        VStack(spacing: 6) {
            // 5.ª fila: Campo de texto a la izquierda + botón tinyasr a la derecha
            HStack(spacing: 8) {
                TextField("Texto de voz (tinyasr)...", text: $state.voiceText)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 14))
                    .frame(maxWidth: .infinity)

                if !state.voiceText.isEmpty {
                    Button {
                        onCommitVoiceField()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(.green)
                    }
                }

                Button {
                    onStartVoice()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "mic.fill")
                        Text("Voz")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)

            // 4.ª fila: Números arriba
            HStack(spacing: 4) {
                ForEach(numberRow, id: \.self) { num in
                    keyButton(title: num) {
                        onInsertText(num)
                    }
                }
            }
            .padding(.horizontal, 4)

            // 3.ª fila
            HStack(spacing: 4) {
                let keys = state.isSymbols ? symbolRow1 : spanishRow1
                ForEach(keys, id: \.self) { key in
                    let label = state.isShifted && !state.isSymbols ? key.uppercased() : key
                    keyButton(title: label) {
                        onInsertText(label)
                        if state.isShifted { state.isShifted = false }
                    }
                }
            }
            .padding(.horizontal, 4)

            // 2.ª fila (incluye Ñ)
            HStack(spacing: 4) {
                let keys = state.isSymbols ? symbolRow2 : spanishRow2
                ForEach(keys, id: \.self) { key in
                    let label = state.isShifted && !state.isSymbols ? key.uppercased() : key
                    keyButton(title: label) {
                        onInsertText(label)
                        if state.isShifted { state.isShifted = false }
                    }
                }
            }
            .padding(.horizontal, 4)

            // 1.ª fila: Shift + letras + Borrar
            HStack(spacing: 4) {
                Button {
                    state.isShifted.toggle()
                } label: {
                    Image(systemName: state.isShifted ? "shift.fill" : "shift")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 38, height: 40)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                let keys = state.isSymbols ? symbolRow3 : spanishRow3
                ForEach(keys, id: \.self) { key in
                    let label = state.isShifted && !state.isSymbols ? key.uppercased() : key
                    keyButton(title: label) {
                        onInsertText(label)
                        if state.isShifted { state.isShifted = false }
                    }
                }

                Button {
                    onDeleteBackward()
                } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 38, height: 40)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, 4)

            // Fila inferior: Símbolos/Acentos, Idioma, Espacio, Intro
            HStack(spacing: 6) {
                Button {
                    state.isSymbols.toggle()
                } label: {
                    Text(state.isSymbols ? "ABC" : "áéí")
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 48, height: 40)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                Button {
                    onNextKeyboard()
                } label: {
                    Image(systemName: "globe")
                        .font(.system(size: 16))
                        .frame(width: 42, height: 40)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                Button {
                    onInsertText(" ")
                } label: {
                    Text("Espacio")
                        .font(.system(size: 15))
                        .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40)
                        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                Button {
                    onInsertText("\n")
                } label: {
                    Text("Intro")
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 68, height: 40)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
        .background(Color(.systemGray5))
    }

    private func keyButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 19, weight: .regular))
                .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(.primary)
                .shadow(color: .black.opacity(0.12), radius: 0.5, y: 1)
        }
    }
}
