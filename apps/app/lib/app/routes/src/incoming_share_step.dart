/// 共有された受信について、次に行うこと
enum IncomingShareStep { wait, notifyEditing, openPending, askResume }

/// 共有のフォームを開いてよい画面
const _openableRoutes = {
  '/items',
  '/items/item/:itemId',
  '/analyze',
  '/analyze/analyze_detail',
  '/settings',
  '/settings/groups',
  '/settings/groups/group/:groupId',
};

/// 入力の途中になり得る画面
const _editingRoutes = {
  '/items/edit',
  '/items/item/:itemId/edit',
  '/items/item/:itemId/purchase',
  '/settings/profile',
};

/// 作成フォームを開くかどうかを判断する
///
/// [route]は現在の画面のrouteテンプレート。
IncomingShareStep decideShareStep({
  required bool ready,
  required bool invitePending,
  required String? route,
  required bool formShown,
  required bool hasPending,
  required bool resumeDue,
}) {
  // 認証・登録と招待の処理を先に済ませる
  if (!ready || invitePending) {
    return IncomingShareStep.wait;
  }
  if (formShown || _editingRoutes.contains(route)) {
    return hasPending
        ? IncomingShareStep.notifyEditing
        : IncomingShareStep.wait;
  }
  if (!_openableRoutes.contains(route)) {
    return IncomingShareStep.wait;
  }
  if (hasPending) {
    return IncomingShareStep.openPending;
  }
  return resumeDue ? IncomingShareStep.askResume : IncomingShareStep.wait;
}
