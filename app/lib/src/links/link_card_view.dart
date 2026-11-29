import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kronoer/l10n/app_localizations.dart';
import 'package:kronoer/src/entries/entry.dart';
import 'package:kronoer/src/theme/tokens.dart';
import 'package:kronoer/src/ui/icons.dart';
import 'package:kronoer/src/update/update_platform.dart';
import 'package:material_ui/material_ui.dart';

/// An Entry's Link card, under its text and above its Images: the page's
/// picture, title, and site. Tapping it opens the link in the browser. With
/// [onRemove], as in the editor, it has a × that removes it.
class LinkCardView extends ConsumerWidget {
  const LinkCardView({required this.card, this.onRemove, super.key});

  final LinkCard card;
  final VoidCallback? onRemove;

  static const _pictureSize = 72.0;
  static const _removeSize = 28.0;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final uri = Uri.tryParse(card.url);
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context).linkNoBrowser;
    final opened =
        uri != null &&
        await ref.read(updatePlatformProvider).openInBrowser(uri);
    if (opened) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), persist: false));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onRemove = this.onRemove;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.m),
      side: BorderSide(color: scheme.outlineVariant),
    );

    final card = Material(
      color: scheme.surfaceContainerLow,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        link: true,
        onTapHint: l10n.openLinkCardHint,
        child: InkWell(
          onTap: () => unawaited(_open(context, ref)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 92),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                10,
                10,
                onRemove == null ? 10 : 44,
                10,
              ),
              child: Row(
                spacing: Space.m,
                children: [
                  _Picture(bytes: this.card.picture, size: _pictureSize),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Text(
                          this.card.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            height: 22 / 16,
                          ),
                        ),
                        if (this.card.site.isNotEmpty)
                          Text(
                            this.card.site,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (onRemove == null) return card;

    return Stack(
      children: [
        card,
        PositionedDirectional(
          top: 0,
          end: 0,
          child: Semantics(
            container: true,
            button: true,
            label: l10n.removeLinkCard,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              child: Padding(
                // A 40 px target around the 28 px circle, 6 px in from the
                // card's corner.
                padding: const EdgeInsets.all(6),
                child: Container(
                  width: _removeSize,
                  height: _removeSize,
                  decoration: BoxDecoration(
                    color: scheme.inverseSurface,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: KIcon(
                      KIcons.x,
                      size: 16,
                      color: scheme.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The card's picture, or the link icon when it has none or it cannot be
/// shown.
class _Picture extends StatelessWidget {
  const _Picture({required this.bytes, required this.size});

  final Uint8List? bytes;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Center(
        child: KIcon(KIcons.link, size: 28, color: scheme.onSurfaceVariant),
      ),
    );
    final bytes = this.bytes;

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.s),
        child: SizedBox.square(
          dimension: size,
          child: bytes == null
              ? placeholder
              : Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}
