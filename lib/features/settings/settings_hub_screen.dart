// settings_hub_screen.dart
//
// Links to Company Profile, Delivery Settings, Backup & Restore.

import 'package:flutter/material.dart';

import '../../app/router.dart';

class SettingsHubScreen extends StatelessWidget {
  const SettingsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text('Company profile'),
            subtitle: const Text('Name, phone, address, logo'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed(AppRouter.companyProfileEdit),
          ),
          ListTile(
            leading: const Icon(Icons.delivery_dining_outlined),
            title: const Text('Delivery settings'),
            subtitle: const Text('Fee, minimum order, zones'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed(AppRouter.deliverySettings),
          ),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup & Restore'),
            subtitle: const Text('Export / import data as JSON'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).pushNamed(AppRouter.backupRestore),
          ),
          const Divider(),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'Rezell',
            applicationVersion: '1.0.0 (V1)',
            aboutBoxChildren: [
              Text('Water delivery provider app — V1 MVP.'),
            ],
          ),
        ],
      ),
    );
  }
}