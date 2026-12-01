import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/category.dart';
import 'package:smart_inventory/data/models/user.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/screens/categories_screen.dart';
import 'package:smart_inventory/services/category_service.dart';

void main() {
  testWidgets('admin can add a category', (tester) async {
    final service = _FakeCategoryService();
    await tester.pumpWidget(_buildScreen(service, role: 'Admin'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Bakery');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Bakery'), findsOneWidget);
  });

  testWidgets('staff can view categories but not add them', (tester) async {
    final service = _FakeCategoryService();
    await tester.pumpWidget(_buildScreen(service, role: 'Staff'));
    await tester.pumpAndSettle();

    expect(find.text('Electronics'), findsOneWidget);
    expect(find.byTooltip('Add category'), findsNothing);
  });
}

Widget _buildScreen(_FakeCategoryService service, {required String role}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => _TestAuthProvider(role),
      ),
      ChangeNotifierProvider<CategoryProvider>(
        create: (_) => CategoryProvider(service: service),
      ),
    ],
    child: const MaterialApp(home: CategoriesScreen()),
  );
}

class _FakeCategoryService extends CategoryService {
  final List<Category> categories = [
    const Category(id: 1, name: 'Electronics'),
  ];

  @override
  Future<List<Category>> getAll() async => List.of(categories);

  @override
  Future<int> add(String name) async {
    if (categories.any(
      (category) => category.name.toLowerCase() == name.toLowerCase(),
    )) {
      throw const CategoryException('A category with this name already exists');
    }
    categories.add(Category(id: categories.length + 1, name: name.trim()));
    return categories.length;
  }
}

class _TestAuthProvider extends AuthProvider {
  _TestAuthProvider(String role)
      : _currentUser = User(
          id: 1,
          name: 'Test User',
          email: 'test@example.com',
          passwordHash: 'unused',
          role: role,
          createdAt: '2025-01-01T00:00:00.000',
        );

  final User _currentUser;

  @override
  User? get currentUser => _currentUser;

  @override
  bool get isAdmin => _currentUser.role == 'Admin';
}
