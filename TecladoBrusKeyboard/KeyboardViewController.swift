import SwiftUI
import UIKit

final class KeyboardViewController: UIInputViewController {
    private var hostingController: UIHostingController<KeyboardView>?
    private let appGroupID = "group.com.desarrolloswebapp.Teclado-Brus"
    private let state = KeyboardState()

    override func viewDidLoad() {
        super.viewDidLoad()

        let keyboardView = KeyboardView(
            state: state,
            onInsertText: { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            },
            onDeleteBackward: { [weak self] in
                self?.textDocumentProxy.deleteBackward()
            },
            onNextKeyboard: { [weak self] in
                self?.advanceToNextInputMode()
            },
            onStartVoice: { [weak self] in
                self?.openHostAppForDictation()
            },
            onCommitVoiceField: { [weak self] in
                guard let self else { return }
                let text = self.state.voiceText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return }
                self.textDocumentProxy.insertText(text)
                self.state.voiceText = ""
            },
            onDismissKeyboard: { [weak self] in
                self?.dismissKeyboard()
            }
        )

        let hosting = UIHostingController(rootView: keyboardView)
        hosting.view.backgroundColor = .clear
        hosting.view.translatesAutoresizingMaskIntoConstraints = false

        addChild(hosting)
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            hosting.view.heightAnchor.constraint(equalToConstant: 295)
        ])
        hosting.didMove(toParent: self)
        self.hostingController = hosting
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadPendingDictation()
    }

    private func loadPendingDictation() {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let text = defaults.string(forKey: "pendingDictationText"),
              !text.isEmpty else { return }

        state.voiceText = text
        defaults.removeObject(forKey: "pendingDictationText")
    }

    private func openHostAppForDictation() {
        guard let url = URL(string: "tecladobrus://dictate") else { return }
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
