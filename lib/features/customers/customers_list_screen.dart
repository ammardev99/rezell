// customers_list_screen.dart
//
// Searchable local customer list.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/currency.dart';
import '../../core/extensions.dart';
import '../../core/phone_normalizer.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';
import 'customer_detail_screen.dart';
import 'customer_form_screen.dart';

class CustomersListScreen extends StatefulWidget {
  const CustomersListScreen({super.key});

  @override
  State<CustomersListScreen> createState() => _CustomersListScreenState();
}

class _CustomersListScreenState extends State<CustomersListScreen> {
  final _search = TextEditingController();
  List<Customer> _all = [];
  List<Customer> _shown = [];

  @override
  void initState() {
    super.initState();
    _reload();
    _search.addListener(_filter);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    _all = CustomerRepository.instance.getAll();
    _filter();
  }

  void _filter() {
    final q = _search.text.trim().toLowerCase();
    final digits = q.replaceAll(RegExp(r'[^0-9]'), '');
    setState(() {
      if (q.isEmpty) {
        _shown = _all;
      } else {
        _shown = _all.where((c) {
          final matchesName = c.name.toLowerCase().contains(q);
          final matchesPhone = digits.isNotEmpty && c.phone.contains(digits);
          final matchesAddress = c.address.toLowerCase().contains(q);
          final matchesLandmark =
              c.landmark != null && c.landmark!.toLowerCase().contains(q);
          return matchesName ||
              matchesPhone ||
              matchesAddress ||
              matchesLandmark;
        }).toList();
      }
    });
  }

  String _digitsForLaunch(String rawPhone) {
    final normalized = PhoneNormalizer.normalize(rawPhone);
    return normalized.replaceAll(RegExp(r'[^0-9]'), '');
  }

  Future<void> _callCustomer(Customer c) async {
    final digits = _digitsForLaunch(c.phone);
    if (digits.isEmpty) {
      if (mounted) context.showSnack('No valid phone number', isError: true);
      return;
    }
    final uri = Uri(scheme: 'tel', path: '+$digits');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      context.showSnack('Could not open dialer', isError: true);
    }
  }

  Future<void> _openWhatsApp(Customer c) async {
    final digits = _digitsForLaunch(c.phone);
    if (digits.isEmpty) {
      if (mounted) context.showSnack('No valid phone number', isError: true);
      return;
    }
    final uri = Uri.parse('https://wa.me/$digits');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      context.showSnack('Could not open WhatsApp', isError: true);
    }
  }

  Future<void> _openForm({Customer? customer}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CustomerFormScreen(customer: customer)),
    );
    _reload();
  }

  Future<void> _openDetail(Customer c) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CustomerDetailScreen(phone: c.phone)),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final symbol = Currencies.symbol;
    final hasQuery = _search.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        title: Text('Customers ${_all.length}'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name, phone, or area',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: hasQuery
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => _search.clear(),
                        icon: const Icon(Icons.close, size: 18),
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: scheme.surfaceContainerLowest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _shown.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 32,
                          horizontal: 20,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer.withValues(
                                  alpha: 0.55,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _all.isEmpty
                                    ? Icons.people_outline
                                    : Icons.search_off_rounded,
                                size: 30,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _all.isEmpty
                                  ? 'No customers yet'
                                  : 'No matches found',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _all.isEmpty
                                  ? 'Tap Add to save your first customer profile.'
                                  : 'Try a different name, phone, or address.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: _shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final c = _shown[i];
                        final initials = c.name
                            .trim()
                            .split(RegExp(r'\s+'))
                            .take(2)
                            .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
                            .join();
                        final hasLandmark =
                            c.landmark != null && c.landmark!.trim().isNotEmpty;

                        return Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _openDetail(c),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                    radius: 21,
                                    backgroundColor: scheme.primaryContainer
                                        .withValues(alpha: 0.7),
                                    foregroundColor: scheme.onPrimaryContainer,
                                    child: Text(
                                      initials.isEmpty ? '?' : initials,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Row 1: Full Name
                                        Text(
                                          c.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),

                                        // Row 2: Address | Landmark
                                        if (c.address.trim().isNotEmpty ||
                                            hasLandmark) ...[
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.location_on_outlined,
                                                size: 13,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                              const SizedBox(width: 3),
                                              Expanded(
                                                child: Text(
                                                  [
                                                    if (c.address
                                                        .trim()
                                                        .isNotEmpty)
                                                      c.address.trim(),
                                                    if (hasLandmark)
                                                      c.landmark!.trim(),
                                                  ].join(' | '),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: scheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],

                                        // Row 3: Number | Empty & Balance badges
                                        const SizedBox(height: 5),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                PhoneNormalizer.display(
                                                  c.phone,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: scheme.onSurface,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ),
                                            if (c.totalEmptyBottles > 0 ||
                                                c.hasDues) ...[
                                              const SizedBox(width: 6),
                                              Wrap(
                                                spacing: 4,
                                                runSpacing: 2,
                                                children: [
                                                  if (c.totalEmptyBottles > 0)
                                                    _StatusBadge(
                                                      text:
                                                          '${c.totalEmptyBottles} empty',
                                                      bg: Colors.orange
                                                          .withValues(
                                                            alpha: 0.14,
                                                          ),
                                                      fg: Colors
                                                          .orange
                                                          .shade800,
                                                    ),
                                                  if (c.hasDues)
                                                    _StatusBadge(
                                                      text:
                                                          '$symbol ${c.paymentBalance.toStringAsFixed(0)}',
                                                      bg: scheme.error
                                                          .withValues(
                                                            alpha: 0.12,
                                                          ),
                                                      fg: scheme.error,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  // Suffix actions: Call (top) & WhatsApp (bottom)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _SuffixActionButton(
                                        tooltip: 'Call customer',
                                        icon: Icons.call_outlined,
                                        color: scheme.primary,
                                        onTap: () => _callCustomer(c),
                                      ),
                                      const SizedBox(width: 4),
                                      _SuffixActionButton(
                                        tooltip: 'Open WhatsApp',
                                        icon: Icons.chat_outlined,
                                        color: Colors.green.shade700,
                                        onTap: () => _openWhatsApp(c),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add'),
      ),
    );
  }
}

class _SuffixActionButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SuffixActionButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 18, color: color),
          ),
        ),
      ),
    );
  }
}


class _StatusBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;

  const _StatusBadge({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
