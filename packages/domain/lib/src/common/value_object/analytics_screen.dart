/// screen_viewで送る画面名。
///
/// 実際のpathにはIDが含まれるため、登録済みrouteのテンプレートだけを持てる。
final class AnalyticsScreen {
  const AnalyticsScreen._(this.template);

  /// 一覧に無い値は[unknown]にする
  factory AnalyticsScreen.fromTemplate(String? template) =>
      template != null && templates.contains(template)
      ? AnalyticsScreen._(template)
      : unknown;

  static const unknown = AnalyticsScreen._('unknown');

  /// 登録済みrouteのテンプレート。routeを増やす場合はここにも追加する。
  static const templates = <String>{
    '/',
    '/start',
    '/start/account_link',
    '/share_link/:shareLinkId',
    '/preview',
    '/onboard_form',
    '/items',
    '/items/item/:itemId',
    '/items/item/:itemId/edit',
    '/items/item/:itemId/purchase',
    '/items/edit',
    '/analyze',
    '/analyze/analyze_detail',
    '/settings',
    '/settings/groups',
    '/settings/groups/group/:groupId',
    '/settings/profile',
    '/settings/account',
    '/settings/license',
    '/settings/ui_style',
    '/settings/color_style',
    '/settings/theme_mode',
    '/settings/wish_reminder',
  };

  final String template;

  @override
  bool operator ==(Object other) =>
      other is AnalyticsScreen && other.template == template;

  @override
  int get hashCode => template.hashCode;

  @override
  String toString() => 'AnalyticsScreen($template)';
}
