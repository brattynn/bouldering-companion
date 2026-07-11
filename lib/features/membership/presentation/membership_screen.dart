import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Value;

import '../../../core/db/app_database.dart';
import '../../../core/db/database_provider.dart';
import '../../../core/utils/currency_formatting.dart';
import '../../../core/utils/date_formatting.dart';
import '../../../core/widgets/backup_settings_button.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../application/membership_providers.dart';
import 'widgets/qr_slot_card.dart';

class MembershipScreen extends ConsumerWidget {
  const MembershipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slotsAsync = ref.watch(qrSlotsProvider);
    final purchasesAsync = ref.watch(purchasesListProvider);
    final totalAsync = ref.watch(purchasesTotalCentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Membership'),
        actions: const [BackupSettingsButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Text(
            'Membership QR Codes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          slotsAsync.when(
            data: (slots) => GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: slots.length,
              itemBuilder: (context, index) => QrSlotCard(slot: slots[index]),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Purchases',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              totalAsync.when(
                data: (cents) => Text(
                  formatCurrency(cents),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          purchasesAsync.when(
            data: (purchases) {
              if (purchases.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No purchases logged yet.'),
                );
              }
              return Column(
                children: [
                  for (final purchase in purchases)
                    _PurchaseTile(purchase: purchase),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showPurchaseDialog(context, ref),
        tooltip: 'Add purchase',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _PurchaseTile extends ConsumerWidget {
  const _PurchaseTile({required this.purchase});

  final Purchase purchase;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey(purchase.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: scheme.error,
        child: Icon(Icons.delete_outline, color: scheme.onError),
      ),
      confirmDismiss: (_) => showConfirmDeleteDialog(
        context,
        title: 'Delete this purchase?',
        message: 'Removes "${purchase.description}" from your purchase history.',
      ),
      onDismissed: (_) {
        ref.read(appDatabaseProvider).purchasesDao.deletePurchase(purchase.id);
      },
      child: ListTile(
        title: Text(purchase.description),
        subtitle: Text(formatDate(purchase.date)),
        trailing: Text(
          formatCurrency(purchase.amountCents),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        onTap: () => showPurchaseDialog(context, ref, existing: purchase),
      ),
    );
  }
}

Future<void> showPurchaseDialog(
  BuildContext context,
  WidgetRef ref, {
  Purchase? existing,
}) async {
  final descController = TextEditingController(text: existing?.description ?? '');
  final amountController = TextEditingController(
    text: existing != null ? (existing.amountCents / 100).toStringAsFixed(2) : '',
  );
  var date = existing?.date ?? DateTime.now();

  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(existing == null ? 'Add Purchase' : 'Edit Purchase'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'What did you buy?'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount', prefixText: r'$'),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(formatDate(date)),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (picked != null) setState(() => date = picked);
                  },
                  child: const Text('Change'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );

  if (saved != true) return;

  final description = descController.text.trim();
  final amountCents = ((double.tryParse(amountController.text.trim()) ?? 0) * 100)
      .round();
  if (description.isEmpty || amountCents <= 0) return;

  final db = ref.read(appDatabaseProvider);
  if (existing == null) {
    await db.purchasesDao.insertPurchase(
      PurchasesCompanion.insert(
        amountCents: amountCents,
        description: description,
        date: date,
      ),
    );
  } else {
    await db.purchasesDao.updatePurchase(
      PurchasesCompanion(
        id: Value(existing.id),
        amountCents: Value(amountCents),
        description: Value(description),
        date: Value(date),
      ),
    );
  }
}
