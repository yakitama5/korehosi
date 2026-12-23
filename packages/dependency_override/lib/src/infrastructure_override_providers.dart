import 'package:infrastructure_branch/core.dart';
import 'package:infrastructure_firebase/analyze.dart';
import 'package:infrastructure_firebase/common.dart';
import 'package:infrastructure_firebase/group.dart';
import 'package:infrastructure_firebase/item.dart';
import 'package:infrastructure_firebase/notification.dart';
import 'package:infrastructure_firebase/user.dart';
import 'package:infrastructure_revenue_cat/common.dart';
import 'package:infrastructure_review/core.dart';
import 'package:infrastructure_share/core.dart';
import 'package:infrastructure_shared_preferences/designsystem.dart';
import 'package:infrastructure_shared_preferences/init.dart';
import 'package:infrastructure_shared_preferences/review.dart';
import 'package:infrastructure_shared_preferences/share.dart';
import 'package:infrastructure_shared_preferences/user.dart';
import 'package:infrastructure_url_metadata/core.dart';
import 'package:packages_domain/analyze.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/group.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/notification.dart';
import 'package:packages_domain/review.dart';
import 'package:packages_domain/share.dart';
import 'package:packages_domain/user.dart';
import 'package:riverpod/misc.dart';

Future<List<Override>> initializeInfrastructureProviders() async {
  return <Override>[
    // SharedPreferences
    await initializeSharedPreferencesProvider(),
    userSessionRepositoryProvider.overrideWith(
      SharedPreferenceUserSessionRepository.new,
    ),
    themeRepositoryProvider.overrideWith(SharedPreferencesThemeRepository.new),

    pendingIncomingShareStoreProvider.overrideWith(
      SharedPreferencesPendingIncomingShareStore.new,
    ),

    // 他アプリからの共有
    incomingShareReceiverProvider.overrideWith(
      (ref) => MethodChannelIncomingShareReceiver(),
    ),

    sharedImageStoreProvider.overrideWith((ref) => FileSharedImageStore()),

    // Firebase
    userRepositoryProvider.overrideWith(FirebaseUserRepository.new),
    groupRepositoryProvider.overrideWith(FirebaseGroupRepository.new),
    itemRepositoryProvider.overrideWith(FirebaseItemRepository.new),
    purchaseRepositoryProvider.overrideWith(FirebasePurchaseRepository.new),
    analyzeRepositoryProvider.overrideWith(FirebaseAnalyzeRepository.new),
    storageServiceProvider.overrideWith(FirebaseStorageService.new),
    analyticsServiceProvider.overrideWith(FirebaseAnalyticsService.new),
    messagingServiceProvider.overrideWith(
      const bool.fromEnvironment('useFirebaseEmulators')
          ? FirebaseEmulatorMessagingService.new
          : FirebaseMessagingMessagingService.new,
    ),
    notificationTokenRepositoryProvider.overrideWith(
      FirebaseNotificationTokenRepository.new,
    ),
    appVersionRepositoryProvider.overrideWith(FirebaseAppVersionRepository.new),
    appMaintenanceRepositoryProvider.overrideWith(
      FirebaseAppMaintenanceRepository.new,
    ),

    // 商品ページの読み取り
    urlMetadataServiceProvider.overrideWith((ref) {
      final service = HttpUrlMetadataService();
      ref.onDispose(service.close);
      return service;
    }),

    // Branch
    deepLinkServiceProvider.overrideWith(BranchDeepLinkService.new),

    // ストアのレビュー依頼
    reviewPromptRepositoryProvider.overrideWith(
      SharedPreferencesReviewPromptRepository.new,
    ),
    inAppReviewServiceProvider.overrideWith(StoreInAppReviewService.new),

    // RevenueCat
    appInPurchaseServiceProvider.overrideWith(
      RevenueCatAppInPurchaseService.new,
    ),

    // Mock
    // messagingServiceProvider.overrideWith((ref) => MockMessagingService()),
  ];
}
