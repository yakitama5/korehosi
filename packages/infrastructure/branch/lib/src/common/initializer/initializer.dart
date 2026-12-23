import 'package:flutter_branch_sdk/flutter_branch_sdk.dart';

final class BranchInitializer {
  BranchInitializer._();

  static Future<void> initialize() async {
    await FlutterBranchSdk.init(
      // SDKのログに招待リンクが出るため、releaseでは出さない
      enableLogging: !const bool.fromEnvironment('dart.vm.product'),
      branchAttributionLevel: BranchAttributionLevel.FULL,
    );
    FlutterBranchSdk.setConsumerProtectionAttributionLevel(
      BranchAttributionLevel.FULL,
    );
  }
}
