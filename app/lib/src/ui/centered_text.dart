import 'package:material_ui/material_ui.dart';

/// Centered [Text] whose lines are as even as their count allows, like CSS's
/// `text-wrap: balance`: it takes the narrowest width that still fits the
/// lines it would have at full width, so its last line is not left with a
/// single word.
///
/// For short text, such as titles and the messages of empty states, not for
/// paragraphs: it lays the text out several times to find the width. It
/// needs a bounded width and, like [LayoutBuilder], cannot sit under an
/// [IntrinsicWidth] or [IntrinsicHeight].
class CenteredText extends StatelessWidget {
  const CenteredText(this.data, {this.style, super.key});

  final String data;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = Text(data, style: style, textAlign: TextAlign.center);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) return text;
        final width = _balancedWidth(context, constraints.maxWidth);
        if (width >= constraints.maxWidth) return text;
        return Align(
          alignment: Alignment.topCenter,
          heightFactor: 1,
          child: SizedBox(width: width, child: text),
        );
      },
    );
  }

  /// The narrowest width, up to [maxWidth], at which the text keeps the
  /// number of lines it has at [maxWidth].
  double _balancedWidth(BuildContext context, double maxWidth) {
    // The style and settings [Text] lays itself out with.
    final defaults = DefaultTextStyle.of(context);
    var effective = style == null || style!.inherit
        ? defaults.style.merge(style)
        : style!;
    if (MediaQuery.boldTextOf(context)) {
      effective = effective.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: data, style: effective),
      textAlign: TextAlign.center,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: defaults.maxLines,
      locale: Localizations.maybeLocaleOf(context),
      textHeightBehavior:
          defaults.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
    );
    try {
      int lines(double width) {
        painter.layout(maxWidth: width);
        return painter.computeLineMetrics().length;
      }

      final count = lines(maxWidth);
      if (count < 2) return maxWidth;
      // At full width the text fits [count] lines; it needs at least its
      // whole length spread over them.
      var fits = maxWidth;
      var tooNarrow = painter.maxIntrinsicWidth / count;
      while (fits - tooNarrow > 1) {
        final middle = (fits + tooNarrow) / 2;
        if (lines(middle) > count) {
          tooNarrow = middle;
        } else {
          fits = middle;
        }
      }
      return fits.ceilToDouble().clamp(0, maxWidth);
    } finally {
      painter.dispose();
    }
  }
}
