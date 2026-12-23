enum Preferences<T> {
  currentGroup('current_group_id', ''),
  reviewPrompt('REVIEW_PROMPT', ''),
  fcmTokenTimestamp('fcm_token_timestamp', ''),
  fcmTokenReleasePending('fcm_token_release_pending', false),
  themeColor('COLOR_STYLE', 'appColor'),
  uiStyle('UI_STYLE', 'system'),
  themeMode('THEME_MODE', 'system'),
  itemsViewLayout('ITEMS_VIEW_LAYOUT', 'grid'),
  incomingShare('INCOMING_SHARE', '');

  const Preferences(this.key, this.defaultValue);

  final String key;
  final T defaultValue;
}
