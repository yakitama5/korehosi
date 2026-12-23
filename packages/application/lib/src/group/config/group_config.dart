import 'package:packages_application/src/group/model/group_config.dart';

/// グループの設定
const groupConfig = GroupConfig(
  initialPremium: false,
  initialItemCount: 0,
  // firestore.rules の shareLinks と functions の招待有効日数の上限と対。
  // 変える時はもう一方も直す。増やす時は Rules と Functions を先にデプロイする。
  validDays: 3,
);
