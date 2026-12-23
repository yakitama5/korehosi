import UIKit
import UniformTypeIdentifiers

/// 共有された URL やテキストを App Group に保留する。
///
/// 通信、本体の起動、内容のログ出力はしない。
final class ShareViewController: UIViewController {
  private let messageLabel = UILabel()
  private let primaryButton = UIButton(type: .system)
  private let cancelButton = UIButton(type: .system)
  private var saved = false
  private var cancelled = false

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground

    messageLabel.numberOfLines = 0
    messageLabel.textAlignment = .center
    messageLabel.font = .preferredFont(forTextStyle: .body)
    messageLabel.adjustsFontForContentSizeCategory = true
    messageLabel.text = localized("prompt")

    primaryButton.setTitle(localized("continue"), for: .normal)
    primaryButton.titleLabel?.font = .preferredFont(forTextStyle: .headline)
    primaryButton.addTarget(self, action: #selector(onPrimary), for: .touchUpInside)

    cancelButton.setTitle(localized("cancel"), for: .normal)
    cancelButton.addTarget(self, action: #selector(onCancel), for: .touchUpInside)

    let stack = UIStackView(
      arrangedSubviews: [messageLabel, primaryButton, cancelButton])
    stack.axis = .vertical
    stack.spacing = 24
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    let guide = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      stack.centerYAnchor.constraint(equalTo: guide.centerYAnchor),
      stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 24),
      stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -24),
    ])
  }

  @objc private func onPrimary() {
    if saved {
      extensionContext?.completeRequest(returningItems: nil)
      return
    }
    // 読み込みが終わらない場合に閉じられるよう、キャンセルは有効のままにする
    primaryButton.isEnabled = false
    if let provider = imageProvider() {
      // 画像と一緒に渡されたURLやテキストも保留する
      loadText { [weak self] text in
        self?.loadImage(provider, text: text ?? "")
      }
    } else {
      loadText { [weak self] text in
        DispatchQueue.main.async {
          self?.save { store in
            guard let text = text else {
              return false
            }
            try store.add(text: text)
            return true
          }
        }
      }
    }
  }

  @objc private func onCancel() {
    cancelled = true
    extensionContext?.cancelRequest(
      withError: NSError(domain: NSCocoaErrorDomain, code: NSUserCancelledError))
  }

  private func save(_ action: (IncomingShareStore) throws -> Bool) {
    // キャンセルした場合は何も書かない
    if cancelled {
      return
    }
    saved = write(action)
    primaryButton.isEnabled = true
    if saved {
      messageLabel.text = localized("saved")
      primaryButton.setTitle(localized("close"), for: .normal)
      cancelButton.isHidden = true
    } else {
      messageLabel.text = localized("failed")
    }
  }

  private func write(_ action: (IncomingShareStore) throws -> Bool) -> Bool {
    guard
      // 本体の bundle ID は、末尾の Extension 名を除いたもの
      let identifier = Bundle.main.bundleIdentifier,
      let dot = identifier.lastIndex(of: "."),
      let store = IncomingShareStore(appBundleIdentifier: String(identifier[..<dot]))
    else {
      return false
    }
    do {
      return try action(store)
    } catch {
      return false
    }
  }

  private func imageProvider() -> NSItemProvider? {
    let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    return items.flatMap { $0.attachments ?? [] }.first {
      $0.hasItemConformingToTypeIdentifier(UTType.image.identifier)
    }
  }

  /// 渡されるファイルはコールバックを抜けると消えるため、その中でコピーする
  private func loadImage(_ provider: NSItemProvider, text: String) {
    provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) {
      [weak self] url, _ in
      let copy = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString)
      let copied =
        url.map { (try? FileManager.default.copyItem(at: $0, to: copy)) != nil } ?? false
      DispatchQueue.main.async {
        self?.save { store in
          guard copied else {
            return false
          }
          try store.addImage(at: copy, text: text)
          return true
        }
        try? FileManager.default.removeItem(at: copy)
      }
    }
  }

  /// URL の添付を優先し、なければテキストを読む
  private func loadText(completion: @escaping (String?) -> Void) {
    let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
    let providers = items.flatMap { $0.attachments ?? [] }
    let plainText = {
      guard
        let provider = providers.first(where: {
          $0.hasItemConformingToTypeIdentifier(UTType.plainText.identifier)
        })
      else {
        completion(nil)
        return
      }
      provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) { item, _ in
        completion(item as? String)
      }
    }

    guard
      let provider = providers.first(where: {
        $0.hasItemConformingToTypeIdentifier(UTType.url.identifier)
      })
    else {
      plainText()
      return
    }
    provider.loadItem(forTypeIdentifier: UTType.url.identifier) { item, _ in
      if let url = item as? URL, ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
        completion(url.absoluteString)
      } else {
        plainText()
      }
    }
  }

  private func localized(_ key: String) -> String {
    NSLocalizedString(key, comment: "")
  }
}
