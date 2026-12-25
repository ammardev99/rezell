// backup_restore_screen.dart
//
// Export to clipboard, import from clipboard.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../data/backup/backup_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await BackupService.copyBackupToClipboard();
      if (mounted) context.showSnack('Backup copied to clipboard');
    } catch (e) {
      if (mounted) context.showSnack('Export failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore from clipboard?'),
        content: const Text(
          'This will REPLACE all current data (company, products, customers, orders) '
          'with what is on the clipboard. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await BackupService.importFromClipboard();
      if (!mounted) return;
      context.showSnack('Data restored');
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) context.showSnack('Restore failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Restore')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Backup copies every box as pretty-printed JSON to the clipboard. '
              'Paste it into a notes app, email to yourself, or save to a cloud drive. '
              'To restore, copy a backup JSON back to the clipboard and tap Restore.',
              style: TextStyle(height: 1.4),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.upload_outlined),
              label: const Text('Copy backup to clipboard'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _import,
              icon: const Icon(Icons.download_outlined),
              label: const Text('Restore from clipboard'),
            ),
            if (_busy) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
            ],
            const SizedBox(height: 32),
            Text(
              'Schema version: ${BackupService.schemaVersion}\n'
              'Restore requires the same schema version. V2 backups will be compatible.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}