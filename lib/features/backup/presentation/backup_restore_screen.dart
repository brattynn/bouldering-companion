import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database_provider.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return const BackupService();
});

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final path = await ref.read(backupServiceProvider).exportBackup();
      if (!mounted) return;
      if (path != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Backup saved to $path')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Restore from backup?',
      message:
          'This replaces all current routes, visits, purchases, and QR '
          'codes with the contents of the backup file. This cannot be undone.',
      confirmLabel: 'Restore',
    );
    if (!confirmed) return;

    setState(() => _busy = true);
    try {
      // Close the current DB connection first so the file isn't locked
      // while we overwrite it, then invalidate again after writing so the
      // next connection is guaranteed to open only after the restore
      // finishes, not a stale in-between state.
      ref.invalidate(appDatabaseProvider);
      final imported = await ref.read(backupServiceProvider).importBackup();
      ref.invalidate(appDatabaseProvider);

      if (!mounted) return;
      if (imported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Your data is stored only on this device. Use export to save '
            'a backup file you can keep somewhere safe (a cloud drive, '
            'USB, etc.), and import to restore from one — for example '
            'after switching devices.',
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: const Icon(Icons.upload_outlined),
            label: const Text('Export Backup'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _import,
            icon: const Icon(Icons.download_outlined),
            label: const Text('Import Backup'),
          ),
          if (_busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
