import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/repositories/stock_repository.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/screens/login_screen.dart';
import 'package:smart_inventory/screens/product_form_screen.dart';
import 'package:smart_inventory/services/category_service.dart';
import 'package:smart_inventory/services/stock_service.dart';
import 'package:smart_inventory/widgets/stock_change_dialog.dart';

void main() {
  testWidgets('login stays disabled until email and password are valid',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    var loginButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Login'),
    );
    expect(loginButton.onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).at(0), 'not-an-email');
    await tester.enterText(find.byType(TextFormField).at(1), 'password');
    await tester.pump();
    loginButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Login'),
    );
    expect(loginButton.onPressed, isNull);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'staff@example.com',
    );
    await tester.pump();
    loginButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Login'),
    );
    expect(loginButton.onPressed, isNotNull);
  });

  testWidgets('product form shows required-field validation errors',
      (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CategoryProvider>(
            create: (_) => CategoryProvider(service: _TestCategoryService()),
          ),
          ChangeNotifierProvider<ProductProvider>(
            create: (_) => ProductProvider(),
          ),
        ],
        child: const MaterialApp(home: ProductFormScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final saveButton = find.widgetWithText(FilledButton, 'Add product');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(find.text('Product name is required'), findsOneWidget);
    expect(find.text('SKU is required'), findsOneWidget);
    expect(find.text('Enter a whole number'), findsOneWidget);
    expect(find.text('Enter a valid price'), findsOneWidget);
    expect(find.text('Select a category'), findsOneWidget);
  });

  testWidgets('rapid stock submissions trigger only one change',
      (tester) async {
    final provider = _BlockingStockProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider<StockProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  showDialog<StockChangeResult>(
                    context: context,
                    builder: (_) => const StockChangeDialog(
                      productId: 1,
                      productName: 'Test product',
                      userId: 1,
                      type: StockChangeType.inStock,
                    ),
                  );
                },
                child: const Text('Open stock dialog'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open stock dialog'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('stock-amount')),
      '1',
    );
    await tester.enterText(
      find.byKey(const ValueKey('stock-reason')),
      'Restock',
    );
    final submit = find.byKey(const ValueKey('submit-stock-change'));
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();

    expect(provider.calls, 1);
    provider.completion.complete(
      const StockChangeResult(
        quantityBefore: 1,
        quantityAfter: 2,
        changeAmount: 1,
      ),
    );
    await tester.pumpAndSettle();
  });
}

class _TestCategoryService extends CategoryService {
  @override
  Future<List<Category>> getAll() async =>
      const [Category(id: 1, name: 'Tools')];
}

class _BlockingStockProvider extends StockProvider {
  final Completer<StockChangeResult?> completion =
      Completer<StockChangeResult?>();
  int calls = 0;

  @override
  Future<StockChangeResult?> changeStock({
    required int productId,
    required StockChangeType type,
    required num amount,
    required String reason,
    required int userId,
  }) {
    calls++;
    return completion.future;
  }
}
