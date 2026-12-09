import SwiftUI
import UIKit

final class KeyboardViewController: UIInputViewController {
    private let store = ClipboardStore()
    private var hostingController: UIHostingController<KeyboardRootView>?
    private var heightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()

        let actions = KeyboardActions(
            insert: { [weak self] text in
                self?.textDocumentProxy.insertText(text)
            },
            deleteBackward: { [weak self] in
                self?.textDocumentProxy.deleteBackward()
            },
            nextKeyboard: { [weak self] in
                self?.advanceToNextInputMode()
            }
        )

        let root = KeyboardRootView(
            store: store,
            actions: actions,
            fullAccessCheck: { [weak self] in self?.hasFullAccess ?? false }
        )

        let host = UIHostingController(rootView: root)
        host.view.backgroundColor = .clear

        addChild(host)
        view.addSubview(host.view)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        host.didMove(toParent: self)

        hostingController = host
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        store.reload()
        captureClipboardIfPossible()
    }

    override func updateViewConstraints() {
        if heightConstraint == nil {
            let constraint = view.heightAnchor.constraint(equalToConstant: 300)
            constraint.priority = UILayoutPriority(999)
            constraint.isActive = true
            heightConstraint = constraint
        }
        super.updateViewConstraints()
    }

    private func captureClipboardIfPossible() {
        guard hasFullAccess,
              let text = UIPasteboard.general.string?
                .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }
        store.add(text)
    }
}
