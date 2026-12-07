import 'package:flutter/material.dart';
import 'package:smart_inventory/core/constants.dart';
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
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(
          product.name,
          style: theme.textTheme.titleMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('SKU: ${product.sku}'),
              Text(product.categoryName ?? 'Uncategorized'),
              const SizedBox(height: 4),
              Text(
                '$currencyCode ${product.price.toStringAsFixed(2)} · '
                'Quantity: ${product.quantity}',
              ),
            ],
          ),
        ),
        trailing: product.isLowStock
            ? StatusBadge(
                text: product.quantity == 0 ? 'Out of stock' : 'Low stock',
                color: theme.colorScheme.error,
              )
            : const Icon(Icons.chevron_right),
      ),
    );
  }
}
