///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:packages_application/item.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/designsystem.dart';
import 'package:packages_domain/item.dart';
import 'package:packages_domain/user.dart';
import 'package:slang/generated.dart';

import 'strings.g.dart';

// Path: <root>
class TranslationsEn extends Translations
    with BaseTranslations<AppLocale, Translations> {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  TranslationsEn({
    Map<String, Node>? overrides,
    PluralResolver? cardinalResolver,
    PluralResolver? ordinalResolver,
    TranslationMetadata<AppLocale, Translations>? meta,
  }) : assert(
         overrides == null,
         'Set "translation_overrides: true" in order to enable this feature.',
       ),
       _meta =
           meta ??
           TranslationMetadata(
             locale: AppLocale.en,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ),
       super(
         cardinalResolver: cardinalResolver,
         ordinalResolver: ordinalResolver,
       ) {
    _meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <en>.
  final TranslationMetadata<AppLocale, Translations> _meta;
  @override
  TranslationMetadata<AppLocale, Translations> get $meta => _meta;

  /// Access flat map
  @override
  dynamic operator [](String key) => _meta.getTranslation(key) ?? super[key];

  late final TranslationsEn _root = this; // ignore: unused_field

  @override
  TranslationsEn $copyWith({
    TranslationMetadata<AppLocale, Translations>? meta,
  }) => TranslationsEn(meta: meta ?? this.$meta);

  // Translations
  @override
  late final _Translations$analyze$en analyze = _Translations$analyze$en._(
    _root,
  );
  @override
  late final _Translations$group$en group = _Translations$group$en._(_root);
  @override
  late final _Translations$item$en item = _Translations$item$en._(_root);
  @override
  late final _Translations$settings$en settings = _Translations$settings$en._(
    _root,
  );
  @override
  late final _Translations$user$en user = _Translations$user$en._(_root);
}

// Path: analyze
class _Translations$analyze$en extends Translations$analyze$ja {
  _Translations$analyze$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get hoge => 'hoge';
}

// Path: group
class _Translations$group$en extends Translations$group$ja {
  _Translations$group$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get hoge => 'hoge';
  @override
  late final _Translations$group$common$en common =
      _Translations$group$common$en._(_root);
  @override
  late final _Translations$group$shareLinkPage$en shareLinkPage =
      _Translations$group$shareLinkPage$en._(_root);
}

// Path: item
class _Translations$item$en extends Translations$item$ja {
  _Translations$item$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get hoge => 'hoge';
  @override
  late final _Translations$item$common$en common =
      _Translations$item$common$en._(_root);
  @override
  late final _Translations$item$itemEditPage$en itemEditPage =
      _Translations$item$itemEditPage$en._(_root);
  @override
  late final _Translations$item$purchasePage$en purchasePage =
      _Translations$item$purchasePage$en._(_root);
  @override
  late final _Translations$item$itemsPage$en itemsPage =
      _Translations$item$itemsPage$en._(_root);
  @override
  late final _Translations$item$itemPage$en itemPage =
      _Translations$item$itemPage$en._(_root);
  @override
  late final _Translations$item$reserveSheet$en reserveSheet =
      _Translations$item$reserveSheet$en._(_root);
  @override
  late final _Translations$item$purchaseConflict$en purchaseConflict =
      _Translations$item$purchaseConflict$en._(_root);
  @override
  late final _Translations$item$incomingShare$en incomingShare =
      _Translations$item$incomingShare$en._(_root);
  @override
  late final _Translations$item$duplicate$en duplicate =
      _Translations$item$duplicate$en._(_root);
}

// Path: settings
class _Translations$settings$en extends Translations$settings$ja {
  _Translations$settings$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$settings$settingsPage$en settingsPage =
      _Translations$settings$settingsPage$en._(_root);
  @override
  late final _Translations$settings$wishReminderSettingsPage$en
  wishReminderSettingsPage =
      _Translations$settings$wishReminderSettingsPage$en._(_root);
  @override
  late final _Translations$settings$accountPage$en accountPage =
      _Translations$settings$accountPage$en._(_root);
}

// Path: user
class _Translations$user$en extends Translations$user$ja {
  _Translations$user$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$user$profilePage$en profilePage =
      _Translations$user$profilePage$en._(_root);
  @override
  String get hoge => 'hoge';
}

// Path: group.common
class _Translations$group$common$en extends Translations$group$common$ja {
  _Translations$group$common$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String groupNameTooLong({required int max}) =>
      'Enter up to ${max} characters. Some emoji count as more than one.';
}

// Path: group.shareLinkPage
class _Translations$group$shareLinkPage$en
    extends Translations$group$shareLinkPage$ja {
  _Translations$group$shareLinkPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$group$shareLinkPage$joinedGroupDialog$en
  joinedGroupDialog = _Translations$group$shareLinkPage$joinedGroupDialog$en._(
    _root,
  );
  @override
  late final _Translations$group$shareLinkPage$result$en result =
      _Translations$group$shareLinkPage$result$en._(_root);
  @override
  String get pendingInvite =>
      'You opened an invite link. You will join the group after you sign up.';
}

// Path: item.common
class _Translations$item$common$en extends Translations$item$common$ja {
  _Translations$item$common$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get itemName => 'Item name';
  @override
  String get wanterName => 'Wanted by';
  @override
  String get status => 'Status';
}

// Path: item.itemEditPage
class _Translations$item$itemEditPage$en
    extends Translations$item$itemEditPage$ja {
  _Translations$item$itemEditPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$item$itemEditPage$metadata$en metadata =
      _Translations$item$itemEditPage$metadata$en._(_root);
}

// Path: item.purchasePage
class _Translations$item$purchasePage$en
    extends Translations$item$purchasePage$ja {
  _Translations$item$purchasePage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  late final _Translations$item$purchasePage$purchasePlanDate$en
  purchasePlanDate = _Translations$item$purchasePage$purchasePlanDate$en._(
    _root,
  );
  @override
  late final _Translations$item$purchasePage$sentDate$en sentDate =
      _Translations$item$purchasePage$sentDate$en._(_root);
  @override
  String get reservedByOther =>
      'Only the person who reserved it can edit or release it';
}

// Path: item.itemsPage
class _Translations$item$itemsPage$en extends Translations$item$itemsPage$ja {
  _Translations$item$itemsPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get loadError => 'Couldn\'t load. Please try again.';
  @override
  String get retry => 'Retry';
  @override
  String wanterFilterFormat({required String name}) => 'Wanted by: ${name}';
  @override
  String clearFilters({required int count}) => 'Clear all (${count})';
  @override
  String clearFiltersTooltip({required int count}) =>
      'Clear all applied filters (${count})';
}

// Path: item.itemPage
class _Translations$item$itemPage$en extends Translations$item$itemPage$ja {
  _Translations$item$itemPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get reserve => 'Plan to buy';
}

// Path: item.reserveSheet
class _Translations$item$reserveSheet$en
    extends Translations$item$reserveSheet$ja {
  _Translations$item$reserveSheet$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get detail => 'Enter details';
  @override
  String get success => 'Added to your purchase plans';
}

// Path: item.purchaseConflict
class _Translations$item$purchaseConflict$en
    extends Translations$item$purchaseConflict$ja {
  _Translations$item$purchaseConflict$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Couldn\'t register';
  @override
  String reservedBy({required String name}) =>
      '${name} registered the purchase first.';
  @override
  String get reserved => 'Another member registered the purchase first.';
  @override
  String get reservedByYou => 'You have already reserved this item.';
  @override
  String get unknown =>
      'This item is already reserved. Check the latest status.';
  @override
  String get changed =>
      'The purchase status has changed. Check the latest status.';
  @override
  String get deleted => 'This item has been deleted.';
  @override
  String get showDetail => 'View details';
  @override
  String get backToList => 'Back to list';
}

// Path: item.incomingShare
class _Translations$item$incomingShare$en
    extends Translations$item$incomingShare$ja {
  _Translations$item$incomingShare$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get noUrl => 'The shared content has no URL';
  @override
  String get openAfterEditing =>
      'The shared URL will open after you finish editing';
  @override
  String get selectGroup => 'Choose a group to add to';
  @override
  String get expired => 'The shared URL has expired';
  @override
  late final _Translations$item$incomingShare$resume$en resume =
      _Translations$item$incomingShare$resume$en._(_root);
  @override
  late final _Translations$item$incomingShare$image$en image =
      _Translations$item$incomingShare$image$en._(_root);
  @override
  late final _Translations$item$incomingShare$leave$en leave =
      _Translations$item$incomingShare$leave$en._(_root);
}

// Path: item.duplicate
class _Translations$item$duplicate$en extends Translations$item$duplicate$ja {
  _Translations$item$duplicate$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'An item with the same URL already exists';
  @override
  String wanter({required String name}) => 'Wanted by: ${name}';
  @override
  String get unset => 'Not set';
  @override
  String get showDetail => 'View details';
  @override
  String rest({required int count}) => '${count} more';
  @override
  String get back => 'Back';
  @override
  String get add => 'Add anyway';
}

// Path: settings.settingsPage
class _Translations$settings$settingsPage$en
    extends Translations$settings$settingsPage$ja {
  _Translations$settings$settingsPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Settings';
  @override
  late final _Translations$settings$settingsPage$account$en account =
      _Translations$settings$settingsPage$account$en._(_root);
  @override
  late final _Translations$settings$settingsPage$layout$en layout =
      _Translations$settings$settingsPage$layout$en._(_root);
  @override
  late final _Translations$settings$settingsPage$help$en help =
      _Translations$settings$settingsPage$help$en._(_root);
}

// Path: settings.wishReminderSettingsPage
class _Translations$settings$wishReminderSettingsPage$en
    extends Translations$settings$wishReminderSettingsPage$ja {
  _Translations$settings$wishReminderSettingsPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Wish-date reminders';
  @override
  String get enabled => 'Receive reminders';
  @override
  String get description =>
      'Turn this on only when you want reminder notifications';
  @override
  late final _Translations$settings$wishReminderSettingsPage$timing$en timing =
      _Translations$settings$wishReminderSettingsPage$timing$en._(_root);
  @override
  late final _Translations$settings$wishReminderSettingsPage$audience$en
  audience = _Translations$settings$wishReminderSettingsPage$audience$en._(
    _root,
  );
}

// Path: settings.accountPage
class _Translations$settings$accountPage$en
    extends Translations$settings$accountPage$ja {
  _Translations$settings$accountPage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Account';
  @override
  late final _Translations$settings$accountPage$link$en link =
      _Translations$settings$accountPage$link$en._(_root);
  @override
  late final _Translations$settings$accountPage$other$en other =
      _Translations$settings$accountPage$other$en._(_root);
  @override
  late final _Translations$settings$accountPage$leaveConfirmDialog$en
  leaveConfirmDialog =
      _Translations$settings$accountPage$leaveConfirmDialog$en._(_root);
}

// Path: user.profilePage
class _Translations$user$profilePage$en
    extends Translations$user$profilePage$ja {
  _Translations$user$profilePage$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get ageGroupCannotBeChanged =>
      'Age group can\'t be changed after registration.';
}

// Path: group.shareLinkPage.joinedGroupDialog
class _Translations$group$shareLinkPage$joinedGroupDialog$en
    extends Translations$group$shareLinkPage$joinedGroupDialog$ja {
  _Translations$group$shareLinkPage$joinedGroupDialog$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Join group';
  @override
  String get message => 'You joined the group.';
}

// Path: group.shareLinkPage.result
class _Translations$group$shareLinkPage$result$en
    extends Translations$group$shareLinkPage$result$ja {
  _Translations$group$shareLinkPage$result$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get openGroup => 'Open this group';
  @override
  String get showGroups => 'View your groups';
  @override
  String get retry => 'Try again';
  @override
  late final _Translations$group$shareLinkPage$result$invalid$en invalid =
      _Translations$group$shareLinkPage$result$invalid$en._(_root);
  @override
  late final _Translations$group$shareLinkPage$result$expired$en expired =
      _Translations$group$shareLinkPage$result$expired$en._(_root);
  @override
  late final _Translations$group$shareLinkPage$result$joined$en joined =
      _Translations$group$shareLinkPage$result$joined$en._(_root);
  @override
  late final _Translations$group$shareLinkPage$result$limitOver$en limitOver =
      _Translations$group$shareLinkPage$result$limitOver$en._(_root);
  @override
  late final _Translations$group$shareLinkPage$result$notAuth$en notAuth =
      _Translations$group$shareLinkPage$result$notAuth$en._(_root);
  @override
  late final _Translations$group$shareLinkPage$result$unknown$en unknown =
      _Translations$group$shareLinkPage$result$unknown$en._(_root);
}

// Path: item.itemEditPage.metadata
class _Translations$item$itemEditPage$metadata$en
    extends Translations$item$itemEditPage$metadata$ja {
  _Translations$item$itemEditPage$metadata$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get filled => 'Filled in from the page';
  @override
  String get loading => 'Getting product details';
  @override
  String get success => 'Got product details';
  @override
  String get noImage => 'No image was found';
  @override
  String get failed => 'Couldn\'t get product details. You can still save.';
  @override
  String get offline => 'Couldn\'t connect. Keep the URL and retry later.';
  @override
  String get retry => 'Retry';
  @override
  String get manual => 'Enter manually';
}

// Path: item.purchasePage.purchasePlanDate
class _Translations$item$purchasePage$purchasePlanDate$en
    extends Translations$item$purchasePage$purchasePlanDate$ja {
  _Translations$item$purchasePage$purchasePlanDate$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get hint => 'Enter a date if you have already decided when to buy';
}

// Path: item.purchasePage.sentDate
class _Translations$item$purchasePage$sentDate$en
    extends Translations$item$purchasePage$sentDate$ja {
  _Translations$item$purchasePage$sentDate$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get hint =>
      'Entering the date you gave it marks the item as purchased';
}

// Path: item.incomingShare.resume
class _Translations$item$incomingShare$resume$en
    extends Translations$item$incomingShare$resume$ja {
  _Translations$item$incomingShare$resume$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get imageTitle => 'You have an image you shared earlier';
  @override
  String get title => 'You have a URL you shared earlier';
  @override
  String message({required String host}) => '${host}';
  @override
  String get resume => 'Resume';
  @override
  String get discard => 'Discard';
  @override
  String get close => 'Close';
}

// Path: item.incomingShare.image
class _Translations$item$incomingShare$image$en
    extends Translations$item$incomingShare$image$ja {
  _Translations$item$incomingShare$image$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get tooLarge => 'The image is too large (it must be under 10 MB)';
  @override
  String get unsupported => 'This image format can\'t be added';
  @override
  String get unreadable => 'Couldn\'t read the image';
}

// Path: item.incomingShare.leave
class _Translations$item$incomingShare$leave$en
    extends Translations$item$incomingShare$leave$ja {
  _Translations$item$incomingShare$leave$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get imageTitle => 'What should we do with the shared image?';
  @override
  String get imageMessage =>
      'If you continue later, only the image is kept for 24 hours. What you typed is not kept.';
  @override
  String get title => 'What should we do with the shared URL?';
  @override
  String get message =>
      'If you continue later, only the URL is kept for 24 hours. What you typed is not kept.';
  @override
  String get later => 'Continue later';
  @override
  String get discard => 'Discard';
  @override
  String get back => 'Back to editing';
}

// Path: settings.settingsPage.account
class _Translations$settings$settingsPage$account$en
    extends Translations$settings$settingsPage$account$ja {
  _Translations$settings$settingsPage$account$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get head => 'Account';
  @override
  String get profile => 'Profile';
  @override
  String get group => 'Groups';
  @override
  String get account => 'Account';
  @override
  late final _Translations$settings$settingsPage$account$pushNotification$en
  pushNotification =
      _Translations$settings$settingsPage$account$pushNotification$en._(_root);
  @override
  late final _Translations$settings$settingsPage$account$wishReminder$en
  wishReminder = _Translations$settings$settingsPage$account$wishReminder$en._(
    _root,
  );
}

// Path: settings.settingsPage.layout
class _Translations$settings$settingsPage$layout$en
    extends Translations$settings$settingsPage$layout$ja {
  _Translations$settings$settingsPage$layout$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Layout';
  @override
  String get uiStyle => 'UI Style';
  @override
  String get themeMode => 'ThemeMode';
  @override
  String get colorTheme => 'Colors';
}

// Path: settings.settingsPage.help
class _Translations$settings$settingsPage$help$en
    extends Translations$settings$settingsPage$help$ja {
  _Translations$settings$settingsPage$help$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get head => 'Help';
  @override
  String get howToUse => 'HowToUse';
  @override
  String get contactUs => 'Feedback & contact';
  @override
  String get developerX => 'Developer';
  @override
  String get privacyPolicy => 'PrivacyPolicy';
  @override
  String get license => 'License';
}

// Path: settings.wishReminderSettingsPage.timing
class _Translations$settings$wishReminderSettingsPage$timing$en
    extends Translations$settings$wishReminderSettingsPage$timing$ja {
  _Translations$settings$wishReminderSettingsPage$timing$en._(
    TranslationsEn root,
  ) : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Timing';
  @override
  String get sameDay => 'Same day';
  @override
  String get dayBefore => 'One day before';
  @override
  String get weekBefore => 'One week before';
}

// Path: settings.wishReminderSettingsPage.audience
class _Translations$settings$wishReminderSettingsPage$audience$en
    extends Translations$settings$wishReminderSettingsPage$audience$ja {
  _Translations$settings$wishReminderSettingsPage$audience$en._(
    TranslationsEn root,
  ) : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Audience';
  @override
  String get everyone => 'Include children';
  @override
  String get description => 'When off, reminders are delivered to adults only';
}

// Path: settings.accountPage.link
class _Translations$settings$accountPage$link$en
    extends Translations$settings$accountPage$link$ja {
  _Translations$settings$accountPage$link$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get head => 'Account link';
  @override
  String get google => 'Google';
  @override
  String get apple => 'Apple';
}

// Path: settings.accountPage.other
class _Translations$settings$accountPage$other$en
    extends Translations$settings$accountPage$other$ja {
  _Translations$settings$accountPage$other$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get head => 'Other';
  @override
  String get logout => 'Logout';
  @override
  String get leave => 'Leave';
}

// Path: settings.accountPage.leaveConfirmDialog
class _Translations$settings$accountPage$leaveConfirmDialog$en
    extends Translations$settings$accountPage$leaveConfirmDialog$ja {
  _Translations$settings$accountPage$leaveConfirmDialog$en._(
    TranslationsEn root,
  ) : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Leave?';
  @override
  String get body =>
      'Are you sure you want to cancel your membership? \\Ўn this operation cannot be undone.';
}

// Path: group.shareLinkPage.result.invalid
class _Translations$group$shareLinkPage$result$invalid$en
    extends Translations$group$shareLinkPage$result$invalid$ja {
  _Translations$group$shareLinkPage$result$invalid$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'This invite link is not valid';
  @override
  String get message =>
      'Check that the link is complete, or ask the person who invited you for a new one.';
}

// Path: group.shareLinkPage.result.expired
class _Translations$group$shareLinkPage$result$expired$en
    extends Translations$group$shareLinkPage$result$expired$ja {
  _Translations$group$shareLinkPage$result$expired$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'This invite link has expired';
  @override
  String get message =>
      'Ask the person who invited you to create a new invite link.';
}

// Path: group.shareLinkPage.result.joined
class _Translations$group$shareLinkPage$result$joined$en
    extends Translations$group$shareLinkPage$result$joined$ja {
  _Translations$group$shareLinkPage$result$joined$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'You are already a member';
  @override
  String get message => 'You have already joined this group.';
}

// Path: group.shareLinkPage.result.limitOver
class _Translations$group$shareLinkPage$result$limitOver$en
    extends Translations$group$shareLinkPage$result$limitOver$ja {
  _Translations$group$shareLinkPage$result$limitOver$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'You have reached the group limit';
  @override
  String get message => 'Leave a group you no longer use, then try again.';
}

// Path: group.shareLinkPage.result.notAuth
class _Translations$group$shareLinkPage$result$notAuth$en
    extends Translations$group$shareLinkPage$result$notAuth$ja {
  _Translations$group$shareLinkPage$result$notAuth$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Could not confirm your sign-in';
  @override
  String get message => 'Please try again.';
}

// Path: group.shareLinkPage.result.unknown
class _Translations$group$shareLinkPage$result$unknown$en
    extends Translations$group$shareLinkPage$result$unknown$ja {
  _Translations$group$shareLinkPage$result$unknown$en._(TranslationsEn root)
    : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Could not confirm whether you joined';
  @override
  String get message => 'Check your connection and try again.';
}

// Path: settings.settingsPage.account.pushNotification
class _Translations$settings$settingsPage$account$pushNotification$en
    extends Translations$settings$settingsPage$account$pushNotification$ja {
  _Translations$settings$settingsPage$account$pushNotification$en._(
    TranslationsEn root,
  ) : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Push notifications';
  @override
  String get caption =>
      'Receive notifications when items are added in your groups';
}

// Path: settings.settingsPage.account.wishReminder
class _Translations$settings$settingsPage$account$wishReminder$en
    extends Translations$settings$settingsPage$account$wishReminder$ja {
  _Translations$settings$settingsPage$account$wishReminder$en._(
    TranslationsEn root,
  ) : this._root = root,
      super.internal(root);

  final TranslationsEn _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Wish-date reminders';
  @override
  String get caption => 'Receive a notification before a wish date';
}

/// The flat map containing all translations for locale <en>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsEn {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
      'analyze.hoge' => 'hoge',
      'group.hoge' => 'hoge',
      'group.common.groupNameTooLong' => ({
        required int max,
      }) => 'Enter up to ${max} characters. Some emoji count as more than one.',
      'group.shareLinkPage.joinedGroupDialog.title' => 'Join group',
      'group.shareLinkPage.joinedGroupDialog.message' =>
        'You joined the group.',
      'group.shareLinkPage.result.openGroup' => 'Open this group',
      'group.shareLinkPage.result.showGroups' => 'View your groups',
      'group.shareLinkPage.result.retry' => 'Try again',
      'group.shareLinkPage.result.invalid.title' =>
        'This invite link is not valid',
      'group.shareLinkPage.result.invalid.message' => 'Check that the link is complete, or ask the person who invited you for a new one.',
      'group.shareLinkPage.result.expired.title' =>
        'This invite link has expired',
      'group.shareLinkPage.result.expired.message' =>
        'Ask the person who invited you to create a new invite link.',
      'group.shareLinkPage.result.joined.title' => 'You are already a member',
      'group.shareLinkPage.result.joined.message' =>
        'You have already joined this group.',
      'group.shareLinkPage.result.limitOver.title' =>
        'You have reached the group limit',
      'group.shareLinkPage.result.limitOver.message' =>
        'Leave a group you no longer use, then try again.',
      'group.shareLinkPage.result.notAuth.title' =>
        'Could not confirm your sign-in',
      'group.shareLinkPage.result.notAuth.message' => 'Please try again.',
      'group.shareLinkPage.result.unknown.title' =>
        'Could not confirm whether you joined',
      'group.shareLinkPage.result.unknown.message' =>
        'Check your connection and try again.',
      'group.shareLinkPage.pendingInvite' =>
        'You opened an invite link. You will join the group after you sign up.',
      'item.hoge' => 'hoge',
      'item.common.itemName' => 'Item name',
      'item.common.wanterName' => 'Wanted by',
      'item.common.status' => 'Status',
      'item.itemEditPage.metadata.filled' => 'Filled in from the page',
      'item.itemEditPage.metadata.loading' => 'Getting product details',
      'item.itemEditPage.metadata.success' => 'Got product details',
      'item.itemEditPage.metadata.noImage' => 'No image was found',
      'item.itemEditPage.metadata.failed' =>
        'Couldn\'t get product details. You can still save.',
      'item.itemEditPage.metadata.offline' =>
        'Couldn\'t connect. Keep the URL and retry later.',
      'item.itemEditPage.metadata.retry' => 'Retry',
      'item.itemEditPage.metadata.manual' => 'Enter manually',
      'item.purchasePage.purchasePlanDate.hint' =>
        'Enter a date if you have already decided when to buy',
      'item.purchasePage.sentDate.hint' =>
        'Entering the date you gave it marks the item as purchased',
      'item.purchasePage.reservedByOther' =>
        'Only the person who reserved it can edit or release it',
      'item.itemsPage.loadError' => 'Couldn\'t load. Please try again.',
      'item.itemsPage.retry' => 'Retry',
      'item.itemsPage.wanterFilterFormat' => ({
        required String name,
      }) => 'Wanted by: ${name}',
      'item.itemsPage.clearFilters' => ({
        required int count,
      }) => 'Clear all (${count})',
      'item.itemsPage.clearFiltersTooltip' => ({
        required int count,
      }) => 'Clear all applied filters (${count})',
      'item.itemPage.reserve' => 'Plan to buy',
      'item.reserveSheet.detail' => 'Enter details',
      'item.reserveSheet.success' => 'Added to your purchase plans',
      'item.purchaseConflict.title' => 'Couldn\'t register',
      'item.purchaseConflict.reservedBy' => ({
        required String name,
      }) => '${name} registered the purchase first.',
      'item.purchaseConflict.reserved' =>
        'Another member registered the purchase first.',
      'item.purchaseConflict.reservedByYou' =>
        'You have already reserved this item.',
      'item.purchaseConflict.unknown' =>
        'This item is already reserved. Check the latest status.',
      'item.purchaseConflict.changed' =>
        'The purchase status has changed. Check the latest status.',
      'item.purchaseConflict.deleted' => 'This item has been deleted.',
      'item.purchaseConflict.showDetail' => 'View details',
      'item.purchaseConflict.backToList' => 'Back to list',
      'item.incomingShare.noUrl' => 'The shared content has no URL',
      'item.incomingShare.openAfterEditing' =>
        'The shared URL will open after you finish editing',
      'item.incomingShare.selectGroup' => 'Choose a group to add to',
      'item.incomingShare.expired' => 'The shared URL has expired',
      'item.incomingShare.resume.imageTitle' =>
        'You have an image you shared earlier',
      'item.incomingShare.resume.title' => 'You have a URL you shared earlier',
      'item.incomingShare.resume.message' => ({
        required String host,
      }) => '${host}',
      'item.incomingShare.resume.resume' => 'Resume',
      'item.incomingShare.resume.discard' => 'Discard',
      'item.incomingShare.resume.close' => 'Close',
      'item.incomingShare.image.tooLarge' =>
        'The image is too large (it must be under 10 MB)',
      'item.incomingShare.image.unsupported' =>
        'This image format can\'t be added',
      'item.incomingShare.image.unreadable' => 'Couldn\'t read the image',
      'item.incomingShare.leave.imageTitle' =>
        'What should we do with the shared image?',
      'item.incomingShare.leave.imageMessage' => 'If you continue later, only the image is kept for 24 hours. What you typed is not kept.',
      'item.incomingShare.leave.title' =>
        'What should we do with the shared URL?',
      'item.incomingShare.leave.message' => 'If you continue later, only the URL is kept for 24 hours. What you typed is not kept.',
      'item.incomingShare.leave.later' => 'Continue later',
      'item.incomingShare.leave.discard' => 'Discard',
      'item.incomingShare.leave.back' => 'Back to editing',
      'item.duplicate.title' => 'An item with the same URL already exists',
      'item.duplicate.wanter' => ({
        required String name,
      }) => 'Wanted by: ${name}',
      'item.duplicate.unset' => 'Not set',
      'item.duplicate.showDetail' => 'View details',
      'item.duplicate.rest' => ({required int count}) => '${count} more',
      'item.duplicate.back' => 'Back',
      'item.duplicate.add' => 'Add anyway',
      'settings.settingsPage.title' => 'Settings',
      'settings.settingsPage.account.head' => 'Account',
      'settings.settingsPage.account.profile' => 'Profile',
      'settings.settingsPage.account.group' => 'Groups',
      'settings.settingsPage.account.account' => 'Account',
      'settings.settingsPage.account.pushNotification.title' =>
        'Push notifications',
      'settings.settingsPage.account.pushNotification.caption' =>
        'Receive notifications when items are added in your groups',
      'settings.settingsPage.account.wishReminder.title' =>
        'Wish-date reminders',
      'settings.settingsPage.account.wishReminder.caption' =>
        'Receive a notification before a wish date',
      'settings.settingsPage.layout.title' => 'Layout',
      'settings.settingsPage.layout.uiStyle' => 'UI Style',
      'settings.settingsPage.layout.themeMode' => 'ThemeMode',
      'settings.settingsPage.layout.colorTheme' => 'Colors',
      'settings.settingsPage.help.head' => 'Help',
      'settings.settingsPage.help.howToUse' => 'HowToUse',
      'settings.settingsPage.help.contactUs' => 'Feedback & contact',
      'settings.settingsPage.help.developerX' => 'Developer',
      'settings.settingsPage.help.privacyPolicy' => 'PrivacyPolicy',
      'settings.settingsPage.help.license' => 'License',
      'settings.wishReminderSettingsPage.title' => 'Wish-date reminders',
      'settings.wishReminderSettingsPage.enabled' => 'Receive reminders',
      'settings.wishReminderSettingsPage.description' =>
        'Turn this on only when you want reminder notifications',
      'settings.wishReminderSettingsPage.timing.title' => 'Timing',
      'settings.wishReminderSettingsPage.timing.sameDay' => 'Same day',
      'settings.wishReminderSettingsPage.timing.dayBefore' => 'One day before',
      'settings.wishReminderSettingsPage.timing.weekBefore' =>
        'One week before',
      'settings.wishReminderSettingsPage.audience.title' => 'Audience',
      'settings.wishReminderSettingsPage.audience.everyone' =>
        'Include children',
      'settings.wishReminderSettingsPage.audience.description' =>
        'When off, reminders are delivered to adults only',
      'settings.accountPage.title' => 'Account',
      'settings.accountPage.link.head' => 'Account link',
      'settings.accountPage.link.google' => 'Google',
      'settings.accountPage.link.apple' => 'Apple',
      'settings.accountPage.other.head' => 'Other',
      'settings.accountPage.other.logout' => 'Logout',
      'settings.accountPage.other.leave' => 'Leave',
      'settings.accountPage.leaveConfirmDialog.title' => 'Leave?',
      'settings.accountPage.leaveConfirmDialog.body' => 'Are you sure you want to cancel your membership? \\Ўn this operation cannot be undone.',
      'user.profilePage.ageGroupCannotBeChanged' =>
        'Age group can\'t be changed after registration.',
      'user.hoge' => 'hoge',
      _ => null,
    };
  }
}
