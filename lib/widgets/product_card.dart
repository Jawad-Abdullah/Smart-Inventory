import 'package:flutter/material.dart';
import 'package:smart_inventory/core/constants.dart';
import 'package:smart_inventory/core/theme.dart';
import 'package:smart_inventory/data/models/product.dart';
import 'package:smart_inventory/widgets/status_badge.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.product,
    required this.onTap,
    super.key,
  });

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stockColor = product.quantity == 0
        ? AppTheme.danger
        : product.isLowStock
            ? AppTheme.warning
            : AppTheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${product.quantity} on hand',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: stockColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${product.sku}  ·  '
                      '${product.categoryName ?? 'Uncategorized'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    '$currencyCode ${product.price.toStringAsFixed(2)}',
                    style: theme.textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (product.quantity / (lowStockThreshold * 4))
                    .clamp(0.06, 1)
                    .toDouble(),
                minHeight: 5,
                borderRadius: BorderRadius.circular(5),
                color: stockColor,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
              if (product.isLowStock) ...[
                const SizedBox(height: 8),
                StatusBadge(
                  text:
                      product.quantity == 0 ? 'Out of stock' : 'Needs reorder',
                  color: product.quantity == 0
                      ? theme.colorScheme.error
                      : theme.colorScheme.tertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
