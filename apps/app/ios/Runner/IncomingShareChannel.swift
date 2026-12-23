import Flutter

/// Share Extension が保留した内容を Flutter へ渡す。
///
/// 契約は documents/adr/0001-external-share-receiving.md を参照。
/// 合図は送らず、Flutter が起動時と前面復帰時に取得する。
enum IncomingShareChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "korehosi/incoming_share", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      // App Group が使えない場合は、何も保留していない扱いにする
      let store = Bundle.main.bundleIdentifier.flatMap {
        IncomingShareStore(appBundleIdentifier: $0)
      }
      switch call.method {
      case "getPending":
        let entries = store?.pending() ?? []
        result(
          entries.map { entry -> [String: Any] in
            var value: [String: Any] = [
              "v": 1,
              "kind": entry.isImage ? "image" : "text",
              "id": entry.id,
              "receivedAt": entry.receivedAt,
              "source": "ios_share_extension",
              "text": entry.text,
            ]
            value["imagePath"] = entry.imagePath
            value["imageError"] = entry.imageError
            return value
          })
      case "ack":
        if let arguments = call.arguments as? [String: Any],
          let id = arguments["id"] as? String
        {
          store?.remove(id: id)
        }
        result(nil)
      case "clear":
        store?.clear()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
