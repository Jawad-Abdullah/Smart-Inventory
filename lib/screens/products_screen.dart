import 'dart:async';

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
    final isAdmin = context.select<AuthProvider, bool>(
      (provider) => provider.isAdmin,
    );
    return Scaffold(
      body: const SafeArea(
        child: Column(
          children: [
            _ProductsControls(),
            Expanded(child: _ProductsList()),
          ],
        ),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _addProduct,
              icon: const Icon(Icons.add),
              label: const Text('Add product'),
            )
          : null,
    );
  }
}

class _ProductsControls extends StatefulWidget {
  const _ProductsControls();

  @override
  State<_ProductsControls> createState() => _ProductsControlsState();
}

class _ProductsControlsState extends State<_ProductsControls> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _updateSearch(String value) {
    context.read<ProductProvider>().setSearch(value);
    setState(() {});
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<ProductProvider>().setSearch('');
    setState(() {});
  }

  Future<void> _clearFilters() async {
    _searchController.clear();
    await context.read<ProductProvider>().clearFilters();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('product-search'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search name or SKU',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      key: const ValueKey('clear-product-search'),
                      tooltip: 'Clear search',
                      onPressed: _clearSearch,
                      icon: const Icon(Icons.clear),
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: _updateSearch,
          ),
          const SizedBox(height: 8),
          Selector<
              ProductProvider,
              ({
                int? categoryId,
                String sortBy,
                String order,
                bool lowStockOnly,
                bool hasActiveSearch,
                bool hasActiveFilters
              })>(
            selector: (_, provider) => (
              categoryId: provider.selectedCategoryId,
              sortBy: provider.sortBy,
              order: provider.order,
              lowStockOnly: provider.lowStockOnly,
              hasActiveSearch: provider.searchText.isNotEmpty,
              hasActiveFilters: provider.searchText.isNotEmpty ||
                  provider.selectedCategoryId != null ||
                  provider.sortBy != 'created_at' ||
                  provider.order != 'DESC' ||
                  provider.lowStockOnly,
            ),
            builder: (context, filters, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CategoryDropdown(
                          selectedCategoryId: filters.categoryId,
                        ),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        key: const ValueKey('product-sort-menu'),
                        tooltip: 'Sort products',
                        initialValue: filters.sortBy,
                        onSelected: (sortBy) {
                          unawaited(
                            context
                                .read<ProductProvider>()
                                .setSort(sortBy, filters.order),
                          );
                        },
                        itemBuilder: (context) => [
                          _sortMenuItem('name', 'Name', filters.sortBy),
                          _sortMenuItem('price', 'Price', filters.sortBy),
                          _sortMenuItem('quantity', 'Quantity', filters.sortBy),
                          _sortMenuItem(
                            'created_at',
                            'Newest',
                            filters.sortBy,
                          ),
                        ],
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sort),
                            SizedBox(width: 4),
                            Text('Sort'),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('sort-order-toggle'),
                        tooltip: filters.order == 'ASC'
                            ? 'Ascending; tap for descending'
                            : 'Descending; tap for ascending',
                        onPressed: () {
                          unawaited(
                            context.read<ProductProvider>().setSort(
                                  filters.sortBy,
                                  filters.order == 'ASC' ? 'DESC' : 'ASC',
                                ),
                          );
                        },
                        icon: Icon(
                          filters.order == 'ASC'
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      FilterChip(
                        key: const ValueKey('low-stock-filter'),
                        label: const Text('Low stock only'),
                        selected: filters.lowStockOnly,
                        onSelected: (_) {
                          unawaited(
                            context.read<ProductProvider>().toggleLowStock(),
                          );
                        },
                      ),
                      if (filters.hasActiveFilters)
                        TextButton.icon(
                          key: const ValueKey('clear-product-filters'),
                          onPressed: _clearFilters,
                          icon: const Icon(Icons.filter_alt_off),
                          label: const Text('Clear filters'),
                        ),
                    ],
                  ),
                  Selector<ProductProvider, ({int total, bool loading})>(
                    selector: (_, provider) => (
                      total: provider.total,
                      loading: provider.loading,
                    ),
                    builder: (context, result, _) {
                      final label =
                          '${result.total} ${result.total == 1 ? 'product' : 'products'}';
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              key: const ValueKey('product-result-count'),
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                          if (result.loading && result.total > 0)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _sortMenuItem(
    String value,
    String label,
    String selectedValue,
  ) {
    return CheckedPopupMenuItem<String>(
      key: ValueKey<String>('sort-$value'),
      value: value,
      checked: value == selectedValue,
      child: Text(label),
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({required this.selectedCategoryId});

  final int? selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>();
    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(
        value: null,
        child: Text('All categories'),
      ),
      ...categories.list.where((category) => category.id != null).map(
            (category) => DropdownMenuItem<int?>(
              value: category.id,
              child: Text(category.name, overflow: TextOverflow.ellipsis),
            ),
          ),
    ];
    final categoryExists = categories.list.any(
      (category) => category.id == selectedCategoryId,
    );
    return DropdownButtonFormField<int?>(
      key: const ValueKey('product-category-filter'),
      value: categoryExists ? selectedCategoryId : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Category',
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: items,
      onChanged: (categoryId) {
        unawaited(context.read<ProductProvider>().setCategory(categoryId));
      },
    );
  }
}

class _ProductsList extends StatefulWidget {
  const _ProductsList();

  @override
  State<_ProductsList> createState() => _ProductsListState();
}

class _ProductsListState extends State<_ProductsList> {
  final ScrollController _scrollController = ScrollController();
  List<Product> _lastRenderedProducts = const [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 320) {
      _loadMoreIfNeeded();
    }
  }

  void _loadMoreIfNeeded() {
    if (!mounted) {
      return;
    }
    final provider = context.read<ProductProvider>();
    if (provider.hasMore && !provider.isLoadingMore && !provider.loading) {
      unawaited(provider.loadMore());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Selector<
        ProductProvider,
        ({
          List<Product> products,
          bool loading,
          String? error,
          bool isLoadingMore,
          bool hasActiveFilters
        })>(
      selector: (_, provider) => (
        products: provider.list,
        loading: provider.loading,
        error: provider.error,
        isLoadingMore: provider.isLoadingMore,
        hasActiveFilters: provider.searchText.isNotEmpty ||
            provider.selectedCategoryId != null ||
            provider.lowStockOnly ||
            provider.sortBy != 'created_at' ||
            provider.order != 'DESC',
      ),
      builder: (context, state, _) {
        final productsChanged =
            !identical(_lastRenderedProducts, state.products);
        final resetScroll = productsChanged &&
            !_isAppendedPage(_lastRenderedProducts, state.products);
        if (productsChanged) {
          _lastRenderedProducts = state.products;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (resetScroll && _scrollController.hasClients) {
            _scrollController.jumpTo(0);
          }
          _fillViewportIfNeeded();
        });
        if (state.loading && state.products.isEmpty) {
          return const LoadingView(message: 'Loading products...');
        }

        return Column(
          children: [
            if (state.loading && state.products.isNotEmpty)
              const LinearProgressIndicator(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: context.read<ProductProvider>().loadProducts,
                child: _buildList(state),
              ),
            ),
          ],
        );
      },
    );
  }

  bool _isAppendedPage(List<Product> previous, List<Product> current) {
    if (previous.isEmpty || current.length <= previous.length) {
      return false;
    }
    for (var index = 0; index < previous.length; index++) {
      if (!identical(previous[index], current[index])) {
        return false;
      }
    }
    return true;
  }

  void _fillViewportIfNeeded() {
    if (!_scrollController.hasClients ||
        _scrollController.position.maxScrollExtent > 0) {
      return;
    }
    final provider = context.read<ProductProvider>();
    if (provider.hasMore && !provider.isLoadingMore && !provider.loading) {
      unawaited(provider.loadMore());
    }
  }

  Widget _buildList(
    ({
      List<Product> products,
      bool loading,
      String? error,
      bool isLoadingMore,
      bool hasActiveFilters
    }) state,
  ) {
    final hasError = state.error != null;
    final showEmpty = state.products.isEmpty && !state.loading && !hasError;
    final showInitialError = state.products.isEmpty && hasError;
    final itemCount = state.products.length +
        (showEmpty || showInitialError ? 1 : 0) +
        (hasError && state.products.isNotEmpty ? 1 : 0) +
        (state.isLoadingMore ? 1 : 0);

    return ListView.builder(
      key: const PageStorageKey<String>('products-list'),
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (showInitialError && index == 0) {
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.45,
            child: ErrorView(
              message: state.error!,
              onRetry: context.read<ProductProvider>().loadProducts,
            ),
          );
        }
        if (showEmpty && index == 0) {
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.45,
            child: EmptyView(
              icon: state.hasActiveFilters
                  ? Icons.search_off
                  : Icons.inventory_2_outlined,
              message: state.hasActiveFilters
                  ? 'No products match your filters'
                  : 'No products yet',
            ),
          );
        }
        if (hasError &&
            state.products.isNotEmpty &&
            index == state.products.length) {
          final provider = context.read<ProductProvider>();
          final loadingMoreError =
              state.error!.startsWith('Unable to load more products:');
          return Card(
            key: const ValueKey('product-list-error'),
            child: ListTile(
              leading: Icon(
                Icons.error_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(state.error!),
              trailing: IconButton(
                tooltip: 'Retry',
                onPressed: loadingMoreError
                    ? provider.loadMore
                    : provider.loadProducts,
                icon: const Icon(Icons.refresh),
              ),
            ),
          );
        }
        if (state.isLoadingMore && index == itemCount - 1) {
          return const Padding(
            key: ValueKey('product-loading-more'),
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final product = state.products[index];
        return Padding(
          key: ValueKey<String>('product-${product.id ?? product.sku}'),
          padding: const EdgeInsets.only(bottom: 8),
          child: ProductCard(
            product: product,
            onTap: () => _openProduct(product),
          ),
        );
      },
    );
  }

  Future<void> _openProduct(Product product) async {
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
}
