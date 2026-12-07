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
        isStockIn ? Colors.green.shade700 : theme.colorScheme.error;
    final date = DateTime.tryParse(history.createdAt);
    final dateLabel = date == null ? history.createdAt : _formatDateTime(date);
    final changeLabel =
        '${isStockIn ? '+' : ''}${history.changeAmount}';

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: changeColor.withOpacity(0.12),
          child: Icon(
            isStockIn ? Icons.south_west : Icons.north_east,
            color: changeColor,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                showProductName
                    ? history.productName ?? 'Unknown product'
                    : 'Stock ${isStockIn ? 'In' : 'Out'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              changeLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                color: changeColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showProductName) ...[
                Text('Quantity after: ${history.quantityAfter}'),
              ] else ...[
                Text('Quantity after: ${history.quantityAfter}'),
              ],
              Text('Reason: ${history.reason}'),
              Text('By: ${history.userName ?? 'Unknown user'}'),
              Text(dateLabel),
            ],
          ),
        ),
        isThreeLine: true,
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
