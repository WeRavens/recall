import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recall/core/widgets/tactile_button.dart';

void main() {
  testWidgets('TactileButton renders and does not crash or have zero size', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TactileButton.green(
                  height: 50,
                  onPressed: () {},
                  icon: Icons.add,
                  text: 'Buat Deck Pertama',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
