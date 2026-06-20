import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrolltax/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('scrolltax/accessibility');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (call) async {
          if (call.method == 'canDrawOverlays') {
            return false;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
  });

  testWidgets('shows ScrollTax capability bench', (tester) async {
    await tester.pumpWidget(const ScrollTaxApp());
    await tester.pump();

    expect(find.text('ScrollTax Capability Bench'), findsOneWidget);
    expect(find.text('Accessibility'), findsOneWidget);
    expect(find.text('Overlay Permission'), findsOneWidget);
    expect(find.text('Target App Time'), findsOneWidget);
    expect(find.byIcon(Icons.block), findsOneWidget);
  });
}
