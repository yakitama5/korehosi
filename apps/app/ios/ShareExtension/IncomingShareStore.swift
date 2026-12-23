import Foundation

/// 共有された内容を、本体が受け取るまで App Group に保持する。
/// 本体と Share Extension の両方で使う。
///
/// 契約は documents/adr/0001-external-share-receiving.md を参照。
struct IncomingShareStore {
  struct Entry: Codable {
    let receivedAt: Int64
    let text: String
    var isImage: Bool? = nil
    var imageError: String? = nil
  }

  struct Pending {
    let id: String
    let receivedAt: Int64
    let text: String
    let isImage: Bool
    /// 取得のたびに組み立てる。コンテナの場所は変わり得る。
    let imagePath: String?
    let imageError: String?
  }

  private static let maxEntries = 10
  private static let maxImageBytes = 10 * 1024 * 1024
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
    try write(
      id: UUID().uuidString,
      entry: Entry(receivedAt: now, text: Self.truncate(text)))
  }

  /// 画像は復号せずにコピーする。上限以上の大きさは、コピーせずに理由を残す。
  func addImage(at source: URL, text: String, now: Int64 = currentMillis()) throws {
    let id = UUID().uuidString
    try createDirectory()
    var error: String?
    do {
      let size = try source.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? Int.max
      if size >= Self.maxImageBytes {
        error = "too_large"
      } else {
        try FileManager.default.copyItem(at: source, to: imageFile(id: id))
      }
    } catch {
      try? FileManager.default.removeItem(at: imageFile(id: id))
      throw error
    }
    do {
      try write(
        id: id,
        entry: Entry(
          receivedAt: now, text: Self.truncate(text), isImage: true, imageError: error))
    } catch {
      try? FileManager.default.removeItem(at: imageFile(id: id))
      throw error
    }
  }

  /// 期限切れと読めない内容を削除して、残りを受信時刻の昇順で返す
  func pending(now: Int64 = currentMillis()) -> [Pending] {
    var entries: [Pending] = []
    for url in files() {
      let id = url.deletingPathExtension().lastPathComponent
      guard
        let data = try? Data(contentsOf: url),
        let entry = try? JSONDecoder().decode(Entry.self, from: data),
        now - entry.receivedAt <= Self.lifetimeMillis
      else {
        try? FileManager.default.removeItem(at: url)
        try? FileManager.default.removeItem(at: imageFile(id: id))
        continue
      }
      let isImage = entry.isImage == true
      entries.append(
        Pending(
          id: id,
          receivedAt: entry.receivedAt,
          text: entry.text,
          isImage: isImage,
          imagePath: isImage && entry.imageError == nil ? imageFile(id: id).path : nil,
          imageError: entry.imageError))
    }
    return entries.sorted { $0.receivedAt < $1.receivedAt }
  }

  func remove(id: String) {
    // パスを組み立てる前に、採番した形式かを確認する
    guard UUID(uuidString: id) != nil else {
      return
    }
    try? FileManager.default.removeItem(at: file(id: id))
    try? FileManager.default.removeItem(at: imageFile(id: id))
  }

  func clear() {
    try? FileManager.default.removeItem(at: directory)
  }

  private func createDirectory() throws {
    try FileManager.default.createDirectory(
      at: directory, withIntermediateDirectories: true)
  }

  private func write(id: String, entry: Entry) throws {
    try createDirectory()

    // 追加する1件を含めて上限に収める
    let entries = pending(now: entry.receivedAt)
    for old in entries.prefix(max(entries.count - Self.maxEntries + 1, 0)) {
      remove(id: old.id)
    }

    let data = try JSONEncoder().encode(entry)
    try data.write(to: file(id: id), options: .atomic)
  }

  private func imageFile(id: String) -> URL {
    directory.appendingPathComponent("\(id).img")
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
