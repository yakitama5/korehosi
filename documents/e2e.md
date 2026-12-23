# End-to-end tests

Patrol drives the Flutter UI and native platform UI. Install the CLI version
compatible with the `patrol` package before running the suite. Use the Flutter
SDK selected by `.fvmrc`; the CLI and application must use the same Dart SDK:

```sh
export PATH="$PWD/.fvm/flutter_sdk/bin:$HOME/.pub-cache/bin:$PATH"
dart pub global activate patrol_cli 4.10.0
patrol doctor
```

Run tests from `apps/app`. The smoke test boots the development app with the
supplied compile-time configuration:

```sh
patrol test \
  --target patrol_test/app_smoke_test.dart \
  --dart-define-from-file dart_defines/dev.json
```

For emulator-backed tests, start Firebase Emulator Suite from the repository
root in a separate terminal:

```sh
firebase emulators:start --project family-wish-list-ad3c7-dev \
  --only auth,firestore,functions,storage
```

The critical-path test covers anonymous onboarding, required item-name
validation, item create/edit/delete, and returning to the app from the home
screen. It requires `useFirebaseEmulators=true` before application startup.
The test fixes the Flutter device locale to Japanese before initialization so
text selectors work on English-language CI simulators, then restores it.
It also inspects the repository's Functions callable through the SDK's public
testing API to verify its emulator origin and region, without invoking a
handler that requires App Check or may access external services.
The test explicitly signs out because iOS Keychain credentials can survive an
uninstall; it does **not** reset the Auth or Firestore emulator server. Start
fresh emulators without imported data, or clear only the local test data before
a repeat run:

```sh
curl --fail --request DELETE \
  http://127.0.0.1:9099/emulator/v1/projects/family-wish-list-ad3c7-dev/accounts
curl --fail --request DELETE \
  'http://127.0.0.1:8080/emulator/v1/projects/family-wish-list-ad3c7-dev/databases/(default)/documents'
```

Then run the critical path from `apps/app` with the checked-in development
configuration:

```sh
patrol test \
  --target patrol_test/critical_flow_test.dart \
  --uninstall --full-isolation \
  --dart-define-from-file ../../.github/e2e_dart_defines.json \
  --dart-define useFirebaseEmulators=true
```

Android emulators use `10.0.2.2` to reach the host by default. A USB-connected
physical Android device instead needs reverse forwarding and an explicit host.
Select its serial from `adb devices -l`, then run from the repository root:

```sh
ANDROID_DEVICE_ID=device-serial
for EMULATOR_PORT in 9099 8080 5001 9199; do
  adb -s "$ANDROID_DEVICE_ID" reverse "tcp:$EMULATOR_PORT" "tcp:$EMULATOR_PORT"
done

cd apps/app
patrol test \
  --device "$ANDROID_DEVICE_ID" \
  --target patrol_test/critical_flow_test.dart \
  --uninstall \
  --dart-define-from-file ../../.github/e2e_dart_defines.json \
  --dart-define useFirebaseEmulators=true \
  --dart-define firebaseEmulatorHost=127.0.0.1
```

The application selects the emulator host before configuring each Firebase SDK
and disables their `automaticHostMapping`. Otherwise FlutterFire rewrites
`127.0.0.1` to `10.0.2.2` on Android, bypassing USB reverse forwarding on a
physical device. This applies to Auth, Firestore, Functions, and Storage.
Functions must configure the same `asia-northeast1` instance used by the
application's provider; emulator settings are scoped to each region instance.

Remove these forwards after testing with `adb -s "$ANDROID_DEVICE_ID" reverse
--remove tcp:PORT` for each of the four ports. The development package is
`com.yakuran.family_wish_list.dev`, separate from the production application.

### Invite flow (not yet run)

`patrol_test/invite_flow_test.dart` covers opening an invite while signed out,
registering, returning to the invite result screen, and cancelling the invite
before registering. It has only been statically analyzed; it has not been run
on a device or simulator, and the CI workflow does not run it (the workflow
targets `critical_flow_test.dart` and expects one successful test).

Run it manually against fresh emulators, the same way as the critical path:

```sh
patrol test \
  --target patrol_test/invite_flow_test.dart \
  --uninstall --full-isolation \
  --dart-define-from-file ../../.github/e2e_dart_defines.json \
  --dart-define useFirebaseEmulators=true
```

The join callable enforces App Check, so a successful join is not exercised.
The test opens the in-app route directly and does not cover Branch links or the
OS link handling. Cold and warm starts for each user state and server response
are covered by `apps/app/test/app/routes/invite_routing_test.dart`, and
concurrent joins by `functions/test/join-group.rules.test.js`.

## 外部共有の端末確認 (未実行)

共有の受信から保存までの流れは、Widgetテスト
(`apps/app/test/app/share/share_acceptance_test.dart`) で固定している。
端末の共有シート、nativeの受け口、OSによる起動は対象外で、次の手順で確認する。
結果は全て未実行。

Android (コマンドは共有シートの代わり。共有シートからの操作も1回は確認する):

```sh
adb shell am start -a android.intent.action.SEND -t text/plain \
  --es android.intent.extra.TEXT 'https://example.com/item' \
  -n <applicationId>/com.yakuran.family_wish_list.MainActivity
```

- cold: `adb shell am force-stop <applicationId>` の後に実行する。
- warm: アプリを前面にした状態で、他のアプリから共有する。
- 背面復帰: アプリを背面にした状態で共有する。

iOS: Share Extension を有効にするまで実行できない
(`documents/ios-share-extension.md`)。有効化の後、Safari の共有シートから
共有し、アプリを開く。

画像1枚の共有は、端末の写真アプリから行う (Android は JPEG・PNG・HEIC、
10MB以上の画像、URL付きの共有。iOS は有効化の後)。

期待する結果: URL・画像入りの作成フォームが1回だけ開き、保存まで完了する。

| OS | 起動 | 登録済み | 未認証 | 未登録 | グループ未選択 | 2グループ |
|---|---|---|---|---|---|---|
| Android | cold | 未実行 | 未実行 | 未実行 | 未実行 | 未実行 |
| Android | warm | 未実行 | 未実行 | 未実行 | 未実行 | 未実行 |
| Android | 背面復帰 | 未実行 | 未実行 | 未実行 | 未実行 | 未実行 |
| iOS | cold | 未実行 | 未実行 | 未実行 | 未実行 | 未実行 |
| iOS | 背面復帰 | 未実行 | 未実行 | 未実行 | 未実行 | 未実行 |

## GitHub Actions

The `Patrol E2E` workflow has a manual trigger only; scheduled runs are
currently disabled. It does not run on pull requests. Runs with
`build_local_simulator=false` and the default `platform=all`
run both iOS and Android critical paths. They upload Patrol and Firebase Emulator
logs, including `firebase-debug.log` and `firestore-debug.log`; an iOS failure
also captures the current simulator screen and Xcode test results.

Both jobs use Node 22, matching the Functions runtime and the locally verified
environment. iOS explicitly connects to `127.0.0.1`, matching the successful
local simulator run. Only the first wait after registration allows 90 seconds:
the recorded CI failure was still loading at the old 20-second deadline and
reached the item list later. Other UI assertions and timeouts remain unchanged.

Android separates the APK build from device test execution, stops Gradle before
launching instrumentation, and uses the same direct Patrol JUnit runner that
passed on the connected physical device. CI requires one successful test;
process exit alone is insufficient. This avoids retaining the build JVM and
Test Orchestrator while the emulator runs. A successful APK build alone does
not establish remote test success; inspect the JUnit and backend-state results.

The Linux job enables KVM permissions using the emulator action's documented
configuration and checks acceleration before boot. It requires acceleration
instead of silently falling back to software CPU emulation: the earlier AVD
reported a system-process ANR before the application was installed. Manual
runs can select `platform=android` or `platform=ios`; the default
covers both. `build_local_simulator=true` selects the iOS artifact build
regardless of that platform choice.

After the UI test succeeds, both jobs run a read-only server-state check:

```sh
python3 .github/scripts/verify_emulator_state.py \
  --verify --output emulator-state.json
```

The helper only contacts `127.0.0.1` Auth/Firestore emulators for the fixed
development project. Within 60 seconds it requires one Auth account, its user
and owned group, matching membership, the Functions-generated participant copy
(including name and age group), and no remaining items after deletion. A missing
participant fails verification even when the Flutter UI succeeds. This catches
the Functions worker load failure found in the earlier CI log. No token or
password fields are saved. The same command without `--verify` captures one
diagnostic snapshot even when the UI test fails; it does not change emulator
data or turn a failed UI test into success.

With `build_local_simulator=true`, the workflow instead builds a normal debug
application for operation in a **local** iOS simulator. It uses the runner's
latest stable Xcode, development Bundle ID, emulator connection settings, and
placeholder environment values. It does not run the critical paths in this
mode or publish an application to a store.

```sh
gh workflow run patrol_e2e.yaml --ref your-branch \
  -f build_local_simulator=true
```

After the build finishes, download its `ios-local-simulator` artifact. The
artifact contains `ios-local-simulator.zip` and `ios-local-simulator.json` with
the source commit, SDK, version, Bundle ID, and archive SHA256. Check the commit
and checksum before installing the app:

```sh
SIMULATOR_BUILD_RUN=run-id
IOS_SIMULATOR_ID=simulator-id
gh run download "$SIMULATOR_BUILD_RUN" --name ios-local-simulator \
  --dir /tmp/korehosi-ios-simulator
ditto -x -k /tmp/korehosi-ios-simulator/ios-local-simulator.zip \
  /tmp/korehosi-ios-simulator/app

xcrun simctl boot "$IOS_SIMULATOR_ID" || true
xcrun simctl bootstatus "$IOS_SIMULATOR_ID" -b
xcrun simctl install "$IOS_SIMULATOR_ID" \
  /tmp/korehosi-ios-simulator/app/Runner.app
xcrun simctl launch --terminate-running-process "$IOS_SIMULATOR_ID" \
  com.yakuran.familyWishList.dev
```

Choose an available simulator using `xcrun simctl list devices available`.
Keep the local Firebase emulators running: this artifact connects to
`127.0.0.1`. The CI build can be used when the local Xcode cannot compile the
selected Firebase SDK; actual launch and UI checks still take place locally.

## Verification scope

Emulator mode keeps the real Firebase Auth, Firestore, Functions, and Storage
SDKs connected to the local Emulator Suite. FCM token acquisition, push
permission requests, and notification-open events are disabled in this mode;
message-document writes still use Firestore. The startup path also skips the
external service initialization used by the production application.

These tests establish only the exercised emulator-backed behavior. They do not
verify production sign-in providers, App Check, APNs/FCM delivery, Branch links,
or RevenueCat billing. A successful artifact build or installation alone does
not establish successful operation on a simulator or device.

For local debugging, run one target with `--verbose`, inspect
`firebase-debug.log`, and use `patrol develop` when iterating on selectors.

The CI Android path uses Patrol's instrumentation runner directly and clears
application data before the test. Local `patrol test` can still use the
project's Test Orchestrator configuration. The configured package and bundle
identifiers target the development application.
