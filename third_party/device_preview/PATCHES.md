# Local patch to device_preview 3.0.0

Source: https://pub.dev/packages/device_preview/versions/3.0.0
Upstream: https://github.com/aloisdeniel/flutter_device_preview
License: see `LICENSE`, retained unchanged together with README and CHANGELOG.

Flutter 3.50 added `PlatformDispatcher.resetInternalState`.
`PreviewPlatformDispatcher` implements `PlatformDispatcher`, so the app no
longer compiles. The patch forwards the member to the host dispatcher in
`lib/src/binding/preview_platform_dispatcher.dart`.

Other differences from the published package:

- `doc`, `example`, `extension`, `test`, `tool` and `analysis_options.yaml`
  are not copied. The DevTools extension is therefore not available.
- `screenshots` is removed from `pubspec.yaml`.

Remove this vendor override once an upstream release compiles with the
application's Flutter version.
