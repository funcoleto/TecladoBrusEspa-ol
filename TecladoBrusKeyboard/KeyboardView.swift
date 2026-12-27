import SwiftUI
import Combine

enum KeyboardPage {
    case letters
    case numbers
    case symbols
    case accents
    case emoji
}

final class KeyboardState: ObservableObject {
    @Published var voiceText: String = ""
    @Published var isShifted: Bool = false
    @Published var page: KeyboardPage = .letters
}

struct KeyboardView: View {
    @ObservedObject var state: KeyboardState

    let onInsertText: (String) -> Void
    let onDeleteBackward: () -> Void
    let onNextKeyboard: () -> Void
    let onStartVoice: () -> Void
    let onCommitVoiceField: () -> Void
    let onDismissKeyboard: () -> Void

    private let numberRow = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
    private let spanishRow1 = ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"]
    private let spanishRow2 = ["a", "s", "d", "f", "g", "h", "j", "k", "l", "ñ"]
    private let spanishRow3 = ["z", "x", "c", "v", "b", "n", "m"]

    // Página 123 (como en teclado iOS)
    private let numSymbolRow1 = ["-", "/", ":", ";", "(", ")", "€", "&", "@", "\""]
    private let numSymbolRow2 = [".", ",", "?", "!", "'"]

    // Página #+= (como en teclado iOS)
    private let moreSymbolRow1 = ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="]
    private let moreSymbolRow2 = ["_", "\\", "|", "~", "<", ">", "$", "£", "¥", "•"]

    // Página de tildes y signos españoles
    private let accentRow1 = ["á", "é", "í", "ó", "ú", "ü", "¿", "¡", "«", "»"]
    private let accentRow2 = ["Á", "É", "Í", "Ó", "Ú", "Ü", "°", "·", "—", "…"]

    private let emojis = [
        "😀", "😂", "🥹", "😊", "😍", "🥰", "😘", "😎", "🤩", "🥳",
        "😅", "😭", "😡", "🤔", "🤗", "😴", "🤯", "🙄", "😬", "😇",
        "👍", "👎", "👏", "🙌", "🙏", "🤝", "💪", "✌️", "👌", "❤️",
        "🔥", "✨", "🎉", "💯", "⭐", "⚡", "💬", "👀", "🎶", "☕️"
    ]

    var body: some View {
        VStack(spacing: 6) {
            // 5.ª fila: Botón OK a la izquierda + Campo de texto + botón tinyasr a la derecha
            HStack(spacing: 8) {
                Button {
                    onDismissKeyboard()
                } label: {
                    Text("OK")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.primary)
                }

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

            if state.page == .emoji {
                emojiGrid
            } else {
                standardKeys
            }

            // Fila inferior: 123/ABC, Emoji, Globo, áéí, Espacio, Intro
            HStack(spacing: 5) {
                Button {
                    state.page = (state.page == .letters) ? .numbers : .letters
                } label: {
                    Text(state.page == .letters ? "123" : "ABC")
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 44, height: 40)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                Button {
                    state.page = (state.page == .emoji) ? .letters : .emoji
                } label: {
                    Image(systemName: state.page == .emoji ? "keyboard" : "face.smiling")
                        .font(.system(size: 16))
                        .frame(width: 38, height: 40)
                        .background(state.page == .emoji ? Color.accentColor.opacity(0.25) : Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                Button {
                    state.page = (state.page == .accents) ? .letters : .accents
                } label: {
                    Text("áéí")
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 36, height: 40)
                        .background(state.page == .accents ? Color.accentColor.opacity(0.25) : Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                Button {
                    onNextKeyboard()
                } label: {
                    Image(systemName: "globe")
                        .font(.system(size: 16))
                        .frame(width: 36, height: 40)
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
                        .frame(width: 60, height: 40)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
        }
        .background(Color(.systemGray5))
    }

    @ViewBuilder
    private var standardKeys: some View {
        // 4.ª fila: Números arriba (o símbolos superiores en #+=)
        HStack(spacing: 4) {
            let row = (state.page == .symbols) ? moreSymbolRow1 : numberRow
            ForEach(row, id: \.self) { key in
                keyButton(title: key) {
                    onInsertText(key)
                }
            }
        }
        .padding(.horizontal, 4)

        // 3.ª fila
        HStack(spacing: 4) {
            let keys: [String] = {
                switch state.page {
                case .letters: return spanishRow1
                case .numbers: return numSymbolRow1
                case .symbols: return moreSymbolRow2
                case .accents: return accentRow1
                case .emoji: return []
                }
            }()
            ForEach(keys, id: \.self) { key in
                let label = (state.isShifted && state.page == .letters) ? key.uppercased() : key
                keyButton(title: label) {
                    onInsertText(label)
                    if state.isShifted { state.isShifted = false }
                }
            }
        }
        .padding(.horizontal, 4)

        // 2.ª fila (incluye Ñ en letras)
        HStack(spacing: 4) {
            if state.page == .letters {
                ForEach(spanishRow2, id: \.self) { key in
                    let label = state.isShifted ? key.uppercased() : key
                    keyButton(title: label) {
                        onInsertText(label)
                        if state.isShifted { state.isShifted = false }
                    }
                }
            } else if state.page == .accents {
                ForEach(accentRow2, id: \.self) { key in
                    keyButton(title: key) {
                        onInsertText(key)
                    }
                }
            } else {
                // En numbers y symbols, fila 2 tiene . , ? ! ' con botón #+= / 123 a la izquierda y borrar a la derecha
                Button {
                    state.page = (state.page == .numbers) ? .symbols : .numbers
                } label: {
                    Text(state.page == .numbers ? "#+=" : "123")
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 44, height: 40)
                        .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                        .foregroundStyle(.primary)
                }

                ForEach(numSymbolRow2, id: \.self) { key in
                    keyButton(title: key) {
                        onInsertText(key)
                    }
                }

                deleteButton
            }
        }
        .padding(.horizontal, 4)

        // 1.ª fila: Shift + letras + Borrar (solo en letters / accents)
        if state.page == .letters || state.page == .accents {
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

                ForEach(spanishRow3, id: \.self) { key in
                    let label = (state.isShifted && state.page == .letters) ? key.uppercased() : key
                    keyButton(title: label) {
                        onInsertText(label)
                        if state.isShifted { state.isShifted = false }
                    }
                }

                deleteButton
            }
            .padding(.horizontal, 4)
        }
    }

    private var emojiGrid: some View {
        VStack(spacing: 4) {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 6) {
                    ForEach(emojis, id: \.self) { emoji in
                        Button {
                            onInsertText(emoji)
                        } label: {
                            Text(emoji)
                                .font(.system(size: 26))
                                .frame(maxWidth: .infinity, minHeight: 36)
                        }
                    }
                }
                .padding(.horizontal, 6)
            }
            .frame(height: 170)

            HStack {
                Spacer()
                deleteButton
            }
            .padding(.horizontal, 6)
        }
    }

    private var deleteButton: some View {
        Button {
            onDeleteBackward()
        } label: {
            Image(systemName: "delete.left")
                .font(.system(size: 16, weight: .medium))
                .frame(width: 42, height: 40)
                .background(Color(.systemGray3), in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(.primary)
        }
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
