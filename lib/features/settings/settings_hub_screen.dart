// settings_hub_screen.dart
//
// Links to Company Profile, Delivery Settings, Backup & Restore, and Legal pages.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router.dart';
import '../../core/currency.dart';
import '../../core/extensions.dart';
import '../../data/models/company.dart';
import '../../data/repositories/settings_repository.dart';

class SettingsHubScreen extends StatefulWidget {
  const SettingsHubScreen({super.key});

  @override
  State<SettingsHubScreen> createState() => _SettingsHubScreenState();
}

class _SettingsHubScreenState extends State<SettingsHubScreen> {
  static const String _privacyPolicyUrl =
      'https://sites.google.com/view/waterdelivery-app/privacy-policy';
  static const String _termsUrl =
      'https://sites.google.com/view/waterdelivery-app/terms';
  static const String _supportEmail = 'muhammadbilalyasinsoftwares@gmail.com';

  Company? _company;

  @override
  void initState() {
    super.initState();
    _reloadCompany();
  }

  void _reloadCompany() {
    setState(() {
      _company = SettingsRepository.instance.getCompany();
    });
  }

  Future<void> _openRoute(String routeName) async {
    await Navigator.of(context).pushNamed(routeName);
    if (!mounted) return;
    _reloadCompany();
  }

  Future<void> _openExternalUrl(String rawUrl, String label) async {
    final uri = Uri.parse(rawUrl);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      context.showSnack('Could not open $label', isError: true);
    }
  }

  Future<void> _openSupportEmail() async {
    final uri = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      queryParameters: {'subject': 'Rezell Support'},
    );
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      context.showSnack('Email: $_supportEmail');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final company = _company;
    final businessName = (company?.businessName.trim().isNotEmpty == true)
        ? company!.businessName.trim()
        : 'Not configured yet';
    final whatsapp = company?.whatsapp?.trim().isNotEmpty == true
        ? company!.whatsapp!.trim()
        : company?.phone.trim();
    final currencyCode = company?.currencyCode ?? Currencies.code;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        title: const Text('Settings'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          _CompanySummaryCard(
            businessName: businessName,
            whatsapp: whatsapp,
            currencyCode: currencyCode,
            isConfigured: company != null,
            onTap: () => _openRoute(AppRouter.companyProfileEdit),
          ),
          const SizedBox(height: 16),
          _SettingsGroupCard(
            header: 'Workspace',
            items: [
              _SettingsItem(
                icon: Icons.storefront_outlined,
                title: 'Company profile',
                subtitle: company != null
                    ? '$businessName · WhatsApp, address, bank'
                    : 'Name, WhatsApp, address, bank',
                badge: company != null ? businessName : null,
                onTap: () => _openRoute(AppRouter.companyProfileEdit),
              ),
              _SettingsItem(
                icon: Icons.delivery_dining_outlined,
                title: 'Delivery settings',
                subtitle: 'Fee, minimum order, zones',
                onTap: () => _openRoute(AppRouter.deliverySettings),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroupCard(
            header: 'Data & Storage',
            items: [
              _SettingsItem(
                icon: Icons.backup_outlined,
                title: 'Backup & Restore',
                subtitle: 'Export / import data as JSON',
                onTap: () => _openRoute(AppRouter.backupRestore),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroupCard(
            header: 'Legal & Support',
            items: [
              _SettingsItem(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy Policy',
                subtitle: 'Policy',
                trailingIcon: Icons.open_in_new,
                onTap: () => _openExternalUrl(
                  _privacyPolicyUrl,
                  'Privacy Policy',
                ),
              ),
              _SettingsItem(
                icon: Icons.description_outlined,
                title: 'Terms of Service',
                subtitle: 'Terms',
                trailingIcon: Icons.open_in_new,
                onTap: () => _openExternalUrl(
                  _termsUrl,
                  'Terms of Service',
                ),
              ),
              _SettingsItem(
                icon: Icons.support_agent_outlined,
                title: 'Contact Support',
                subtitle: _supportEmail,
                trailingIcon: Icons.open_in_new,
                onTap: _openSupportEmail,
              ),
              _SettingsItem(
                icon: Icons.info_outline,
                title: 'About App',
                subtitle: 'MBY Apps · Version 1.0.0',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'Rezell',
                  applicationVersion: '1.0.0 (V1)',
                  applicationLegalese: '© 2026 MBY Apps',
                  applicationIcon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.water_drop_rounded,
                      color: scheme.primary,
                    ),
                  ),
                  children: const [
                    SizedBox(height: 8),
                    Text(
                      'Water delivery management app — local-first V1.',
                    ),
                    SizedBox(height: 4),
                    Text('Support: $_supportEmail'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompanySummaryCard extends StatelessWidget {
  final String businessName;
  final String? whatsapp;
  final String currencyCode;
  final bool isConfigured;
  final VoidCallback onTap;

  const _CompanySummaryCard({
    required this.businessName,
    required this.whatsapp,
    required this.currencyCode,
    required this.isConfigured,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final initials = isConfigured
        ? businessName
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
              .join()
        : '?';

    return Material(
      color: scheme.primaryContainer.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.primary.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                child: Text(
                  initials,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      businessName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (whatsapp != null && whatsapp!.isNotEmpty)
                          Text(
                            whatsapp!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onPrimaryContainer.withValues(
                                alpha: 0.85,
                              ),
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            currencyCode,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final IconData? trailingIcon;
  final VoidCallback onTap;

  const _SettingsItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.trailingIcon,
    required this.onTap,
  });
}

class _SettingsGroupCard extends StatelessWidget {
  final String header;
  final List<_SettingsItem> items;

  const _SettingsGroupCard({required this.header, required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              header.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: scheme.primary,
              ),
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 56,
                endIndent: 16,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  items[i].icon,
                  size: 20,
                  color: scheme.onSecondaryContainer,
                ),
              ),
              title: Text(
                items[i].title,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                items[i].subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              trailing: Icon(
                items[i].trailingIcon ?? Icons.chevron_right,
                size: items[i].trailingIcon != null ? 18 : 24,
                color: scheme.onSurfaceVariant,
              ),
              onTap: items[i].onTap,
            ),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
