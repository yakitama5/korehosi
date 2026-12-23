///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsJa = Translations; // ignore: unused_element

class Translations with BaseTranslations<AppLocale, Translations> {
  /// Returns the current translations of the given [context].
  ///
  /// Usage:
  /// final i18n = Translations.of(context);
  static Translations of(BuildContext context) =>
      InheritedLocaleData.of<AppLocale, Translations>(context).translations;

  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  Translations({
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
             locale: AppLocale.ja,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ) {
    _meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <ja>.
  final TranslationMetadata<AppLocale, Translations> _meta;
  @override
  TranslationMetadata<AppLocale, Translations> get $meta => _meta;

  /// Access flat map
  dynamic operator [](String key) => _meta.getTranslation(key);

  late final Translations _root = this; // ignore: unused_field

  Translations $copyWith({
    TranslationMetadata<AppLocale, Translations>? meta,
  }) => Translations(meta: meta ?? this.$meta);

  // Translations
  late final Translations$analyze$ja analyze = Translations$analyze$ja.internal(
    _root,
  );
  late final Translations$group$ja group = Translations$group$ja.internal(
    _root,
  );
  late final Translations$item$ja item = Translations$item$ja.internal(_root);
  late final Translations$settings$ja settings =
      Translations$settings$ja.internal(_root);
  late final Translations$user$ja user = Translations$user$ja.internal(_root);
}

// Path: analyze
class Translations$analyze$ja {
  Translations$analyze$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$analyze$analyzePage$ja analyzePage =
      Translations$analyze$analyzePage$ja.internal(_root);
}

// Path: group
class Translations$group$ja {
  Translations$group$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$group$common$ja common =
      Translations$group$common$ja.internal(_root);
  late final Translations$group$shareLinkPage$ja shareLinkPage =
      Translations$group$shareLinkPage$ja.internal(_root);
  late final Translations$group$groupsPage$ja groupsPage =
      Translations$group$groupsPage$ja.internal(_root);
  late final Translations$group$groupPage$ja groupPage =
      Translations$group$groupPage$ja.internal(_root);
}

// Path: item
class Translations$item$ja {
  Translations$item$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$item$common$ja common =
      Translations$item$common$ja.internal(_root);
  late final Translations$item$itemsPage$ja itemsPage =
      Translations$item$itemsPage$ja.internal(_root);
  late final Translations$item$itemPage$ja itemPage =
      Translations$item$itemPage$ja.internal(_root);
  late final Translations$item$itemEditPage$ja itemEditPage =
      Translations$item$itemEditPage$ja.internal(_root);
  late final Translations$item$purchasePage$ja purchasePage =
      Translations$item$purchasePage$ja.internal(_root);
  late final Translations$item$reserveSheet$ja reserveSheet =
      Translations$item$reserveSheet$ja.internal(_root);
  late final Translations$item$purchaseConflict$ja purchaseConflict =
      Translations$item$purchaseConflict$ja.internal(_root);
  late final Translations$item$incomingShare$ja incomingShare =
      Translations$item$incomingShare$ja.internal(_root);
  late final Translations$item$duplicate$ja duplicate =
      Translations$item$duplicate$ja.internal(_root);
}

// Path: settings
class Translations$settings$ja {
  Translations$settings$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$settings$settingsPage$ja settingsPage =
      Translations$settings$settingsPage$ja.internal(_root);
  late final Translations$settings$wishReminderSettingsPage$ja
  wishReminderSettingsPage =
      Translations$settings$wishReminderSettingsPage$ja.internal(_root);
  late final Translations$settings$accountPage$ja accountPage =
      Translations$settings$accountPage$ja.internal(_root);
  late final Translations$settings$accountLinkPage$ja accountLinkPage =
      Translations$settings$accountLinkPage$ja.internal(_root);
}

// Path: user
class Translations$user$ja {
  Translations$user$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$user$welcomePage$ja welcomePage =
      Translations$user$welcomePage$ja.internal(_root);
  late final Translations$user$profilePage$ja profilePage =
      Translations$user$profilePage$ja.internal(_root);
  late final Translations$user$onboardPage$ja onboardPage =
      Translations$user$onboardPage$ja.internal(_root);
  late final Translations$user$common$ja common =
      Translations$user$common$ja.internal(_root);
}

// Path: analyze.analyzePage
class Translations$analyze$analyzePage$ja {
  Translations$analyze$analyzePage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ふりかえり'
  String get title => 'ふりかえり';

  /// ja: '購入率'
  String get purchaseRate => '購入率';

  /// ja: '購入済'
  String get purchased => '購入済';

  late final Translations$analyze$analyzePage$format$ja format =
      Translations$analyze$analyzePage$format$ja.internal(_root);

  /// ja: '合計金額'
  String get totalPrice => '合計金額';
}

// Path: group.common
class Translations$group$common$ja {
  Translations$group$common$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'グループ名'
  String get groupName => 'グループ名';

  /// ja: '${max:int}文字以内で入力して下さい（絵文字は複数の文字として数える場合があります）'
  String groupNameTooLong({required int max}) =>
      '${max}文字以内で入力して下さい（絵文字は複数の文字として数える場合があります）';

  /// ja: 'グループから脱退'
  String get leaveGroup => 'グループから脱退';

  late final Translations$group$common$leaveConfirmDialog$ja
  leaveConfirmDialog = Translations$group$common$leaveConfirmDialog$ja.internal(
    _root,
  );
}

// Path: group.shareLinkPage
class Translations$group$shareLinkPage$ja {
  Translations$group$shareLinkPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$group$shareLinkPage$joinedGroupDialog$ja
  joinedGroupDialog =
      Translations$group$shareLinkPage$joinedGroupDialog$ja.internal(_root);
  late final Translations$group$shareLinkPage$result$ja result =
      Translations$group$shareLinkPage$result$ja.internal(_root);

  /// ja: '招待リンクを開いています。登録が終わるとグループに参加します'
  String get pendingInvite => '招待リンクを開いています。登録が終わるとグループに参加します';
}

// Path: group.groupsPage
class Translations$group$groupsPage$ja {
  Translations$group$groupsPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '参加中のグループ'
  String get title => '参加中のグループ';

  /// ja: 'ヘルプ'
  String get help => 'ヘルプ';

  late final Translations$group$groupsPage$shareGroupHelpDialog$ja
  shareGroupHelpDialog =
      Translations$group$groupsPage$shareGroupHelpDialog$ja.internal(_root);

  /// ja: 'グループを作成'
  String get createGroup => 'グループを作成';

  /// ja: 'グループに所属していません。 グループを作成するか、 招待されたグループに参加して下さい。'
  String get notJoinGroup => 'グループに所属していません。 グループを作成するか、 招待されたグループに参加して下さい。';
}

// Path: group.groupPage
class Translations$group$groupPage$ja {
  Translations$group$groupPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ほしい物の登録数制限を解放する'
  String get limitBreak => 'ほしい物の登録数制限を解放する';

  late final Translations$group$groupPage$appInPurchaseConfirmDialog$ja
  appInPurchaseConfirmDialog =
      Translations$group$groupPage$appInPurchaseConfirmDialog$ja.internal(
        _root,
      );

  /// ja: '欲しい物の登録数制限が解放されました。(無制限)'
  String get limitBreakPurchased => '欲しい物の登録数制限が解放されました。(無制限)';

  /// ja: '共有'
  String get shareGroup => '共有';

  /// ja: '共有してメンバーを招待しましょう'
  String get shareGroupCaption => '共有してメンバーを招待しましょう';

  /// ja: 'コピー'
  String get copyLink => 'コピー';

  /// ja: 'コピーしました'
  String get copiedLink => 'コピーしました';

  /// ja: '選択'
  String get select => '選択';

  /// ja: '画像を保存しました。'
  String get savedImage => '画像を保存しました。';
}

// Path: item.common
class Translations$item$common$ja {
  Translations$item$common$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ほしいもの'
  String get wishList => 'ほしいもの';

  /// ja: 'ステータス'
  String get status => 'ステータス';

  /// ja: 'ほしい度'
  String get wishRank => 'ほしい度';

  /// ja: 'ほしいものの名前'
  String get itemName => 'ほしいものの名前';

  /// ja: 'ほしい人'
  String get wanterName => 'ほしい人';

  /// ja: 'だれがほしい？'
  String get wanterNameLabel => 'だれがほしい？';

  /// ja: 'メモ'
  String get memo => 'メモ';

  /// ja: 'いつほしい？'
  String get wishSeason => 'いつほしい？';

  /// ja: 'ほしい日'
  String get wishDate => 'ほしい日';

  /// ja: 'URL'
  String get url => 'URL';

  /// ja: '価格'
  String get price => '価格';

  /// ja: 'かう予定の日'
  String get purchasePlanDate => 'かう予定の日';

  /// ja: 'わたした日'
  String get sentDate => 'わたした日';

  /// ja: 'かった人'
  String get buyerName => 'かった人';

  /// ja: '¥${price:int}'
  String currencyFormat({required int price}) => '¥${price}';

  /// ja: '¥'
  String get currencySymbol => '¥';
}

// Path: item.itemsPage
class Translations$item$itemsPage$ja {
  Translations$item$itemsPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ほしいもの'
  String get title => 'ほしいもの';

  /// ja: 'ほしいものを追加'
  String get add => 'ほしいものを追加';

  late final Translations$item$itemsPage$notSelectedGroupDialog$ja
  notSelectedGroupDialog =
      Translations$item$itemsPage$notSelectedGroupDialog$ja.internal(_root);

  /// ja: 'アカウント'
  String get account => 'アカウント';

  /// ja: 'グループを切り替えました。'
  String get completeChangeGroup => 'グループを切り替えました。';

  /// ja: 'ほしいものが見つかりませんでした。'
  String get itemEmpty => 'ほしいものが見つかりませんでした。';

  /// ja: '${length:int}件選択'
  String selectNumberText({required int length}) => '${length}件選択';

  /// ja: '星${value:String}'
  String wishRankFormat({required String value}) => '星${value}';

  /// ja: '並び替え'
  String get sortOrder => '並び替え';

  /// ja: '読み込めませんでした。再度お試しください。'
  String get loadError => '読み込めませんでした。再度お試しください。';

  /// ja: '再試行'
  String get retry => '再試行';

  /// ja: 'ほしい人: ${name:String}'
  String wanterFilterFormat({required String name}) => 'ほしい人: ${name}';

  /// ja: 'すべて解除 (${count:int})'
  String clearFilters({required int count}) => 'すべて解除 (${count})';

  /// ja: '適用中の条件${count:int}件をすべて解除'
  String clearFiltersTooltip({required int count}) => '適用中の条件${count}件をすべて解除';
}

// Path: item.itemPage
class Translations$item$itemPage$ja {
  Translations$item$itemPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ほしいものが見つかりませんでした。 削除された可能性があります。 再度操作して下さい。'
  String get deletedItem => 'ほしいものが見つかりませんでした。 削除された可能性があります。\n再度操作して下さい。';

  late final Translations$item$itemPage$wishSeason$ja wishSeason =
      Translations$item$itemPage$wishSeason$ja.internal(_root);
  late final Translations$item$itemPage$purchaseSection$ja purchaseSection =
      Translations$item$itemPage$purchaseSection$ja.internal(_root);

  /// ja: '購入/購入予定'
  String get purchase => '購入/購入予定';

  /// ja: '購入予定にする'
  String get reserve => '購入予定にする';

  late final Translations$item$itemPage$transfer$ja transfer =
      Translations$item$itemPage$transfer$ja.internal(_root);
}

// Path: item.itemEditPage
class Translations$item$itemEditPage$ja {
  Translations$item$itemEditPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations
  late final Translations$item$itemEditPage$metadata$ja metadata =
      Translations$item$itemEditPage$metadata$ja.internal(_root);

  /// ja: 'ほしいものを編集'
  String get editTitle => 'ほしいものを編集';

  /// ja: 'ほしいものを作成'
  String get createTitle => 'ほしいものを作成';

  late final Translations$item$itemEditPage$wishSeason$ja wishSeason =
      Translations$item$itemEditPage$wishSeason$ja.internal(_root);
  late final Translations$item$itemEditPage$wishDate$ja wishDate =
      Translations$item$itemEditPage$wishDate$ja.internal(_root);

  /// ja: 'URLを追加'
  String get addUrl => 'URLを追加';
}

// Path: item.purchasePage
class Translations$item$purchasePage$ja {
  Translations$item$purchasePage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '購入/購入予定情報'
  String get purchase => '購入/購入予定情報';

  late final Translations$item$purchasePage$surprise$ja surprise =
      Translations$item$purchasePage$surprise$ja.internal(_root);
  late final Translations$item$purchasePage$purchasePlanDate$ja
  purchasePlanDate =
      Translations$item$purchasePage$purchasePlanDate$ja.internal(_root);
  late final Translations$item$purchasePage$sentDate$ja sentDate =
      Translations$item$purchasePage$sentDate$ja.internal(_root);

  /// ja: '予約した人だけが編集・解除できます'
  String get reservedByOther => '予約した人だけが編集・解除できます';
}

// Path: item.reserveSheet
class Translations$item$reserveSheet$ja {
  Translations$item$reserveSheet$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '詳しく入力'
  String get detail => '詳しく入力';

  /// ja: '購入予定にしました'
  String get success => '購入予定にしました';
}

// Path: item.purchaseConflict
class Translations$item$purchaseConflict$ja {
  Translations$item$purchaseConflict$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '登録できませんでした'
  String get title => '登録できませんでした';

  /// ja: '${name:String}さんが先に購入情報を登録しました。'
  String reservedBy({required String name}) => '${name}さんが先に購入情報を登録しました。';

  /// ja: '他のメンバーが先に購入情報を登録しました。'
  String get reserved => '他のメンバーが先に購入情報を登録しました。';

  /// ja: 'すでに予約済みです。'
  String get reservedByYou => 'すでに予約済みです。';

  /// ja: 'すでに予約されています。最新の状況を確認してください。'
  String get unknown => 'すでに予約されています。最新の状況を確認してください。';

  /// ja: '購入の状況が変わりました。最新の状況を確認してください。'
  String get changed => '購入の状況が変わりました。最新の状況を確認してください。';

  /// ja: 'このほしいものは削除されました。'
  String get deleted => 'このほしいものは削除されました。';

  /// ja: '詳細を見る'
  String get showDetail => '詳細を見る';

  /// ja: '一覧へ戻る'
  String get backToList => '一覧へ戻る';
}

// Path: item.incomingShare
class Translations$item$incomingShare$ja {
  Translations$item$incomingShare$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '共有された内容にURLがありません'
  String get noUrl => '共有された内容にURLがありません';

  /// ja: '編集を終えると共有したURLを開きます'
  String get openAfterEditing => '編集を終えると共有したURLを開きます';

  /// ja: '追加するグループを選択'
  String get selectGroup => '追加するグループを選択';

  /// ja: '共有の期限が切れました'
  String get expired => '共有の期限が切れました';

  late final Translations$item$incomingShare$resume$ja resume =
      Translations$item$incomingShare$resume$ja.internal(_root);
  late final Translations$item$incomingShare$image$ja image =
      Translations$item$incomingShare$image$ja.internal(_root);
  late final Translations$item$incomingShare$leave$ja leave =
      Translations$item$incomingShare$leave$ja.internal(_root);
}

// Path: item.duplicate
class Translations$item$duplicate$ja {
  Translations$item$duplicate$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '同じURLのほしいものがあります'
  String get title => '同じURLのほしいものがあります';

  /// ja: 'ほしい人: ${name:String}'
  String wanter({required String name}) => 'ほしい人: ${name}';

  /// ja: '未設定'
  String get unset => '未設定';

  /// ja: '詳細を見る'
  String get showDetail => '詳細を見る';

  /// ja: 'ほかに${count:int}件'
  String rest({required int count}) => 'ほかに${count}件';

  /// ja: '戻る'
  String get back => '戻る';

  /// ja: 'このまま追加'
  String get add => 'このまま追加';
}

// Path: settings.settingsPage
class Translations$settings$settingsPage$ja {
  Translations$settings$settingsPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '設定'
  String get title => '設定';

  late final Translations$settings$settingsPage$account$ja account =
      Translations$settings$settingsPage$account$ja.internal(_root);
  late final Translations$settings$settingsPage$layout$ja layout =
      Translations$settings$settingsPage$layout$ja.internal(_root);
  late final Translations$settings$settingsPage$help$ja help =
      Translations$settings$settingsPage$help$ja.internal(_root);
}

// Path: settings.wishReminderSettingsPage
class Translations$settings$wishReminderSettingsPage$ja {
  Translations$settings$wishReminderSettingsPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ほしい日のリマインダー'
  String get title => 'ほしい日のリマインダー';

  /// ja: 'リマインダーを受け取る'
  String get enabled => 'リマインダーを受け取る';

  /// ja: '通知を希望する場合だけオンにしてください'
  String get description => '通知を希望する場合だけオンにしてください';

  late final Translations$settings$wishReminderSettingsPage$timing$ja timing =
      Translations$settings$wishReminderSettingsPage$timing$ja.internal(_root);
  late final Translations$settings$wishReminderSettingsPage$audience$ja
  audience =
      Translations$settings$wishReminderSettingsPage$audience$ja.internal(
        _root,
      );
}

// Path: settings.accountPage
class Translations$settings$accountPage$ja {
  Translations$settings$accountPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'アカウント'
  String get title => 'アカウント';

  late final Translations$settings$accountPage$link$ja link =
      Translations$settings$accountPage$link$ja.internal(_root);
  late final Translations$settings$accountPage$other$ja other =
      Translations$settings$accountPage$other$ja.internal(_root);
  late final Translations$settings$accountPage$leaveConfirmDialog$ja
  leaveConfirmDialog =
      Translations$settings$accountPage$leaveConfirmDialog$ja.internal(_root);
}

// Path: settings.accountLinkPage
class Translations$settings$accountLinkPage$ja {
  Translations$settings$accountLinkPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'アカウント連携'
  String get title => 'アカウント連携';

  late final Translations$settings$accountLinkPage$meritDescription$ja
  meritDescription =
      Translations$settings$accountLinkPage$meritDescription$ja.internal(_root);

  /// ja: 'Googleアカウントでサインイン'
  String get signInWithGoogle => 'Googleアカウントでサインイン';

  /// ja: 'Appleアカウントでサインイン'
  String get signInWithApple => 'Appleアカウントでサインイン';
}

// Path: user.welcomePage
class Translations$user$welcomePage$ja {
  Translations$user$welcomePage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'はじめる'
  String get start => 'はじめる';

  /// ja: 'はじめての方はこちら'
  String get forFirstTimers => 'はじめての方はこちら';

  /// ja: 'アカウント連携'
  String get accountLink => 'アカウント連携';
}

// Path: user.profilePage
class Translations$user$profilePage$ja {
  Translations$user$profilePage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'プロフィール'
  String get profile => 'プロフィール';

  /// ja: '年齢層は登録後に変更できません'
  String get ageGroupCannotBeChanged => '年齢層は登録後に変更できません';
}

// Path: user.onboardPage
class Translations$user$onboardPage$ja {
  Translations$user$onboardPage$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'はじめる'
  String get start => 'はじめる';

  late final Translations$user$onboardPage$introduction$ja introduction =
      Translations$user$onboardPage$introduction$ja.internal(_root);

  /// ja: 'あなたは？'
  String get profile => 'あなたは？';

  /// ja: 'あっていますか？'
  String get confirm => 'あっていますか？';
}

// Path: user.common
class Translations$user$common$ja {
  Translations$user$common$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '名前'
  String get name => '名前';

  /// ja: '名前 または ニックネーム'
  String get nameLabelText => '名前 または ニックネーム';

  /// ja: '年齢層'
  String get ageGroup => '年齢層';
}

// Path: analyze.analyzePage.format
class Translations$analyze$analyzePage$format$ja {
  Translations$analyze$analyzePage$format$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '${molecule:int}/${denominator:int}'
  String fraction({required int molecule, required int denominator}) =>
      '${molecule}/${denominator}';

  /// ja: '${month:int}月'
  String month({required int month}) => '${month}月';
}

// Path: group.common.leaveConfirmDialog
class Translations$group$common$leaveConfirmDialog$ja {
  Translations$group$common$leaveConfirmDialog$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '離脱の確認'
  String get title => '離脱の確認';

  /// ja: '「${groupName:String}」から離脱しますか？'
  String message({required String groupName}) => '「${groupName}」から離脱しますか？';
}

// Path: group.shareLinkPage.joinedGroupDialog
class Translations$group$shareLinkPage$joinedGroupDialog$ja {
  Translations$group$shareLinkPage$joinedGroupDialog$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'グループへ参加'
  String get title => 'グループへ参加';

  /// ja: 'グループに参加しました。'
  String get message => 'グループに参加しました。';
}

// Path: group.shareLinkPage.result
class Translations$group$shareLinkPage$result$ja {
  Translations$group$shareLinkPage$result$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'このグループを開く'
  String get openGroup => 'このグループを開く';

  /// ja: 'グループ一覧へ'
  String get showGroups => 'グループ一覧へ';

  /// ja: '再試行'
  String get retry => '再試行';

  late final Translations$group$shareLinkPage$result$invalid$ja invalid =
      Translations$group$shareLinkPage$result$invalid$ja.internal(_root);
  late final Translations$group$shareLinkPage$result$expired$ja expired =
      Translations$group$shareLinkPage$result$expired$ja.internal(_root);
  late final Translations$group$shareLinkPage$result$joined$ja joined =
      Translations$group$shareLinkPage$result$joined$ja.internal(_root);
  late final Translations$group$shareLinkPage$result$limitOver$ja limitOver =
      Translations$group$shareLinkPage$result$limitOver$ja.internal(_root);
  late final Translations$group$shareLinkPage$result$notAuth$ja notAuth =
      Translations$group$shareLinkPage$result$notAuth$ja.internal(_root);
  late final Translations$group$shareLinkPage$result$unknown$ja unknown =
      Translations$group$shareLinkPage$result$unknown$ja.internal(_root);
}

// Path: group.groupsPage.shareGroupHelpDialog
class Translations$group$groupsPage$shareGroupHelpDialog$ja {
  Translations$group$groupsPage$shareGroupHelpDialog$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'グループの共有/参加'
  String get title => 'グループの共有/参加';

  /// ja: '【グループの共有】 グループから「共有」を行って下さい 【グループへの参加】 共有されたURLをクリックするか、 QRコードを読み取ることで参加できます'
  String get message =>
      '【グループの共有】 グループから「共有」を行って下さい\n\n【グループへの参加】 共有されたURLをクリックするか、 QRコードを読み取ることで参加できます';
}

// Path: group.groupPage.appInPurchaseConfirmDialog
class Translations$group$groupPage$appInPurchaseConfirmDialog$ja {
  Translations$group$groupPage$appInPurchaseConfirmDialog$ja.internal(
    this._root,
  );

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '購入の確認'
  String get title => '購入の確認';

  /// ja: '商品を購入すると 表示中のグループに登録できる 欲しい物の制限が解放されます。 (無料版は30個まで) 価格：¥${price:String}(無期限)'
  String message({required String price}) =>
      '商品を購入すると 表示中のグループに登録できる 欲しい物の制限が解放されます。 (無料版は30個まで)\n価格：¥${price}(無期限)';

  /// ja: '購入(¥${price:String})'
  String okLabel({required String price}) => '購入(¥${price})';
}

// Path: item.itemsPage.notSelectedGroupDialog
class Translations$item$itemsPage$notSelectedGroupDialog$ja {
  Translations$item$itemsPage$notSelectedGroupDialog$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'グループが選択されていません'
  String get title => 'グループが選択されていません';

  /// ja: 'グループを選択してからほしいものを追加して下さい'
  String get message => 'グループを選択してからほしいものを追加して下さい';
}

// Path: item.itemPage.wishSeason
class Translations$item$itemPage$wishSeason$ja {
  Translations$item$itemPage$wishSeason$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '例：クリスマス、誕生日'
  String get hint => '例：クリスマス、誕生日';
}

// Path: item.itemPage.purchaseSection
class Translations$item$itemPage$purchaseSection$ja {
  Translations$item$itemPage$purchaseSection$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '購入/購入予定情報'
  String get title => '購入/購入予定情報';

  /// ja: '以降の内容はグループ内の大人にだけ表示されます'
  String get message => '以降の内容はグループ内の大人にだけ表示されます';
}

// Path: item.itemPage.transfer
class Translations$item$itemPage$transfer$ja {
  Translations$item$itemPage$transfer$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '別のグループへ'
  String get menu => '別のグループへ';

  /// ja: '別のグループにコピー'
  String get copy => '別のグループにコピー';

  /// ja: '別のグループに移動'
  String get move => '別のグループに移動';

  /// ja: '送り先のグループを選択'
  String get selectGroup => '送り先のグループを選択';

  /// ja: 'コピー・移動できる他のグループがありません。'
  String get noDestination => 'コピー・移動できる他のグループがありません。';

  /// ja: 'コピーしました。'
  String get copied => 'コピーしました。';

  /// ja: '移動しました。'
  String get moved => '移動しました。';
}

// Path: item.itemEditPage.metadata
class Translations$item$itemEditPage$metadata$ja {
  Translations$item$itemEditPage$metadata$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ページの情報から入力しました'
  String get filled => 'ページの情報から入力しました';

  /// ja: '商品情報を取得中'
  String get loading => '商品情報を取得中';

  /// ja: '商品情報を取得しました'
  String get success => '商品情報を取得しました';

  /// ja: '画像は見つかりませんでした'
  String get noImage => '画像は見つかりませんでした';

  /// ja: '商品情報を取得できませんでした。このまま保存できます'
  String get failed => '商品情報を取得できませんでした。このまま保存できます';

  /// ja: '接続できませんでした。URLを残して、あとで再試行できます'
  String get offline => '接続できませんでした。URLを残して、あとで再試行できます';

  /// ja: '再試行'
  String get retry => '再試行';

  /// ja: '手入力する'
  String get manual => '手入力する';
}

// Path: item.itemEditPage.wishSeason
class Translations$item$itemEditPage$wishSeason$ja {
  Translations$item$itemEditPage$wishSeason$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '例：クリスマス、誕生日'
  String get hint => '例：クリスマス、誕生日';
}

// Path: item.itemEditPage.wishDate
class Translations$item$itemEditPage$wishDate$ja {
  Translations$item$itemEditPage$wishDate$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '具体的な日付が決まっている場合に入力して下さい'
  String get hint => '具体的な日付が決まっている場合に入力して下さい';
}

// Path: item.purchasePage.surprise
class Translations$item$purchasePage$surprise$ja {
  Translations$item$purchasePage$surprise$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'サプライズ'
  String get label => 'サプライズ';

  /// ja: '状況を子供に知られたくない'
  String get caption => '状況を子供に知られたくない';
}

// Path: item.purchasePage.purchasePlanDate
class Translations$item$purchasePage$purchasePlanDate$ja {
  Translations$item$purchasePage$purchasePlanDate$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '予定日が決まっている場合に入力して下さい'
  String get hint => '予定日が決まっている場合に入力して下さい';
}

// Path: item.purchasePage.sentDate
class Translations$item$purchasePage$sentDate$ja {
  Translations$item$purchasePage$sentDate$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'わたした日を入力すると「購入済」になります'
  String get hint => 'わたした日を入力すると「購入済」になります';
}

// Path: item.incomingShare.resume
class Translations$item$incomingShare$resume$ja {
  Translations$item$incomingShare$resume$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '前に共有した画像が残っています'
  String get imageTitle => '前に共有した画像が残っています';

  /// ja: '前に共有したURLが残っています'
  String get title => '前に共有したURLが残っています';

  /// ja: '${host:String}'
  String message({required String host}) => '${host}';

  /// ja: '再開'
  String get resume => '再開';

  /// ja: '破棄'
  String get discard => '破棄';

  /// ja: '閉じる'
  String get close => '閉じる';
}

// Path: item.incomingShare.image
class Translations$item$incomingShare$image$ja {
  Translations$item$incomingShare$image$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '画像が大きすぎます（10MB未満にしてください）'
  String get tooLarge => '画像が大きすぎます（10MB未満にしてください）';

  /// ja: 'この形式の画像は追加できません'
  String get unsupported => 'この形式の画像は追加できません';

  /// ja: '画像を読み取れませんでした'
  String get unreadable => '画像を読み取れませんでした';
}

// Path: item.incomingShare.leave
class Translations$item$incomingShare$leave$ja {
  Translations$item$incomingShare$leave$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '共有した画像はどうしますか'
  String get imageTitle => '共有した画像はどうしますか';

  /// ja: 'あとで続ける場合は、画像だけを24時間保持します。入力した内容は残りません。'
  String get imageMessage => 'あとで続ける場合は、画像だけを24時間保持します。入力した内容は残りません。';

  /// ja: '共有したURLをどうしますか？'
  String get title => '共有したURLをどうしますか？';

  /// ja: 'あとで続けると、URLだけが24時間残ります。入力した内容は残りません。'
  String get message => 'あとで続けると、URLだけが24時間残ります。入力した内容は残りません。';

  /// ja: 'あとで続ける'
  String get later => 'あとで続ける';

  /// ja: '破棄'
  String get discard => '破棄';

  /// ja: '編集に戻る'
  String get back => '編集に戻る';
}

// Path: settings.settingsPage.account
class Translations$settings$settingsPage$account$ja {
  Translations$settings$settingsPage$account$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'アカウント'
  String get head => 'アカウント';

  /// ja: 'プロフィール'
  String get profile => 'プロフィール';

  /// ja: 'グループ'
  String get group => 'グループ';

  /// ja: 'アカウント'
  String get account => 'アカウント';

  late final Translations$settings$settingsPage$account$pushNotification$ja
  pushNotification =
      Translations$settings$settingsPage$account$pushNotification$ja.internal(
        _root,
      );
  late final Translations$settings$settingsPage$account$wishReminder$ja
  wishReminder =
      Translations$settings$settingsPage$account$wishReminder$ja.internal(
        _root,
      );
}

// Path: settings.settingsPage.layout
class Translations$settings$settingsPage$layout$ja {
  Translations$settings$settingsPage$layout$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'レイアウト'
  String get title => 'レイアウト';

  /// ja: 'UIスタイル'
  String get uiStyle => 'UIスタイル';

  /// ja: 'テーマモード'
  String get themeMode => 'テーマモード';

  /// ja: 'カラー'
  String get colorTheme => 'カラー';
}

// Path: settings.settingsPage.help
class Translations$settings$settingsPage$help$ja {
  Translations$settings$settingsPage$help$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ヘルプ'
  String get head => 'ヘルプ';

  /// ja: 'つかい方'
  String get howToUse => 'つかい方';

  /// ja: 'ご意見・お問い合わせ'
  String get contactUs => 'ご意見・お問い合わせ';

  /// ja: '開発者X (旧Twitter)'
  String get developerX => '開発者X (旧Twitter)';

  /// ja: 'プライバシーポリシー'
  String get privacyPolicy => 'プライバシーポリシー';

  /// ja: 'ライセンス'
  String get license => 'ライセンス';
}

// Path: settings.wishReminderSettingsPage.timing
class Translations$settings$wishReminderSettingsPage$timing$ja {
  Translations$settings$wishReminderSettingsPage$timing$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '通知タイミング'
  String get title => '通知タイミング';

  /// ja: '当日'
  String get sameDay => '当日';

  /// ja: '1日前'
  String get dayBefore => '1日前';

  /// ja: '1週間前'
  String get weekBefore => '1週間前';
}

// Path: settings.wishReminderSettingsPage.audience
class Translations$settings$wishReminderSettingsPage$audience$ja {
  Translations$settings$wishReminderSettingsPage$audience$ja.internal(
    this._root,
  );

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '通知対象'
  String get title => '通知対象';

  /// ja: '子どもを含む全員を対象にする'
  String get everyone => '子どもを含む全員を対象にする';

  /// ja: 'オフの場合は大人だけが通知を受け取ります'
  String get description => 'オフの場合は大人だけが通知を受け取ります';
}

// Path: settings.accountPage.link
class Translations$settings$accountPage$link$ja {
  Translations$settings$accountPage$link$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'アカウント連携'
  String get head => 'アカウント連携';

  /// ja: 'Google'
  String get google => 'Google';

  /// ja: 'Apple'
  String get apple => 'Apple';
}

// Path: settings.accountPage.other
class Translations$settings$accountPage$other$ja {
  Translations$settings$accountPage$other$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'その他'
  String get head => 'その他';

  /// ja: 'ログアウト'
  String get logout => 'ログアウト';

  /// ja: '退会'
  String get leave => '退会';
}

// Path: settings.accountPage.leaveConfirmDialog
class Translations$settings$accountPage$leaveConfirmDialog$ja {
  Translations$settings$accountPage$leaveConfirmDialog$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '退会しますか？'
  String get title => '退会しますか？';

  /// ja: '本当に退会してもよろしいですか？\nこの操作は元に戻すことができません。'
  String get message => '本当に退会してもよろしいですか？\nこの操作は元に戻すことができません。';
}

// Path: settings.accountLinkPage.meritDescription
class Translations$settings$accountLinkPage$meritDescription$ja {
  Translations$settings$accountLinkPage$meritDescription$ja.internal(
    this._root,
  );

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'アカウント連携を行うことで、 下記の機能をご利用いただけます。'
  String get title => 'アカウント連携を行うことで、\n下記の機能をご利用いただけます。';

  List<String> get itemizedMessages => [
    'クラウドへのデータバックアップ',
    '複数端末での同時利用',
    '端末変更に伴うデータ移行',
  ];
}

// Path: user.onboardPage.introduction
class Translations$user$onboardPage$introduction$ja {
  Translations$user$onboardPage$introduction$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'はじめに'
  String get title => 'はじめに';

  /// ja: 'まずはプロフィールを登録しましょう'
  String get message => 'まずはプロフィールを登録しましょう';
}

// Path: group.shareLinkPage.result.invalid
class Translations$group$shareLinkPage$result$invalid$ja {
  Translations$group$shareLinkPage$result$invalid$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '招待リンクが正しくありません'
  String get title => '招待リンクが正しくありません';

  /// ja: 'リンクが途中で切れていないか確認し、招待した人に新しいリンクを送ってもらってください。'
  String get message => 'リンクが途中で切れていないか確認し、招待した人に新しいリンクを送ってもらってください。';
}

// Path: group.shareLinkPage.result.expired
class Translations$group$shareLinkPage$result$expired$ja {
  Translations$group$shareLinkPage$result$expired$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '招待リンクの有効期限が切れています'
  String get title => '招待リンクの有効期限が切れています';

  /// ja: '招待した人に、招待リンクをもう一度発行してもらってください。'
  String get message => '招待した人に、招待リンクをもう一度発行してもらってください。';
}

// Path: group.shareLinkPage.result.joined
class Translations$group$shareLinkPage$result$joined$ja {
  Translations$group$shareLinkPage$result$joined$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'すでに参加しています'
  String get title => 'すでに参加しています';

  /// ja: 'このグループにはすでに参加しています。'
  String get message => 'このグループにはすでに参加しています。';
}

// Path: group.shareLinkPage.result.limitOver
class Translations$group$shareLinkPage$result$limitOver$ja {
  Translations$group$shareLinkPage$result$limitOver$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '参加できるグループの上限です'
  String get title => '参加できるグループの上限です';

  /// ja: '使っていないグループから脱退して、もう一度お試しください。'
  String get message => '使っていないグループから脱退して、もう一度お試しください。';
}

// Path: group.shareLinkPage.result.notAuth
class Translations$group$shareLinkPage$result$notAuth$ja {
  Translations$group$shareLinkPage$result$notAuth$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ログイン情報を確認できません'
  String get title => 'ログイン情報を確認できません';

  /// ja: 'もう一度お試しください。'
  String get message => 'もう一度お試しください。';
}

// Path: group.shareLinkPage.result.unknown
class Translations$group$shareLinkPage$result$unknown$ja {
  Translations$group$shareLinkPage$result$unknown$ja.internal(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: '参加できたか確認できませんでした'
  String get title => '参加できたか確認できませんでした';

  /// ja: '通信環境を確認して、もう一度お試しください。'
  String get message => '通信環境を確認して、もう一度お試しください。';
}

// Path: settings.settingsPage.account.pushNotification
class Translations$settings$settingsPage$account$pushNotification$ja {
  Translations$settings$settingsPage$account$pushNotification$ja.internal(
    this._root,
  );

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'プッシュ通知'
  String get title => 'プッシュ通知';

  /// ja: 'グループ内でほしいものが追加された場合に通知が受け取れます'
  String get caption => 'グループ内でほしいものが追加された場合に通知が受け取れます';
}

// Path: settings.settingsPage.account.wishReminder
class Translations$settings$settingsPage$account$wishReminder$ja {
  Translations$settings$settingsPage$account$wishReminder$ja.internal(
    this._root,
  );

  final Translations _root; // ignore: unused_field

  // Translations

  /// ja: 'ほしい日のリマインダー'
  String get title => 'ほしい日のリマインダー';

  /// ja: 'ほしい日の前に通知を受け取ります'
  String get caption => 'ほしい日の前に通知を受け取ります';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
      'analyze.analyzePage.title' => 'ふりかえり',
      'analyze.analyzePage.purchaseRate' => '購入率',
      'analyze.analyzePage.purchased' => '購入済',
      'analyze.analyzePage.format.fraction' => ({
        required int molecule,
        required int denominator,
      }) => '${molecule}/${denominator}',
      'analyze.analyzePage.format.month' => ({
        required int month,
      }) => '${month}月',
      'analyze.analyzePage.totalPrice' => '合計金額',
      'group.common.groupName' => 'グループ名',
      'group.common.groupNameTooLong' => ({
        required int max,
      }) => '${max}文字以内で入力して下さい（絵文字は複数の文字として数える場合があります）',
      'group.common.leaveGroup' => 'グループから脱退',
      'group.common.leaveConfirmDialog.title' => '離脱の確認',
      'group.common.leaveConfirmDialog.message' => ({
        required String groupName,
      }) => '「${groupName}」から離脱しますか？',
      'group.shareLinkPage.joinedGroupDialog.title' => 'グループへ参加',
      'group.shareLinkPage.joinedGroupDialog.message' => 'グループに参加しました。',
      'group.shareLinkPage.result.openGroup' => 'このグループを開く',
      'group.shareLinkPage.result.showGroups' => 'グループ一覧へ',
      'group.shareLinkPage.result.retry' => '再試行',
      'group.shareLinkPage.result.invalid.title' => '招待リンクが正しくありません',
      'group.shareLinkPage.result.invalid.message' =>
        'リンクが途中で切れていないか確認し、招待した人に新しいリンクを送ってもらってください。',
      'group.shareLinkPage.result.expired.title' => '招待リンクの有効期限が切れています',
      'group.shareLinkPage.result.expired.message' =>
        '招待した人に、招待リンクをもう一度発行してもらってください。',
      'group.shareLinkPage.result.joined.title' => 'すでに参加しています',
      'group.shareLinkPage.result.joined.message' => 'このグループにはすでに参加しています。',
      'group.shareLinkPage.result.limitOver.title' => '参加できるグループの上限です',
      'group.shareLinkPage.result.limitOver.message' =>
        '使っていないグループから脱退して、もう一度お試しください。',
      'group.shareLinkPage.result.notAuth.title' => 'ログイン情報を確認できません',
      'group.shareLinkPage.result.notAuth.message' => 'もう一度お試しください。',
      'group.shareLinkPage.result.unknown.title' => '参加できたか確認できませんでした',
      'group.shareLinkPage.result.unknown.message' => '通信環境を確認して、もう一度お試しください。',
      'group.shareLinkPage.pendingInvite' => '招待リンクを開いています。登録が終わるとグループに参加します',
      'group.groupsPage.title' => '参加中のグループ',
      'group.groupsPage.help' => 'ヘルプ',
      'group.groupsPage.shareGroupHelpDialog.title' => 'グループの共有/参加',
      'group.groupsPage.shareGroupHelpDialog.message' => '【グループの共有】 グループから「共有」を行って下さい\n\n【グループへの参加】 共有されたURLをクリックするか、 QRコードを読み取ることで参加できます',
      'group.groupsPage.createGroup' => 'グループを作成',
      'group.groupsPage.notJoinGroup' =>
        'グループに所属していません。 グループを作成するか、 招待されたグループに参加して下さい。',
      'group.groupPage.limitBreak' => 'ほしい物の登録数制限を解放する',
      'group.groupPage.appInPurchaseConfirmDialog.title' => '購入の確認',
      'group.groupPage.appInPurchaseConfirmDialog.message' => ({
        required String price,
      }) => '商品を購入すると 表示中のグループに登録できる 欲しい物の制限が解放されます。 (無料版は30個まで)\n価格：¥${price}(無期限)',
      'group.groupPage.appInPurchaseConfirmDialog.okLabel' => ({
        required String price,
      }) => '購入(¥${price})',
      'group.groupPage.limitBreakPurchased' => '欲しい物の登録数制限が解放されました。(無制限)',
      'group.groupPage.shareGroup' => '共有',
      'group.groupPage.shareGroupCaption' => '共有してメンバーを招待しましょう',
      'group.groupPage.copyLink' => 'コピー',
      'group.groupPage.copiedLink' => 'コピーしました',
      'group.groupPage.select' => '選択',
      'group.groupPage.savedImage' => '画像を保存しました。',
      'item.common.wishList' => 'ほしいもの',
      'item.common.status' => 'ステータス',
      'item.common.wishRank' => 'ほしい度',
      'item.common.itemName' => 'ほしいものの名前',
      'item.common.wanterName' => 'ほしい人',
      'item.common.wanterNameLabel' => 'だれがほしい？',
      'item.common.memo' => 'メモ',
      'item.common.wishSeason' => 'いつほしい？',
      'item.common.wishDate' => 'ほしい日',
      'item.common.url' => 'URL',
      'item.common.price' => '価格',
      'item.common.purchasePlanDate' => 'かう予定の日',
      'item.common.sentDate' => 'わたした日',
      'item.common.buyerName' => 'かった人',
      'item.common.currencyFormat' => ({required int price}) => '¥${price}',
      'item.common.currencySymbol' => '¥',
      'item.itemsPage.title' => 'ほしいもの',
      'item.itemsPage.add' => 'ほしいものを追加',
      'item.itemsPage.notSelectedGroupDialog.title' => 'グループが選択されていません',
      'item.itemsPage.notSelectedGroupDialog.message' =>
        'グループを選択してからほしいものを追加して下さい',
      'item.itemsPage.account' => 'アカウント',
      'item.itemsPage.completeChangeGroup' => 'グループを切り替えました。',
      'item.itemsPage.itemEmpty' => 'ほしいものが見つかりませんでした。',
      'item.itemsPage.selectNumberText' => ({
        required int length,
      }) => '${length}件選択',
      'item.itemsPage.wishRankFormat' => ({
        required String value,
      }) => '星${value}',
      'item.itemsPage.sortOrder' => '並び替え',
      'item.itemsPage.loadError' => '読み込めませんでした。再度お試しください。',
      'item.itemsPage.retry' => '再試行',
      'item.itemsPage.wanterFilterFormat' => ({
        required String name,
      }) => 'ほしい人: ${name}',
      'item.itemsPage.clearFilters' => ({
        required int count,
      }) => 'すべて解除 (${count})',
      'item.itemsPage.clearFiltersTooltip' => ({
        required int count,
      }) => '適用中の条件${count}件をすべて解除',
      'item.itemPage.deletedItem' =>
        'ほしいものが見つかりませんでした。 削除された可能性があります。\n再度操作して下さい。',
      'item.itemPage.wishSeason.hint' => '例：クリスマス、誕生日',
      'item.itemPage.purchaseSection.title' => '購入/購入予定情報',
      'item.itemPage.purchaseSection.message' => '以降の内容はグループ内の大人にだけ表示されます',
      'item.itemPage.purchase' => '購入/購入予定',
      'item.itemPage.reserve' => '購入予定にする',
      'item.itemPage.transfer.menu' => '別のグループへ',
      'item.itemPage.transfer.copy' => '別のグループにコピー',
      'item.itemPage.transfer.move' => '別のグループに移動',
      'item.itemPage.transfer.selectGroup' => '送り先のグループを選択',
      'item.itemPage.transfer.noDestination' => 'コピー・移動できる他のグループがありません。',
      'item.itemPage.transfer.copied' => 'コピーしました。',
      'item.itemPage.transfer.moved' => '移動しました。',
      'item.itemEditPage.metadata.filled' => 'ページの情報から入力しました',
      'item.itemEditPage.metadata.loading' => '商品情報を取得中',
      'item.itemEditPage.metadata.success' => '商品情報を取得しました',
      'item.itemEditPage.metadata.noImage' => '画像は見つかりませんでした',
      'item.itemEditPage.metadata.failed' => '商品情報を取得できませんでした。このまま保存できます',
      'item.itemEditPage.metadata.offline' => '接続できませんでした。URLを残して、あとで再試行できます',
      'item.itemEditPage.metadata.retry' => '再試行',
      'item.itemEditPage.metadata.manual' => '手入力する',
      'item.itemEditPage.editTitle' => 'ほしいものを編集',
      'item.itemEditPage.createTitle' => 'ほしいものを作成',
      'item.itemEditPage.wishSeason.hint' => '例：クリスマス、誕生日',
      'item.itemEditPage.wishDate.hint' => '具体的な日付が決まっている場合に入力して下さい',
      'item.itemEditPage.addUrl' => 'URLを追加',
      'item.purchasePage.purchase' => '購入/購入予定情報',
      'item.purchasePage.surprise.label' => 'サプライズ',
      'item.purchasePage.surprise.caption' => '状況を子供に知られたくない',
      'item.purchasePage.purchasePlanDate.hint' => '予定日が決まっている場合に入力して下さい',
      'item.purchasePage.sentDate.hint' => 'わたした日を入力すると「購入済」になります',
      'item.purchasePage.reservedByOther' => '予約した人だけが編集・解除できます',
      'item.reserveSheet.detail' => '詳しく入力',
      'item.reserveSheet.success' => '購入予定にしました',
      'item.purchaseConflict.title' => '登録できませんでした',
      'item.purchaseConflict.reservedBy' => ({
        required String name,
      }) => '${name}さんが先に購入情報を登録しました。',
      'item.purchaseConflict.reserved' => '他のメンバーが先に購入情報を登録しました。',
      'item.purchaseConflict.reservedByYou' => 'すでに予約済みです。',
      'item.purchaseConflict.unknown' => 'すでに予約されています。最新の状況を確認してください。',
      'item.purchaseConflict.changed' => '購入の状況が変わりました。最新の状況を確認してください。',
      'item.purchaseConflict.deleted' => 'このほしいものは削除されました。',
      'item.purchaseConflict.showDetail' => '詳細を見る',
      'item.purchaseConflict.backToList' => '一覧へ戻る',
      'item.incomingShare.noUrl' => '共有された内容にURLがありません',
      'item.incomingShare.openAfterEditing' => '編集を終えると共有したURLを開きます',
      'item.incomingShare.selectGroup' => '追加するグループを選択',
      'item.incomingShare.expired' => '共有の期限が切れました',
      'item.incomingShare.resume.imageTitle' => '前に共有した画像が残っています',
      'item.incomingShare.resume.title' => '前に共有したURLが残っています',
      'item.incomingShare.resume.message' => ({
        required String host,
      }) => '${host}',
      'item.incomingShare.resume.resume' => '再開',
      'item.incomingShare.resume.discard' => '破棄',
      'item.incomingShare.resume.close' => '閉じる',
      'item.incomingShare.image.tooLarge' => '画像が大きすぎます（10MB未満にしてください）',
      'item.incomingShare.image.unsupported' => 'この形式の画像は追加できません',
      'item.incomingShare.image.unreadable' => '画像を読み取れませんでした',
      'item.incomingShare.leave.imageTitle' => '共有した画像はどうしますか',
      'item.incomingShare.leave.imageMessage' =>
        'あとで続ける場合は、画像だけを24時間保持します。入力した内容は残りません。',
      'item.incomingShare.leave.title' => '共有したURLをどうしますか？',
      'item.incomingShare.leave.message' =>
        'あとで続けると、URLだけが24時間残ります。入力した内容は残りません。',
      'item.incomingShare.leave.later' => 'あとで続ける',
      'item.incomingShare.leave.discard' => '破棄',
      'item.incomingShare.leave.back' => '編集に戻る',
      'item.duplicate.title' => '同じURLのほしいものがあります',
      'item.duplicate.wanter' => ({required String name}) => 'ほしい人: ${name}',
      'item.duplicate.unset' => '未設定',
      'item.duplicate.showDetail' => '詳細を見る',
      'item.duplicate.rest' => ({required int count}) => 'ほかに${count}件',
      'item.duplicate.back' => '戻る',
      'item.duplicate.add' => 'このまま追加',
      'settings.settingsPage.title' => '設定',
      'settings.settingsPage.account.head' => 'アカウント',
      'settings.settingsPage.account.profile' => 'プロフィール',
      'settings.settingsPage.account.group' => 'グループ',
      'settings.settingsPage.account.account' => 'アカウント',
      'settings.settingsPage.account.pushNotification.title' => 'プッシュ通知',
      'settings.settingsPage.account.pushNotification.caption' =>
        'グループ内でほしいものが追加された場合に通知が受け取れます',
      'settings.settingsPage.account.wishReminder.title' => 'ほしい日のリマインダー',
      'settings.settingsPage.account.wishReminder.caption' =>
        'ほしい日の前に通知を受け取ります',
      'settings.settingsPage.layout.title' => 'レイアウト',
      'settings.settingsPage.layout.uiStyle' => 'UIスタイル',
      'settings.settingsPage.layout.themeMode' => 'テーマモード',
      'settings.settingsPage.layout.colorTheme' => 'カラー',
      'settings.settingsPage.help.head' => 'ヘルプ',
      'settings.settingsPage.help.howToUse' => 'つかい方',
      'settings.settingsPage.help.contactUs' => 'ご意見・お問い合わせ',
      'settings.settingsPage.help.developerX' => '開発者X (旧Twitter)',
      'settings.settingsPage.help.privacyPolicy' => 'プライバシーポリシー',
      'settings.settingsPage.help.license' => 'ライセンス',
      'settings.wishReminderSettingsPage.title' => 'ほしい日のリマインダー',
      'settings.wishReminderSettingsPage.enabled' => 'リマインダーを受け取る',
      'settings.wishReminderSettingsPage.description' => '通知を希望する場合だけオンにしてください',
      'settings.wishReminderSettingsPage.timing.title' => '通知タイミング',
      'settings.wishReminderSettingsPage.timing.sameDay' => '当日',
      'settings.wishReminderSettingsPage.timing.dayBefore' => '1日前',
      'settings.wishReminderSettingsPage.timing.weekBefore' => '1週間前',
      'settings.wishReminderSettingsPage.audience.title' => '通知対象',
      'settings.wishReminderSettingsPage.audience.everyone' => '子どもを含む全員を対象にする',
      'settings.wishReminderSettingsPage.audience.description' =>
        'オフの場合は大人だけが通知を受け取ります',
      'settings.accountPage.title' => 'アカウント',
      'settings.accountPage.link.head' => 'アカウント連携',
      'settings.accountPage.link.google' => 'Google',
      'settings.accountPage.link.apple' => 'Apple',
      'settings.accountPage.other.head' => 'その他',
      'settings.accountPage.other.logout' => 'ログアウト',
      'settings.accountPage.other.leave' => '退会',
      'settings.accountPage.leaveConfirmDialog.title' => '退会しますか？',
      'settings.accountPage.leaveConfirmDialog.message' =>
        '本当に退会してもよろしいですか？\nこの操作は元に戻すことができません。',
      'settings.accountLinkPage.title' => 'アカウント連携',
      'settings.accountLinkPage.meritDescription.title' =>
        'アカウント連携を行うことで、\n下記の機能をご利用いただけます。',
      'settings.accountLinkPage.meritDescription.itemizedMessages.0' =>
        'クラウドへのデータバックアップ',
      'settings.accountLinkPage.meritDescription.itemizedMessages.1' =>
        '複数端末での同時利用',
      'settings.accountLinkPage.meritDescription.itemizedMessages.2' =>
        '端末変更に伴うデータ移行',
      'settings.accountLinkPage.signInWithGoogle' => 'Googleアカウントでサインイン',
      'settings.accountLinkPage.signInWithApple' => 'Appleアカウントでサインイン',
      'user.welcomePage.start' => 'はじめる',
      'user.welcomePage.forFirstTimers' => 'はじめての方はこちら',
      'user.welcomePage.accountLink' => 'アカウント連携',
      'user.profilePage.profile' => 'プロフィール',
      'user.profilePage.ageGroupCannotBeChanged' => '年齢層は登録後に変更できません',
      'user.onboardPage.start' => 'はじめる',
      'user.onboardPage.introduction.title' => 'はじめに',
      'user.onboardPage.introduction.message' => 'まずはプロフィールを登録しましょう',
      'user.onboardPage.profile' => 'あなたは？',
      'user.onboardPage.confirm' => 'あっていますか？',
      'user.common.name' => '名前',
      'user.common.nameLabelText' => '名前 または ニックネーム',
      'user.common.ageGroup' => '年齢層',
      _ => null,
    };
  }
}
