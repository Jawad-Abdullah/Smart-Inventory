import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/category_provider.dart';
import 'package:smart_inventory/providers/product_provider.dart';
import 'package:smart_inventory/screens/product_details_screen.dart';
import 'package:smart_inventory/screens/product_form_screen.dart';
import 'package:smart_inventory/widgets/empty_view.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';
import 'package:smart_inventory/widgets/product_card.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<ProductProvider>().loadProducts();
      context.read<CategoryProvider>().loadCategories();
    });
  }

  Future<void> _openDetails(Product product) async {
    final id = product.id;
    if (id == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailsScreen(productId: id),
      ),
    );
    if (mounted) {
      await context.read<ProductProvider>().loadProducts();
    }
  }

  Future<void> _addProduct() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const ProductFormScreen(),
      ),
    );
    if (mounted) {
      await context.read<ProductProvider>().loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return Scaffold(
      body: _buildBody(provider),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _addProduct,
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            )
          : null,
    );
  }

  Widget _buildBody(ProductProvider provider) {
    if (provider.loading && provider.list.isEmpty) {
      return const LoadingView(message: 'Loading products...');
    }
    if (provider.error != null && provider.list.isEmpty) {
      return ErrorView(
        message: provider.error!,
        onRetry: provider.loadProducts,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadProducts,
      child: provider.list.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.65,
                  child: const EmptyView(
                    icon: Icons.inventory_2_outlined,
                    message: 'No products yet',
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount:
                  provider.list.length + (provider.error == null ? 0 : 1),
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                if (provider.error != null && index == 0) {
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.error_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(provider.error!),
                      trailing: IconButton(
                        tooltip: 'Retry',
                        onPressed: provider.loadProducts,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  );
                }
                final productIndex = index - (provider.error == null ? 0 : 1);
                final product = provider.list[productIndex];
                return ProductCard(
                  product: product,
                  onTap: () => _openDetails(product),
                );
              },
            ),
    );
  }
}
