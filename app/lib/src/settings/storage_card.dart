import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kronoer/l10n/app_localizations.dart';
import 'package:kronoer/src/storage/storage.dart';
import 'package:kronoer/src/storage/storage_use.dart';
import 'package:kronoer/src/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// How much Kronoer keeps on this device, worked out while the Data page is
/// open and again after every change.
final storageUseProvider = StreamProvider.autoDispose<StorageUse>(
  (ref) => ref.watch(storageUseRepositoryProvider).watchStorageUse(),
);

/// [bytes] in decimal units, as Android shows sizes (1 MB is 1,000 KB), with
/// the locale's decimal separator: one decimal under 10, none from 10 on.
/// Unit symbols are the same in every language.
String formatSize(int bytes, String locale) {
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  // 999.6 KB would round to 1,000 KB: it is 1 MB.
  while (value >= 999.5 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  final pattern = unit > 0 && value < 9.95 ? '0.#' : '#,##0';
  return '${NumberFormat(pattern, locale).format(value)} ${units[unit]}';
}

/// The Storage card at the top of the Data page: the total, a bar of the
/// three parts, and a legend with each part's size. A part with something in
/// it shows in the bar however small; one with nothing shows only in the
/// legend. Until the sizes come it shows its frame. It cannot be tapped.
class StorageCard extends ConsumerWidget {
  const StorageCard({super.key});

  /// The least share of the bar a part with something in it takes.
  static const _leastShare = 0.025;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final used = ref.watch(storageUseProvider).value;
    String size(int bytes) => formatSize(bytes, l10n.localeName);

    final parts = [
      (l10n.storagePhotos, used?.photos, scheme.primary),
      (
        l10n.storageWriting,
        used?.writing,
        scheme.primary.withValues(alpha: 0.5),
      ),
      (l10n.storageTrash, used?.trash, scheme.outline),
    ];
    final total = used?.total ?? 0;
    final body = theme.textTheme.bodyMedium;
    final title = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w500,
    );

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: const BorderRadius.all(Radius.circular(Radii.xl)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.m,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: Space.l,
                  children: [
                    Expanded(child: Text(l10n.storage, style: title)),
                    if (used != null) Text(size(total), style: title),
                  ],
                ),
                Text(
                  l10n.storageHint,
                  style: body?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: SizedBox(
                height: 8,
                child: total == 0
                    ? ColoredBox(color: scheme.surfaceContainerHighest)
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 2,
                        children: [
                          for (final (_, bytes, color) in parts)
                            if (bytes! > 0)
                              Expanded(
                                flex:
                                    (math.max(bytes / total, _leastShare) *
                                            1000)
                                        .round(),
                                child: ColoredBox(color: color),
                              ),
                        ],
                      ),
              ),
            ),
            Column(
              spacing: Space.xs,
              children: [
                for (final (name, bytes, color) in parts)
                  Row(
                    spacing: Space.s,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 8),
                      ),
                      Expanded(
                        child: Text(
                          name,
                          style: body?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                      if (bytes != null) Text(size(bytes), style: body),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.s),
      // Read as one sentence, the way the bar shows it.
      child: used == null
          ? card
          : Semantics(
              container: true,
              excludeSemantics: true,
              label: l10n.storageLabel(
                size(total),
                size(used.photos),
                size(used.writing),
                size(used.trash),
              ),
              child: card,
            ),
    );
  }
}
