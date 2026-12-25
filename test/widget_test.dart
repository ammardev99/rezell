import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rezell/app/router.dart';
import 'package:rezell/data/models/enums.dart';
import 'package:rezell/features/orders/order_type_chooser_sheet.dart';

void main() {
  testWidgets('AppRouter exposes expected route constants', (tester) async {
    expect(AppRouter.splash, '/');
    expect(AppRouter.shell, '/shell');
    expect(AppRouter.orderEntry, '/order-entry');
    expect(AppRouter.guestOrder, '/guest-order');
    expect(AppRouter.localOrder, '/local-order');
    expect(AppRouter.routes.containsKey(AppRouter.orderEntry), isTrue);
    expect(AppRouter.routes.containsKey(AppRouter.guestOrder), isTrue);
    expect(AppRouter.routes.containsKey(AppRouter.localOrder), isTrue);
  });

  testWidgets('OrderTypeChooserSheet.show returns null when dismissed', (tester) async {
    OrderSource? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await OrderTypeChooserSheet.show(context);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Dismiss the modal barrier.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(result, isNull);
  });

  testWidgets('Guest order route builds without throwing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: AppRouter.routes,
        initialRoute: AppRouter.guestOrder,
      ),
    );

    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
