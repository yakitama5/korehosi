import 'dart:async';

import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:collection/collection.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/pages/item/components/duplicate_item_dialog.dart';
import 'package:flutter_app/app/pages/item/components/incoming_share_dialogs.dart';
import 'package:flutter_app/app/pages/item/components/item_image_carousel_slider.dart';
import 'package:flutter_app/app/pages/item/components/items_empty_image.dart';
import 'package:flutter_app/app/pages/item/components/rating_icon.dart';
import 'package:flutter_app/app/pages/item/controllers/item_edit_form_controller.dart';
import 'package:flutter_app/app/routes/src/routes_data.dart';
import 'package:flutter_app/i18n/strings.g.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:nested/nested.dart';
import 'package:packages_application/item.dart';
import 'package:packages_application/share.dart';
import 'package:packages_designsystem/i18n.dart';
import 'package:packages_designsystem/widgets.dart';
import 'package:packages_domain/common.dart';
import 'package:packages_domain/item.dart';
import 'package:reactive_date_time_picker/reactive_date_time_picker.dart';
import 'package:reactive_flutter_rating_bar/reactive_flutter_rating_bar.dart';
import 'package:reactive_forms/reactive_forms.dart';

part 'components/item_edit_image_section.dart';
part 'components/item_edit_url_date_section.dart';

class ItemEditPage extends HookConsumerWidget with RouteAware {
  const ItemEditPage({super.key, this.shareId});

  /// 他アプリからの共有で開いた場合の受信ID
  final IncomingShareId? shareId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = i18n.item.itemEditPage;

    final itemId = ref.watch(ItemDetailProviders.itemIdProvider);
    final item = ref.watch(ItemDetailProviders.itemProvider);

    return item.when(
      data: (itemData) => _ItemForm(
        shareId: shareId,
        item: itemData,
        titleData: itemId == null ? messages.createTitle : messages.editTitle,
      ),
      error: ErrorView.new,
      // すぐ表示されるはずなので、何も表示しない
      loading: () => const SizedBox.shrink(),
    );
  }
}

/// 入力フォーム
class _ItemForm extends HookConsumerWidget {
  const _ItemForm({this.titleData, this.item, this.shareId});

  final IncomingShareId? shareId;
  final String? titleData;
  final Item? item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 入力中のフォームを作り直さないよう、共有された内容は開いた時に1回だけ読む
    final shared = useMemoized(() {
      final id = shareId;
      if (id == null) {
        return null;
      }
      final shares = ref.read(incomingSharesProvider.notifier);
      final share = shares.find(id);
      if (share == null) {
        return null;
      }
      final imagePath = shares.imagePathOf(share);
      return (
        url: share.url,
        image: imagePath == null
            ? null
            : XFile(imagePath, mimeType: share.image!.mimeType),
      );
    }, [shareId]);
    // 内容を設定できた受信だけを、このフォームの下書きとして扱う
    final activeShareId = shared == null ? null : shareId;
    final draft = useMemoized(
      () => shared == null
          ? ItemEditFormDraft.fromItem(item)
          : ItemEditFormDraft.fromShare(shared.url, image: shared.image),
      [item?.id, shareId],
    );
    final urlThumbnails = useState<Map<String, String?>>(
      draft.urlThumbnails,
    );
    final wishDateControl = useMemoized(
      () => FormControl<DateTime>(value: draft.wishDate),
      [item?.id],
    );
    // 読み取った商品名。取得できた順に並ぶ。
    final urlTitles = useState<Map<String, String>>({});
    _useHandOver(ref, activeShareId);
    _useExpiredNotice(expired: shareId != null && shared == null);
    useStream(wishDateControl.valueChanges);
    useEffect(() => wishDateControl.dispose, [wishDateControl]);

    return ItemFormModelFormBuilder(
      model: draft.model,
      builder: (context, formModel, child) => Nested(
        children: [
          PopScopeDirtyConfirm(
            dirty:
                (ReactiveItemFormModelForm.of(context)?.form.dirty ?? false) ||
                wishDateControl.dirty,
            onConfirmLeave: activeShareId == null
                ? null
                : () => _confirmLeaveShare(context, ref, activeShareId),
          ),
          const UnfocusOnTap(),
        ],
        child: Scaffold(
          appBar: AppBar(
            title: Text(titleData ?? ''),
            actions: [
              _Submit(
                shareId: activeShareId,
                urlThumbnails: urlThumbnails,
                wishDateControl: wishDateControl,
              ),
              const Gap(8),
              if (item != null) const _DeleteButton(),
            ],
          ),
          body: SingleChildScrollView(
            child: PagePadding(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ImageFields(urlThumbnails: urlThumbnails),
                  const Gap(16),
                  _NameField(
                    urlTitles: urlTitles,
                    autofillEnabled: item == null,
                  ),
                  const Gap(16),
                  const _WanterNameField(),
                  const _WishRankField(),
                  const Gap(64),
                  const _WishSeasonField(),
                  const Gap(16),
                  _WishDateField(control: wishDateControl),
                  const Gap(16),
                  _UrlFields(
                    urlThumbnails: urlThumbnails,
                    urlTitles: urlTitles,
                  ),
                  _UrlAddButton(
                    onAdd: () {
                      formModel.addUrlsItem('');
                    },
                  ),
                  const Gap(16),
                  const _MemoField(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 共有の受信を、表示している間はこのフォームの下書きにする
void _useHandOver(WidgetRef ref, IncomingShareId? shareId) {
  final shares = ref.read(incomingSharesProvider.notifier);
  final shown = ref.read(shownIncomingShareProvider.notifier);
  useEffect(() {
    if (shareId == null) {
      return null;
    }
    var active = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (active) {
        unawaited(shares.handOver(shareId));
      }
    });
    // タブの切り替えなど、戻る確認を通らずに閉じる場合がある
    return () {
      active = false;
      scheduleMicrotask(() => shown.release(shareId));
    };
  }, [shareId]);
}

/// 開くまでに期限が切れた場合は、空のフォームになる理由を伝える
void _useExpiredNotice({required bool expired}) {
  useEffect(() {
    if (expired) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => SnackBarManager.showInfoSnackBar(
          i18n.item.incomingShare.expired,
        ),
      );
    }
    return null;
  }, [expired]);
}

/// 共有から始めた作成を閉じる前に、URLを残すかを尋ねる
Future<bool> _confirmLeaveShare(
  BuildContext context,
  WidgetRef ref,
  IncomingShareId shareId,
) async {
  final shares = ref.read(incomingSharesProvider.notifier);
  final action = await showShareLeaveDialog(
    context,
    imageOnly: shares.find(shareId)?.url == null,
  );
  switch (action) {
    case ShareLeaveAction.later:
      return true;
    case ShareLeaveAction.discard:
      await shares.discard(shareId);
      return true;
    case ShareLeaveAction.back || null:
      return false;
  }
}

/// 保存ボタン
class _Submit extends HookConsumerWidget with PresentationMixin {
  const _Submit({
    required this.urlThumbnails,
    required this.wishDateControl,
    this.shareId,
  });

  final IncomingShareId? shareId;

  final ValueNotifier<Map<String, String?>> urlThumbnails;
  final FormControl<DateTime> wishDateControl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 重複の確認を含めた保存の間は、押せないようにする
    final saving = useState(false);
    final guard = useRef(false);

    return SaveButton(
      onPressed: saving.value
          ? null
          : () async {
              if (guard.value) {
                return;
              }
              guard.value = saving.value = true;
              try {
                if (await _confirmDuplicate(context, ref) && context.mounted) {
                  await onSave(context, ref);
                }
              } finally {
                guard.value = false;
                if (context.mounted) {
                  saving.value = false;
                }
              }
            },
    );
  }

  /// 作成の場合は、同じURLのほしい物があれば確認する。保存に進むならtrue。
  Future<bool> _confirmDuplicate(BuildContext context, WidgetRef ref) async {
    final formModel = ReactiveItemFormModelForm.of(context)!;
    if (ref.read(ItemDetailProviders.itemIdProvider) != null ||
        formModel.form.invalid) {
      // 入力の誤りは保存の処理で示す
      return true;
    }
    final urls = ItemEditSubmission.fromForm(
      form: formModel,
      wishDate: wishDateControl.value,
      urlThumbnails: urlThumbnails.value,
    ).urls;
    final duplicates = await ref.read(itemUsecaseProvider).findDuplicates(urls);
    if (!context.mounted) {
      return false;
    }
    if (duplicates.isEmpty) {
      return true;
    }

    switch (await showDuplicateItemDialog(context, items: duplicates)) {
      case AddDuplicateItem():
        return true;
      case ShowDuplicateItem(:final itemId):
        // 入力中のフォームを残して、上に開く
        if (context.mounted) {
          unawaited(ItemRouteData(itemId.value).push<void>(context));
        }
        return false;
      case null:
        return false;
    }
  }

  Future<void> onSave(BuildContext context, WidgetRef ref) async {
    await execute(
      action: () async {
        // 入力チェック判定
        final formModel = ReactiveItemFormModelForm.of(context)!;
        if (formModel.form.invalid) {
          formModel.form.markAllAsTouched();
          return;
        }

        final navigator = Navigator.of(context);

        final submission = ItemEditSubmission.fromForm(
          form: formModel,
          wishDate: wishDateControl.value,
          urlThumbnails: urlThumbnails.value,
        );

        // 登録 or 更新
        final itemId = ref.read(ItemDetailProviders.itemIdProvider);
        final usecase = ref.read(itemUsecaseProvider);
        final controller = ItemEditFormController(
          add: (value) => usecase.add(
            selectedImages: value.selectedImages,
            name: value.name,
            wanterName: value.wanterName,
            wishRank: value.wishRank,
            wishSeason: value.wishSeason,
            wishDate: value.wishDate,
            urls: value.urls,
            urlThumbnails: value.urlThumbnails,
            memo: value.memo,
            generateItemDetailRoute: (id) => ItemRouteData(id.value).location,
            inputSource: shareId == null
                ? ItemInputSource.manual
                : ItemInputSource.share,
          ),
          update: (id, value) => usecase.update(
            itemId: id,
            selectedImages: value.selectedImages,
            name: value.name,
            wanterName: value.wanterName,
            wishRank: value.wishRank,
            wishSeason: value.wishSeason,
            wishDate: value.wishDate,
            urls: value.urls,
            urlThumbnails: value.urlThumbnails,
            memo: value.memo,
          ),
        );
        await controller.save(
          itemId: itemId,
          submission: submission,
        );

        // 保存できた共有は残さない
        final completed = shareId;
        if (completed != null) {
          await ref.read(incomingSharesProvider.notifier).complete(completed);
        }

        // 遷移元にポップ
        navigator.pop();
      },
    );
  }
}

/// 削除ボタン
class _DeleteButton extends HookConsumerWidget with PresentationMixin {
  const _DeleteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      DeleteButton(onPressed: () => onDelete(context, ref));

  Future<void> onDelete(BuildContext context, WidgetRef ref) async {
    // 削除確認

    final item = await ref.read(ItemDetailProviders.itemProvider.future);
    if (!context.mounted) {
      return;
    }

    final messages = commonI18n.common.deleteConfirmDialog;
    final result = await showOkCancelAlertDialog(
      context: context,
      title: messages.title,
      message: messages.message(name: item?.name ?? ''),
    );
    if (result != OkCancelResult.ok) {
      return;
    }

    // 削除処理
    if (!context.mounted) {
      return;
    }
    await execute(
      action: () async {
        final itemId = ref.read(ItemDetailProviders.itemIdProvider);
        await ref.read(itemUsecaseProvider).delete(itemId: itemId!);

        // 一覧画面に戻る
        if (context.mounted) {
          const ItemsRouteData().go(context);
        }
      },
      successMessage: commonI18n.common.deletionComplete,
    );
  }
}

/// 欲しい物の名称
class _NameField extends HookConsumerWidget {
  const _NameField({required this.urlTitles, required this.autofillEnabled});

  final ValueNotifier<Map<String, String>> urlTitles;

  /// 作成の場合だけ自動で入力する
  final bool autofillEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final control = ReactiveItemFormModelForm.of(context)!.nameControl;
    final titles = useValueListenable(urlTitles);
    final candidate = autofillEnabled
        ? autofillName(titles.values.firstOrNull)
        : null;
    final autofilled = useRef<String?>(null);
    useStream(control.valueChanges);

    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final previous = autofilled.value;
        if (!context.mounted ||
            (candidate == null && previous == null) ||
            control.hasFocus ||
            !canAutofill(control, previous: previous)) {
          return;
        }
        autofilled.value = candidate;
        // 利用者の変更ではないため、dirtyにしない
        control.value = candidate;
      });
      return null;
    }, [candidate]);

    final showsNotice =
        autofilled.value != null &&
        control.value == autofilled.value &&
        !control.dirty;

    return ReactiveOutlinedTextField<String>(
      formControlName: ItemFormModelForm.nameControlName,
      labelText: i18n.item.common.itemName,
      maxLength: itemConfig.maxNameLength,
      isRequired: true,
      helperText: showsNotice ? i18n.item.itemEditPage.metadata.filled : null,
    );
  }
}

class _WanterNameField extends HookConsumerWidget {
  const _WanterNameField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // グループ内のユーザーを候補に上げる
    final userNames = ref
        .watch(wanterNameSuggestionProvider)
        .value
        ?.nonNulls
        // 重複の削除
        .toSet()
        .toList();

    return ReactiveOutlinedRawAutocomplete(
      formControlName: ItemFormModelForm.wanterNameControlName,
      labelText: i18n.item.common.wanterName,
      maxLength: itemConfig.maxWanterNameLength,
      options: userNames ?? [],
    );
  }
}

class _WishRankField extends HookConsumerWidget {
  const _WishRankField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ReactiveRatingBarBuilder<double>(
      formControlName: ItemFormModelForm.wishRankControlName,
      decoration: InputDecoration(
        label: Text(i18n.item.common.wishRank),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
      ),
      allowHalfRating: true,
      itemBuilder: (BuildContext context, int index) => const RatingIcon(),
    );
  }
}

class _WishSeasonField extends HookConsumerWidget {
  const _WishSeasonField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ReactiveOutlinedTextField<String>(
      formControlName: ItemFormModelForm.wishSeasonControlName,
      labelText: i18n.item.common.wishSeason,
      hintText: i18n.item.itemEditPage.wishSeason.hint,
      maxLength: itemConfig.maxWishSeasonLength,
    );
  }
}

class _MemoField extends HookConsumerWidget {
  const _MemoField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ReactiveOutlinedTextField<String>(
      formControlName: ItemFormModelForm.memoControlName,
      labelText: i18n.item.common.memo,
      maxLines: 5,
      maxLength: itemConfig.maxMemoLength,
    );
  }
}
