import 'package:flutter/material.dart';
import 'package:smart_inventory/data/models/stock_history.dart';

class StockHistoryTile extends StatelessWidget {
  const StockHistoryTile({
    required this.history,
    this.showProductName = false,
    super.key,
  });

  final StockHistory history;
  final bool showProductName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStockIn = history.changeAmount > 0;
    final changeColor =
        isStockIn ? theme.colorScheme.primary : theme.colorScheme.error;
    final date = DateTime.tryParse(history.createdAt);
    final dateLabel = date == null ? history.createdAt : _formatDateTime(date);
    final changeLabel = '${isStockIn ? '+' : ''}${history.changeAmount}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: changeColor.withAlpha(24),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isStockIn ? Icons.south_west : Icons.north_east,
                color: changeColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    showProductName
                        ? history.productName ?? 'Unknown product'
                        : 'Stock ${isStockIn ? 'In' : 'Out'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    history.reason,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dateLabel · ${history.userName ?? 'Unknown user'} · '
                    'On hand ${history.quantityAfter}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              changeLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: changeColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    final local = date.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }
}
