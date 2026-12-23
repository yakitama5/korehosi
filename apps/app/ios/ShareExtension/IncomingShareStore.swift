import Foundation

/// 共有された内容を、本体が受け取るまで App Group に保持する。
/// 本体と Share Extension の両方で使う。
///
/// 契約は documents/adr/0001-external-share-receiving.md を参照。
struct IncomingShareStore {
  struct Entry: Codable {
    let receivedAt: Int64
    let text: String
  }

  private static let maxEntries = 10
  private static let maxTextLength = 8193
  private static let lifetimeMillis: Int64 = 24 * 60 * 60 * 1000

  private let directory: URL

  /// App Group が使えない場合は nil
  init?(appBundleIdentifier: String) {
    guard
      let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: "group.\(appBundleIdentifier)")
    else {
      return nil
    }
    directory = container.appendingPathComponent("IncomingShare", isDirectory: true)
  }

  static func currentMillis() -> Int64 {
    Int64(Date().timeIntervalSince1970 * 1000)
  }

  /// 受信ごとに別のファイルへ書くため、前の受信は上書きしない
  func add(text: String, now: Int64 = currentMillis()) throws {
    try FileManager.default.createDirectory(
      at: directory, withIntermediateDirectories: true)

    // 追加する1件を含めて上限に収める
    let entries = pending(now: now)
    for entry in entries.prefix(max(entries.count - Self.maxEntries + 1, 0)) {
      remove(id: entry.id)
    }

    let data = try JSONEncoder().encode(
      Entry(receivedAt: now, text: Self.truncate(text)))
    try data.write(to: file(id: UUID().uuidString), options: .atomic)
  }

  /// 期限切れと読めない内容を削除して、残りを受信時刻の昇順で返す
  func pending(now: Int64 = currentMillis()) -> [(id: String, receivedAt: Int64, text: String)] {
    var entries: [(id: String, receivedAt: Int64, text: String)] = []
    for url in files() {
      guard
        let data = try? Data(contentsOf: url),
        let entry = try? JSONDecoder().decode(Entry.self, from: data),
        now - entry.receivedAt <= Self.lifetimeMillis
      else {
        try? FileManager.default.removeItem(at: url)
        continue
      }
      entries.append(
        (url.deletingPathExtension().lastPathComponent, entry.receivedAt, entry.text))
    }
    return entries.sorted { $0.receivedAt < $1.receivedAt }
  }

  func remove(id: String) {
    // パスを組み立てる前に、採番した形式かを確認する
    guard UUID(uuidString: id) != nil else {
      return
    }
    try? FileManager.default.removeItem(at: file(id: id))
  }

  func clear() {
    try? FileManager.default.removeItem(at: directory)
  }

  private func file(id: String) -> URL {
    directory.appendingPathComponent("\(id).json")
  }

  private func files() -> [URL] {
    let urls = try? FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil)
    return (urls ?? []).filter { $0.pathExtension == "json" }
  }

  /// 超過を Dart が判別できる長さを残し、サロゲートペアは割らない
  private static func truncate(_ text: String) -> String {
    let source = text as NSString
    if source.length <= maxTextLength {
      return text
    }
    let splitsPair = UTF16.isLeadSurrogate(source.character(at: maxTextLength - 1))
    return source.substring(to: splitsPair ? maxTextLength + 1 : maxTextLength)
  }
}
