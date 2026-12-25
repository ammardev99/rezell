// backup_restore_screen.dart
//
// Export to clipboard, import from clipboard, selective DB clear.

import 'package:flutter/material.dart';

import '../../core/extensions.dart';
import '../../data/backup/backup_service.dart';
import '../../data/repositories/customer_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/product_repository.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  bool _busy = false;
  String? _busyLabel;

  bool _clearOrders = false;
  bool _clearItems = false;
  bool _clearCustomers = false;

  bool get _hasClearSelection => _clearOrders || _clearItems || _clearCustomers;

  Future<void> _export() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyLabel = 'Copying backup...';
    });
    try {
      await BackupService.copyBackupToClipboard();
      if (mounted) context.showSnack('Backup copied to clipboard');
    } catch (e) {
      if (mounted) context.showSnack('Export failed: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _import() async {
    if (_busy) return;
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: scheme.error),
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
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _busy = true;
      _busyLabel = 'Restoring backup...';
    });
    try {
      await BackupService.importFromClipboard();
      if (!mounted) return;
      context.showSnack('Data restored');
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) context.showSnack('Restore failed: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _clearSelectedDb() async {
    if (_busy || !_hasClearSelection) return;
    final scheme = Theme.of(context).colorScheme;

    final selectedNames = <String>[
      if (_clearOrders) 'Orders',
      if (_clearItems) 'Items',
      if (_clearCustomers) 'Customers',
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.delete_forever_outlined, color: scheme.error),
        title: const Text('Clear selected data?'),
        content: Text(
          'Permanently deletes ${selectedNames.join(', ')} from local storage. '
          'Company profile and settings remain intact. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear DB'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _busy = true;
      _busyLabel = 'Clearing selected data...';
    });
    try {
      if (_clearOrders) await OrderRepository.instance.clearAll();
      if (_clearItems) await ProductRepository.instance.clearAll();
      if (_clearCustomers) await CustomerRepository.instance.clearAll();

      if (!mounted) return;
      setState(() {
        _clearOrders = false;
        _clearItems = false;
        _clearCustomers = false;
      });
      context.showSnack('Cleared: ${selectedNames.join(', ')}');
    } catch (e) {
      if (mounted) context.showSnack('Clear failed: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final orderCount = OrderRepository.instance.getAll().length;
    final itemCount = ProductRepository.instance.getAll().length;
    final customerCount = CustomerRepository.instance.getAll().length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: const Text('Backup & Restore'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          _SectionCard(
            icon: Icons.upload_outlined,
            title: 'Export Backup',
            subtitle: 'Copy all Hive boxes as pretty-printed JSON',
            children: [
              Text(
                'Paste the JSON into a notes app, send it to yourself, or save it '
                'to cloud storage for safekeeping.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _busy ? null : _export,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.content_copy_outlined, size: 18),
                label: const Text('Copy backup to clipboard'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            icon: Icons.download_outlined,
            title: 'Restore Backup',
            subtitle: 'Overwrites local company, catalog, customers & orders',
            accentColor: scheme.error,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: scheme.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: scheme.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Copy a valid backup JSON to the clipboard first. '
                        'Restoring cannot be undone.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onErrorContainer,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _busy ? null : _import,
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.55)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: const Text('Restore from clipboard'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SectionCard(
            icon: Icons.delete_sweep_outlined,
            title: 'Clear Database',
            subtitle: 'Select specific tables to wipe locally',
            accentColor: scheme.error,
            children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _clearOrders,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _clearOrders = v ?? false),
                title: Row(
                  children: [
                    const Expanded(child: Text('Orders')),
                    _RecordCountChip(count: orderCount),
                  ],
                ),
                subtitle: const Text('Order history and receipts'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _clearItems,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _clearItems = v ?? false),
                title: Row(
                  children: [
                    const Expanded(child: Text('Items')),
                    _RecordCountChip(count: itemCount),
                  ],
                ),
                subtitle: const Text('Catalog products and bottle sizes'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _clearCustomers,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _clearCustomers = v ?? false),
                title: Row(
                  children: [
                    const Expanded(child: Text('Customers')),
                    _RecordCountChip(count: customerCount),
                  ],
                ),
                subtitle: const Text('Customer profiles, balances & empties'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: (!_busy && _hasClearSelection)
                    ? _clearSelectedDb
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                icon: const Icon(Icons.delete_forever_outlined, size: 18),
                label: const Text('Clear selected DB'),
              ),
            ],
          ),
          if (_busy) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _busyLabel ?? 'Working...',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Schema v${BackupService.schemaVersion} · Restore requires a '
                    'matching schema version (V2 backups are compatible).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordCountChip extends StatelessWidget {
  final int count;
  const _RecordCountChip({required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = '$count ${count == 1 ? 'record' : 'records'}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accentColor;
  final List<Widget> children;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badgeBg = accentColor != null
        ? accentColor!.withValues(alpha: 0.12)
        : scheme.secondaryContainer.withValues(alpha: 0.65);
    final badgeFg = accentColor ?? scheme.onSecondaryContainer;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: badgeFg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}
