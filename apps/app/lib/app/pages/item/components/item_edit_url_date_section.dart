part of '../item_edit_page.dart';

/// 欲しい日入力を担当するセクション。
class _WishDateField extends StatelessWidget {
  const _WishDateField({required this.control});

  final FormControl<DateTime> control;

  @override
  Widget build(BuildContext context) => ReactiveDateTimePicker(
    formControl: control,
    fieldLabelText: i18n.item.common.wishDate,
    keyboardType: TextInputType.datetime,
    decoration: InputDecoration(
      labelText: i18n.item.common.wishDate,
      border: const OutlineInputBorder(),
      suffixIcon: const Icon(Icons.calendar_today),
      helperText: i18n.item.itemEditPage.wishDate.hint,
    ),
  );
}

/// URL入力と商品ページの読み取りを担当するセクション。
class _UrlFields extends HookConsumerWidget {
  const _UrlFields({required this.urlThumbnails, required this.urlTitles});

  final ValueNotifier<Map<String, String?>> urlThumbnails;
  final ValueNotifier<Map<String, String>> urlTitles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formModel = ReactiveItemFormModelForm.of(context)!;
    return ReactiveItemFormModelFormArrayBuilder(
      formControl: formModel.urlsControl,
      itemBuilder: (_, i, _, _, formModel) => _UrlField(
        key: ObjectKey(formModel.urlsControl.control('$i')),
        index: i,
        urlThumbnails: urlThumbnails,
        urlTitles: urlTitles,
      ),
    );
  }
}

class _UrlField extends HookConsumerWidget {
  const _UrlField({
    super.key,
    required this.index,
    required this.urlThumbnails,
    required this.urlTitles,
  });

  final int index;
  final ValueNotifier<Map<String, String?>> urlThumbnails;
  final ValueNotifier<Map<String, String>> urlTitles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formModel = ReactiveItemFormModelForm.of(context)!;
    final control =
        formModel.urlsControl.control('$index') as FormControl<String>;
    final previousUrl = useRef(control.value?.trim());
    final debounce = useRef<Timer?>(null);
    // 読み取りの対象にしたURL
    final target = useState<String?>(null);

    void scheduleFetch(FormControl<String> changedControl) {
      final url = changedControl.value?.trim();
      final previous = previousUrl.value;
      if (previous != null && previous != url) {
        urlThumbnails.value = {...urlThumbnails.value}..remove(previous);
        urlTitles.value = {...urlTitles.value}..remove(previous);
        target.value = null;
      }
      previousUrl.value = url;

      debounce.value?.cancel();
      debounce.value = Timer(const Duration(milliseconds: 700), () {
        final uri = Uri.tryParse(url ?? '');
        if (!context.mounted ||
            url == null ||
            uri == null ||
            !{'http', 'https'}.contains(uri.scheme) ||
            uri.host.isEmpty ||
            urlThumbnails.value.containsKey(url)) {
          return;
        }
        target.value = url;
      });
    }

    useEffect(() {
      // 表示の途中で親の状態を変えないように、後で始める
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          scheduleFetch(control);
        }
      });
      return () => debounce.value?.cancel();
    }, [control]);

    // 手入力へ切り替えて、状況の表示を閉じたURL
    final dismissed = useState<String?>(null);
    final url = target.value;
    final provider = url == null ? null : urlMetadataFetchProvider(url);
    final state = provider == null ? null : ref.watch(provider);
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted ||
            provider == null ||
            control.value?.trim() != url) {
          return;
        }
        switch (ref.read(provider)) {
          case UrlMetadataIdle():
            unawaited(ref.read(provider.notifier).fetch());
          case UrlMetadataLoaded(:final metadata):
            final imageUrl = metadata.imageUrl;
            if (imageUrl != null && !urlThumbnails.value.containsKey(url)) {
              urlThumbnails.value = {...urlThumbnails.value, url!: imageUrl};
            }
            final title = metadata.title;
            if (title != null && !urlTitles.value.containsKey(url)) {
              urlTitles.value = {...urlTitles.value, url!: title};
            }
          case UrlMetadataLoading() || UrlMetadataFailed():
            break;
        }
      });
      return null;
    }, [url, state]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReactiveOutlinedTextField<String>(
          formControlName: '$index',
          labelText: i18n.item.common.url,
          maxLength: itemConfig.maxUrlLength,
          textInputType: TextInputType.url,
          counterText: '',
          onChanged: scheduleFetch,
        ),
        if (state != null && dismissed.value != url)
          _UrlMetadataStatus(
            state: state,
            onRetry: () => unawaited(ref.read(provider!.notifier).retry()),
            onManualInput: () {
              dismissed.value = url;
              formModel.nameControl.focus();
            },
          ),
      ],
    );
  }
}

/// URLの読み取り状況を1行で示す
class _UrlMetadataStatus extends StatelessWidget {
  const _UrlMetadataStatus({
    required this.state,
    required this.onRetry,
    required this.onManualInput,
  });

  final UrlMetadataState state;
  final VoidCallback onRetry;
  final VoidCallback onManualInput;

  @override
  Widget build(BuildContext context) {
    final messages = i18n.item.itemEditPage.metadata;
    final (message, failure) = switch (state) {
      UrlMetadataIdle() => (null, null),
      UrlMetadataLoading() => (messages.loading, null),
      UrlMetadataLoaded(:final metadata) => (
        metadata.imageUrl == null ? messages.noImage : messages.success,
        null,
      ),
      UrlMetadataFailed(:final failure) => (
        failure == UrlMetadataFailure.offline
            ? messages.offline
            : messages.failed,
        failure,
      ),
    };
    if (message == null) {
      return const SizedBox.shrink();
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          if (state is UrlMetadataLoading)
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          Text(message, style: Theme.of(context).textTheme.bodySmall),
          if (failure != null)
            TextButton(onPressed: onRetry, child: Text(messages.retry)),
          if (failure == UrlMetadataFailure.offline)
            TextButton(onPressed: onManualInput, child: Text(messages.manual)),
        ],
      ),
    );
  }
}

class _UrlAddButton extends HookConsumerWidget {
  const _UrlAddButton({required this.onAdd});

  final void Function() onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    onPressed: onAdd,
    icon: const Icon(Icons.add),
    label: Text(i18n.item.itemEditPage.addUrl),
  );
}
