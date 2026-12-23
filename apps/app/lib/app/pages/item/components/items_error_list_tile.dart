import 'package:flutter/material.dart';
import 'package:flutter_app/i18n/strings.g.dart';

class ItemsErrorListTile extends StatelessWidget {
  const ItemsErrorListTile({
    super.key,
    required this.indexInPage,
    required this.isLoading,
    required this.error,
    this.onRetry,
  });

  final int indexInPage;
  final bool isLoading;
  final String error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return indexInPage == 0
        ? ListTile(
            leading: const Icon(Icons.warning_rounded),
            title: SelectableText(error),
            trailing: onRetry != null
                ? FilledButton.icon(
                    onPressed: isLoading ? null : onRetry,
                    label: Text(i18n.item.itemsPage.retry),
                    icon: const Icon(Icons.refresh_rounded),
                  )
                : const SizedBox.shrink(),
          )
        : const SizedBox.shrink();
  }
}
