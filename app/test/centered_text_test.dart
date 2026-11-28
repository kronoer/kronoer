import 'package:flutter_test/flutter_test.dart';
import 'package:kronoer/src/ui/centered_text.dart';
import 'package:material_ui/material_ui.dart';

// The test font draws every character, spaces too, as wide as its size.
const _style = TextStyle(fontFamily: 'FlutterTest', fontSize: 10, height: 1);

Widget _host(Widget child, {double width = 200}) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(width: width, child: child),
  ),
);

void main() {
  testWidgets('evens out the lines, keeping how many there are', (
    tester,
  ) async {
    // At 200 wide: "aaaa bbbb cccc dddd" then "eeee" alone.
    const words = 'aaaa bbbb cccc dddd eeee';
    await tester.pumpWidget(_host(const Text(words, style: _style)));
    final plain = tester.getSize(find.byType(Text));

    await tester.pumpWidget(_host(const CenteredText(words, style: _style)));
    final balanced = tester.getSize(find.byType(Text));

    // "aaaa bbbb cccc" over "dddd eeee": 140 wide, still two lines.
    expect(balanced.width, inInclusiveRange(140, 141));
    expect(balanced.height, plain.height);
    // Centered in the width it was given.
    expect(tester.getCenter(find.byType(Text)).dx, 100);
  });

  testWidgets('leaves a single line as it is', (tester) async {
    await tester.pumpWidget(
      _host(const CenteredText('aaaa bbbb', style: _style)),
    );

    expect(tester.getSize(find.byType(Text)).height, 10);
    expect(find.byType(SizedBox), findsOneWidget); // Only the host's.
  });
}
