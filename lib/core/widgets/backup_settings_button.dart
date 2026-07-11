import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// AppBar action shown on every tab, since Backup & Restore is an
/// app-wide utility rather than something scoped to one tab.
class BackupSettingsButton extends StatelessWidget {
  const BackupSettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.settings_outlined),
      tooltip: 'Backup & Restore',
      onPressed: () => context.push('/backup'),
    );
  }
}
