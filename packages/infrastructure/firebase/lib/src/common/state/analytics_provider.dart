import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analytics_provider.g.dart';

/// Firebase Analytics
/// テスト時にDIすることを考慮して、Providerとして定義
@Riverpod(keepAlive: true)
FirebaseAnalytics analytics(Ref ref) => kIsWeb
    ? FirebaseAnalytics.instanceFor(
        app: Firebase.app(),
        // 自動のpage_viewや`page_location`にIDを含むpathを送らせない
        webOptions: {'send_page_view': false, 'page_location': Uri.base.origin},
      )
    : FirebaseAnalytics.instance;
