// customers_list_screen.dart
//
// Searchable local customer list.

import 'package:flutter/material.dart';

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
    setState(() {
      if (q.isEmpty) {
        _shown = _all;
      } else {
        _shown = _all.where((c) {
          return c.name.toLowerCase().contains(q) ||
              c.phone.contains(q.replaceAll(RegExp(r'[^0-9]'), ''));
        }).toList();
      }
    });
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
    return Scaffold(
      appBar: AppBar(title: const Text('Customers')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                hintText: 'Search by name or phone',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: _shown.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _all.isEmpty
                            ? 'No customers yet.\nTap + to add one.'
                            : 'No matches.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: _shown.length,
                    // ignore: unnecessary_underscores
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final c = _shown[i];
                      return ListTile(
                        onTap: () => _openDetail(c),
                        title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(PhoneNormalizer.display(c.phone)),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (c.totalEmptyBottles > 0)
                              Text(
                                '${c.totalEmptyBottles} empty',
                                style: const TextStyle(fontSize: 11, color: Colors.orange),
                              ),
                            if (c.hasDues)
                              Text(
                                'Owes ${c.paymentBalance.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 11, color: Colors.red),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }
}