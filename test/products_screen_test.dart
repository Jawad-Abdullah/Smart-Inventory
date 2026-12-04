import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/screens/products_screen.dart';
import 'package:smart_inventory/services/category_service.dart';
import 'package:smart_inventory/services/product_service.dart';

void main() {
  late _PagedProductService productService;
  late ProductProvider productProvider;

  setUp(() {
    productService = _PagedProductService();
    productProvider = ProductProvider(service: productService);
  });

  tearDown(() {
    productProvider.dispose();
  });

  testWidgets('shows filters, result count and empty search state',
      (tester) async {
    await _pumpProductsScreen(tester, productProvider);
    expect(find.byKey(const ValueKey('product-search')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('product-category-filter')), findsOneWidget);
    expect(find.byKey(const ValueKey('product-sort-menu')), findsOneWidget);
    expect(find.text('Low stock only'), findsOneWidget);
    expect(find.text('25 products'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('product-search')),
      'not-found',
    );
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.text('No products match your filters'), findsOneWidget);
    expect(find.byKey(const ValueKey('clear-product-filters')), findsOneWidget);
    expect(productProvider.total, 0);

    await tester.tap(find.byKey(const ValueKey('clear-product-filters')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('clear-product-filters')), findsNothing);
    expect(productProvider.total, 25);
  });

  testWidgets('category, low-stock and sort controls filter together',
      (tester) async {
    await _pumpProductsScreen(tester, productProvider);

    await tester.tap(find.byKey(const ValueKey('product-category-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    expect(productProvider.list.every((product) => product.categoryId == 2),
        isTrue);

    await tester.tap(find.byKey(const ValueKey('low-stock-filter')));
    await tester.pumpAndSettle();
    expect(
        productProvider.list.every((product) => product.quantity < 5), isTrue);

    await tester.tap(find.byKey(const ValueKey('product-sort-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sort-price')));
    await tester.pumpAndSettle();
    expect(productProvider.sortBy, 'price');
    expect(productProvider.list.every((product) => product.categoryId == 2),
        isTrue);
    expect(
        productProvider.list.every((product) => product.quantity < 5), isTrue);
  });

  testWidgets('scrolling near the bottom loads the next page', (tester) async {
    await _pumpProductsScreen(tester, productProvider);
    expect(productProvider.list, hasLength(10));

    await tester.drag(
      find.byKey(const PageStorageKey<String>('products-list')),
      const Offset(0, -1800),
    );
    await tester.pumpAndSettle();

    expect(productProvider.page, 2);
    expect(productProvider.list, hasLength(20));
    expect(productProvider.list.any((product) => product.name == 'Item 19'),
        isTrue);
  });
}

Future<void> _pumpProductsScreen(
  WidgetTester tester,
  ProductProvider productProvider,
) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<CategoryProvider>(
          create: (_) => CategoryProvider(service: _TestCategoryService()),
        ),
        ChangeNotifierProvider<ProductProvider>.value(
          value: productProvider,
        ),
      ],
      child: const MaterialApp(home: ProductsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

class _PagedProductService extends ProductService {
  final List<Product> _products = List<Product>.generate(
    25,
    (index) => Product(
      id: index + 1,
      name: 'Item $index',
      sku: 'SKU-$index',
      quantity: index % 6,
      price: 5 + index.toDouble(),
      categoryId: index.isEven ? 1 : 2,
      categoryName: index.isEven ? 'Tools' : 'Food',
      createdAt:
          DateTime(2024, 1, 1).add(Duration(days: index)).toIso8601String(),
      updatedAt:
          DateTime(2024, 1, 1).add(Duration(days: index)).toIso8601String(),
    ),
  );

  List<Product> _filtered({
    String? search,
    int? categoryId,
    bool lowStockOnly = false,
    String sortBy = 'created_at',
    String order = 'DESC',
  }) {
    final normalizedSearch = search?.toLowerCase().trim() ?? '';
    final result = _products.where((product) {
      return (normalizedSearch.isEmpty ||
              product.name.toLowerCase().contains(normalizedSearch) ||
              product.sku.toLowerCase().contains(normalizedSearch)) &&
          (categoryId == null || product.categoryId == categoryId) &&
          (!lowStockOnly || product.quantity < 5);
    }).toList();
    result.sort((first, second) {
      final comparison = switch (sortBy) {
        'name' => first.name.compareTo(second.name),
        'price' => first.price.compareTo(second.price),
        'quantity' => first.quantity.compareTo(second.quantity),
        _ => first.createdAt.compareTo(second.createdAt),
      };
      return order == 'ASC' ? comparison : -comparison;
    });
    return result;
  }

  @override
  Future<List<Product>> getProducts({
    String? search,
    int? categoryId,
    String sortBy = 'created_at',
    String order = 'DESC',
    bool lowStockOnly = false,
    int limit = 10,
    int offset = 0,
  }) async {
    final filtered = _filtered(
      search: search,
      categoryId: categoryId,
      lowStockOnly: lowStockOnly,
      sortBy: sortBy,
      order: order,
    );
    if (offset >= filtered.length) {
      return [];
    }
    return filtered.skip(offset).take(limit).toList();
  }

  @override
  Future<int> getProductsCount({
    String? search,
    int? categoryId,
    bool lowStockOnly = false,
  }) async {
    return _filtered(
      search: search,
      categoryId: categoryId,
      lowStockOnly: lowStockOnly,
    ).length;
  }
}

class _TestCategoryService extends CategoryService {
  @override
  Future<List<Category>> getAll() async => const [
        Category(id: 1, name: 'Tools'),
        Category(id: 2, name: 'Food'),
      ];
}
