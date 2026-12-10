import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/data/models/stock_history.dart';
import 'package:smart_inventory/providers/auth_provider.dart';
import 'package:smart_inventory/providers/history_provider.dart';
import 'package:smart_inventory/widgets/empty_view.dart';
import 'package:smart_inventory/widgets/error_view.dart';
import 'package:smart_inventory/widgets/loading_view.dart';
import 'package:smart_inventory/widgets/stock_history_tile.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late HistoryProvider _historyProvider;
  String _observedSearch = '';

  @override
  void initState() {
    super.initState();
    _historyProvider = context.read<HistoryProvider>();
    _observedSearch = _historyProvider.search;
    _historyProvider.addListener(_syncSearchController);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _historyProvider.list.isEmpty &&
          !_historyProvider.loading) {
        _historyProvider.refresh();
      }
    });
  }

  @override
  void dispose() {
    _historyProvider.removeListener(_syncSearchController);
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _syncSearchController() {
    final search = _historyProvider.search;
    if (search == _observedSearch) {
      return;
    }
    _observedSearch = search;
    _searchController.value = TextEditingValue(
      text: search,
      selection: TextSelection.collapsed(offset: search.length),
    );
    if (mounted) {
      setState(() {});
    }
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 320) {
      final provider = context.read<HistoryProvider>();
      if (provider.hasMore && !provider.loading && !provider.isLoadingMore) {
        unawaited(provider.loadMore());
      }
    }
  }

  Future<void> _selectDateRange() async {
    final provider = context.read<HistoryProvider>();
    final now = DateTime.now();
    final initial = provider.fromDate != null && provider.toDate != null
        ? DateTimeRange(
            start: provider.fromDate!,
            end: provider.toDate!,
          )
        : null;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, now.month, now.day),
      initialDateRange: initial,
    );
    if (range != null && mounted) {
      await provider.setDateRange(range);
    }
  }

  String _dateRangeLabel(HistoryProvider provider) {
    final fromDate = provider.fromDate;
    final toDate = provider.toDate;
    if (fromDate == null || toDate == null) {
      return 'Date range';
    }
    return '${_formatDate(fromDate)} – ${_formatDate(toDate)}';
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthProvider, int?>(
      (provider) => provider.currentUser?.id,
    );
    return Column(
      children: [
        _buildFilters(userId),
        Expanded(child: _HistoryList(scrollController: _scrollController)),
      ],
    );
  }

  Widget _buildFilters(int? userId) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          TextField(
            key: const ValueKey('history-search'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search product name',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        context.read<HistoryProvider>().setSearch('');
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: context.read<HistoryProvider>().setSearch,
          ),
          const SizedBox(height: 8),
          Selector<
              HistoryProvider,
              ({
                int? productId,
                int? userId,
                DateTime? fromDate,
                DateTime? toDate,
                bool active
              })>(
            selector: (_, provider) => (
              productId: provider.productId,
              userId: provider.userId,
              fromDate: provider.fromDate,
              toDate: provider.toDate,
              active: provider.productId != null ||
                  provider.userId != null ||
                  provider.fromDate != null ||
                  provider.toDate != null ||
                  provider.search.isNotEmpty,
            ),
            builder: (context, filters, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('history-date-range'),
                        onPressed: _selectDateRange,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                            _dateRangeLabel(context.read<HistoryProvider>())),
                      ),
                      FilterChip(
                        key: const ValueKey('history-mine-only'),
                        label: const Text('Mine only'),
                        selected: userId != null && filters.userId == userId,
                        onSelected: userId == null
                            ? null
                            : (selected) {
                                unawaited(
                                  context
                                      .read<HistoryProvider>()
                                      .setMineOnly(selected, userId),
                                );
                              },
                      ),
                    ],
                  ),
                  if (filters.productId != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        avatar:
                            const Icon(Icons.inventory_2_outlined, size: 18),
                        label: Text('Product #${filters.productId}'),
                      ),
                    ),
                  if (filters.active)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const ValueKey('clear-history-filters'),
                        onPressed: () {
                          _searchController.clear();
                          context.read<HistoryProvider>().clearFilters();
                        },
                        child: const Text('Clear filters'),
                      ),
                    ),
                  Selector<HistoryProvider, ({int total, bool loading})>(
                    selector: (_, provider) => (
                      total: provider.total,
                      loading: provider.loading,
                    ),
                    builder: (context, result, _) {
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${result.total} '
                              '${result.total == 1 ? 'change' : 'changes'}',
                              key: const ValueKey('history-result-count'),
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
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return Selector<
        HistoryProvider,
        ({
          List<StockHistory> list,
          bool loading,
          bool loadingMore,
          bool hasMore,
          String? error
        })>(
      selector: (_, provider) => (
        list: provider.list,
        loading: provider.loading,
        loadingMore: provider.isLoadingMore,
        hasMore: provider.hasMore,
        error: provider.error,
      ),
      builder: (context, state, _) {
        if (state.loading && state.list.isEmpty) {
          return const LoadingView(message: 'Loading stock history...');
        }
        if (state.error != null && state.list.isEmpty) {
          return ErrorView(
            message: state.error!,
            onRetry: context.read<HistoryProvider>().refresh,
          );
        }
        if (state.list.isEmpty) {
          return RefreshIndicator(
            onRefresh: context.read<HistoryProvider>().refresh,
            child: ListView(
              controller: scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.55,
                  child: const EmptyView(
                    icon: Icons.history,
                    message: 'No stock history found',
                  ),
                ),
              ],
            ),
          );
        }

        final itemCount = state.list.length +
            (state.loadingMore ? 1 : 0) +
            (state.error == null ? 0 : 1);
        return RefreshIndicator(
          onRefresh: context.read<HistoryProvider>().refresh,
          child: ListView.builder(
            key: const PageStorageKey<String>('stock-history-list'),
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: itemCount,
            itemBuilder: (context, index) {
              if (state.error != null && index == state.list.length) {
                final provider = context.read<HistoryProvider>();
                return Card(
                  key: const ValueKey('history-load-error'),
                  child: ListTile(
                    title: Text(state.error!),
                    trailing: IconButton(
                      tooltip: 'Retry',
                      onPressed: provider.loadMore,
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                );
              }
              if (state.loadingMore && index == itemCount - 1) {
                return const Padding(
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
              final history = state.list[index];
              return StockHistoryTile(
                key: ValueKey<String>('history-${history.id}'),
                history: history,
                showProductName: true,
              );
            },
          ),
        );
      },
    );
  }
}
