import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:smart_inventory/providers/stock_provider.dart';
import 'package:smart_inventory/services/stock_service.dart';

class StockChangeDialog extends StatefulWidget {
  const StockChangeDialog({
    required this.productId,
    required this.productName,
    required this.userId,
    required this.type,
    super.key,
  });

  final int productId;
  final String productName;
  final int userId;
  final StockChangeType type;

  @override
  State<StockChangeDialog> createState() => _StockChangeDialogState();
}

class _StockChangeDialogState extends State<StockChangeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();
  bool _saving = false;
  String? _error;

  bool get _isStockIn => widget.type == StockChangeType.inStock;

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final stockProvider = context.read<StockProvider>();
    final result = await stockProvider.changeStock(
      productId: widget.productId,
      type: widget.type,
      amount: amount,
      reason: _reasonController.text,
      userId: widget.userId,
    );
    if (!mounted) {
      return;
    }
    if (result != null) {
      Navigator.of(context).pop(result);
      return;
    }
    setState(() {
      _saving = false;
      _error = stockProvider.error ?? 'Unable to update stock';
    });
  }

  String? _validateAmount(String? value) {
    final amount = int.tryParse(value?.trim() ?? '');
    if (amount == null || amount <= 0) {
      return 'Enter a positive whole number';
    }
    return null;
  }

  String? _validateReason(String? value) {
    if ((value?.trim().length ?? 0) < 3) {
      return 'Reason must be at least 3 characters';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final title = _isStockIn ? 'Stock In' : 'Stock Out';
    return AlertDialog(
      title: Text(title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.productName),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('stock-amount'),
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validateAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('stock-reason'),
                controller: _reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  hintText: 'e.g. Received shipment',
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 3,
                validator: _validateReason,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const ValueKey('stock-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('submit-stock-change'),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(title),
        ),
      ],
    );
  }
}
