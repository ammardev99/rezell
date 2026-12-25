// // local_order_screen.dart
// //
// // Local customer order entry. Route arg (optional): normalized phone.
// // Navigates to ReceiptScreen on save.

// import 'package:flutter/material.dart';

// import '../../core/extensions.dart';
// import '../../core/phone_normalizer.dart';
// import '../../data/models/customer.dart';
// import '../../data/models/enums.dart';
// import '../../data/models/order.dart';
// import '../../data/models/product.dart';
// import '../../data/repositories/customer_repository.dart';
// import '../../data/repositories/order_repository.dart';
// import '../../data/repositories/product_repository.dart';
// import '../../data/repositories/settings_repository.dart';
// import '../../widgets/empty_return_dialog.dart';
// import '../../widgets/payment_toggle.dart';
// import '../../widgets/qty_stepper.dart';
// import 'receipt_screen.dart';

// class LocalOrderScreen extends StatefulWidget {
//   const LocalOrderScreen({super.key});

//   @override
//   State<LocalOrderScreen> createState() => _LocalOrderScreenState();
// }

// class _LocalOrderScreenState extends State<LocalOrderScreen> {
//   Customer? _customer;
//   List<Customer> _allCustomers = [];
//   List<Product> _products = [];
//   final Map<String, int> _qty = {};
//   final Map<String, int> _emptiesReturned = {};
//   PaymentStatus _payment = PaymentStatus.pending;
//   final _notes = TextEditingController();
//   bool _initialised = false;

//   @override
//   void initState() {
//     super.initState();
//     _allCustomers = CustomerRepository.instance.getAll();
//     _products = ProductRepository.instance
//         .getAll()
//         .where((p) => p.inStock)
//         .toList();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     if (_initialised) return;
//     _initialised = true;
//     final args = ModalRoute.of(context)?.settings.arguments;
//     if (args is String && args.isNotEmpty) {
//       _customer = CustomerRepository.instance.getByPhone(args);
//     }
//   }

//   @override
//   void dispose() {
//     _notes.dispose();
//     super.dispose();
//   }

//   List<OrderItem> _items() {
//     final list = <OrderItem>[];
//     for (final p in _products) {
//       final q = _qty[p.id] ?? 0;
//       if (q == 0) continue;
//       final unitPrice = _customer?.customPricing[p.id] ?? p.unitPrice;
//       list.add(
//         OrderItem.compute(
//           productId: p.id,
//           productSize: p.size,
//           productType: p.type,
//           unitPrice: unitPrice,
//           deposit: p.deposit,
//           quantity: q,
//         ),
//       );
//     }
//     return list;
//   }

//   double _subtotal() => _items().fold(0.0, (s, i) => s + i.lineTotal);
//   double _deliveryFee() =>
//       SettingsRepository.instance.getCompany()?.deliveryFee ?? 0;
//   double _total() => _subtotal() + _deliveryFee();

//   Future<void> _pickCustomer() async {
//     final picked = await showModalBottomSheet<Customer>(
//       context: context,
//       builder: (_) => _CustomerPickerSheet(customers: _allCustomers),
//     );
//     if (picked != null) {
//       setState(() => _customer = picked);
//     }
//   }

//   Future<void> _returnEmpties() async {
//     if (_customer == null) {
//       context.showSnack('Pick a customer first', isError: true);
//       return;
//     }
//     final sizes = <String>{
//       ..._customer!.emptyBottleBalance.keys,
//       ..._products.map((p) => p.size),
//     }.toList()..sort();
//     final result = await EmptyReturnDialog.show(
//       context,
//       customerBalance: _customer!.emptyBottleBalance,
//       sizes: sizes,
//     );
//     if (result != null) {
//       setState(() {
//         _emptiesReturned
//           ..clear()
//           ..addAll(result);
//       });
//     }
//   }

//   Future<void> _save() async {
//     if (_customer == null) {
//       context.showSnack('Pick a customer first', isError: true);
//       return;
//     }
//     final items = _items();
//     if (items.isEmpty) {
//       context.showSnack('Add at least one product', isError: true);
//       return;
//     }

//     final order = Order.newOrder(
//       source: OrderSource.local,
//       customerId: _customer!.phone,
//       customerName: _customer!.name,
//       items: items,
//       deliveryFee: _deliveryFee(),
//       emptiesReturned: Map<String, int>.from(_emptiesReturned),
//       paymentStatus: _payment,
//       notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
//       deliveryAddress: _customer!.address,
//       latitude: _customer!.latitude,
//       longitude: _customer!.longitude,
//     );
//     final saved = await OrderRepository.instance.save(order);

//     // Customer balances
//     var updated = _customer!;
//     if (_emptiesReturned.isNotEmpty) {
//       final map = Map<String, int>.from(updated.emptyBottleBalance);
//       for (final e in _emptiesReturned.entries) {
//         final next = (map[e.key] ?? 0) - e.value;
//         if (next <= 0) {
//           map.remove(e.key);
//         } else {
//           map[e.key] = next;
//         }
//       }
//       updated = updated.copyWith(emptyBottleBalance: map);
//     }
//     if (_payment == PaymentStatus.pending) {
//       updated = updated.copyWith(
//         paymentBalance: updated.paymentBalance + saved.total,
//       );
//     }
//     await CustomerRepository.instance.save(updated);

//     if (!mounted) return;
//     Navigator.of(context).pushReplacement(
//       MaterialPageRoute(builder: (_) => ReceiptScreen(orderId: saved.id)),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Local customer order')),
//       body: ListView(
//         padding: const EdgeInsets.all(16),
//         children: [
//           Card(
//             margin: EdgeInsets.zero,
//             child: ListTile(
//               onTap: _pickCustomer,
//               leading: const Icon(Icons.person_outline),
//               title: Text(_customer?.name ?? 'Pick a customer'),
//               subtitle: Text(
//                 _customer == null
//                     ? 'Tap to choose'
//                     : '${PhoneNormalizer.display(_customer!.phone)} · ${_customer!.address}',
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//               ),
//               trailing: const Icon(Icons.chevron_right),
//             ),
//           ),
//           if (_customer != null && _customer!.totalEmptyBottles > 0)
//             Padding(
//               padding: const EdgeInsets.only(top: 8),
//               child: Text(
//                 'Holds ${_customer!.totalEmptyBottles} empty bottle(s)',
//                 style: const TextStyle(
//                   color: Colors.orange,
//                   fontWeight: FontWeight.w600,
//                 ),
//               ),
//             ),
//           const SizedBox(height: 16),
//           if (_products.isEmpty)
//             const Text('No in-stock products. Add products in Items first.')
//           else ...[
//             const Text(
//               'Products',
//               style: TextStyle(fontWeight: FontWeight.w600),
//             ),
//             const SizedBox(height: 8),
//             ..._products.map((p) {
//               final unit = _customer?.customPricing[p.id] ?? p.unitPrice;
//               final effective =
//                   unit + (p.type == ProductType.newBottle ? p.deposit : 0);
//               return Padding(
//                 padding: const EdgeInsets.symmetric(vertical: 8),
//                 child: Row(
//                   children: [
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             p.label,
//                             style: const TextStyle(fontWeight: FontWeight.w600),
//                           ),
//                           Text(
//                             '${effective.asMoney}${_customer?.customPricing[p.id] != null ? ' (custom)' : ''}',
//                             style: Theme.of(context).textTheme.bodySmall,
//                           ),
//                         ],
//                       ),
//                     ),
//                     QtyStepper(
//                       value: _qty[p.id] ?? 0,
//                       min: 0,
//                       onChanged: (v) => setState(() {
//                         if (v == 0) {
//                           _qty.remove(p.id);
//                         } else {
//                           _qty[p.id] = v;
//                         }
//                       }),
//                     ),
//                   ],
//                 ),
//               );
//             }),
//           ],
//           const SizedBox(height: 8),
//           OutlinedButton.icon(
//             onPressed: _returnEmpties,
//             icon: const Icon(Icons.recycling_outlined),
//             label: Text(
//               _emptiesReturned.isEmpty
//                   ? 'Empties returned (none)'
//                   : 'Empties: ${_emptiesReturned.entries.map((e) => '${e.value}× ${e.key}').join(', ')}',
//             ),
//           ),
//           const SizedBox(height: 12),
//           TextField(
//             controller: _notes,
//             maxLines: 2,
//             decoration: const InputDecoration(labelText: 'Notes (optional)'),
//           ),
//           const SizedBox(height: 16),
//           Row(
//             children: [
//               const Text(
//                 'Payment',
//                 style: TextStyle(fontWeight: FontWeight.w600),
//               ),
//               const Spacer(),
//               PaymentToggle(
//                 value: _payment,
//                 onChanged: (v) => setState(() => _payment = v),
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           const Divider(),
//           _TotalRow(label: 'Subtotal', value: _subtotal().asMoney),
//           _TotalRow(label: 'Delivery fee', value: _deliveryFee().asMoney),
//           _TotalRow(label: 'Total', value: _total().asMoney, bold: true),
//           const SizedBox(height: 16),
//           FilledButton(
//             onPressed: _save,
//             child: const Text('Save & show receipt'),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _TotalRow extends StatelessWidget {
//   final String label;
//   final String value;
//   final bool bold;
//   const _TotalRow({
//     required this.label,
//     required this.value,
//     this.bold = false,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final style = TextStyle(
//       fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
//       fontSize: bold ? 16 : 14,
//     );
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4),
//       child: Row(
//         children: [
//           Text(label, style: style),
//           const Spacer(),
//           Text(value, style: style),
//         ],
//       ),
//     );
//   }
// }

// class _CustomerPickerSheet extends StatefulWidget {
//   final List<Customer> customers;
//   const _CustomerPickerSheet({required this.customers});

//   @override
//   State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
// }

// class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
//   final _search = TextEditingController();
//   List<Customer> _filtered = [];

//   @override
//   void initState() {
//     super.initState();
//     _filtered = widget.customers;
//     _search.addListener(_filter);
//   }

//   @override
//   void dispose() {
//     _search.dispose();
//     super.dispose();
//   }

//   void _filter() {
//     final q = _search.text.trim().toLowerCase();
//     setState(() {
//       if (q.isEmpty) {
//         _filtered = widget.customers;
//       } else {
//         _filtered = widget.customers.where((c) {
//           return c.name.toLowerCase().contains(q) ||
//               c.phone.contains(q.replaceAll(RegExp(r'[^0-9]'), ''));
//         }).toList();
//       }
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       child: Padding(
//         padding: EdgeInsets.only(
//           bottom: MediaQuery.of(context).viewInsets.bottom,
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Padding(
//               padding: const EdgeInsets.all(12),
//               child: TextField(
//                 controller: _search,
//                 decoration: const InputDecoration(
//                   hintText: 'Search customer',
//                   prefixIcon: Icon(Icons.search),
//                 ),
//                 autofocus: true,
//               ),
//             ),
//             Flexible(
//               child: _filtered.isEmpty
//                   ? const Padding(
//                       padding: EdgeInsets.all(32),
//                       child: Text('No customers found.'),
//                     )
//                   : ListView.separated(
//                       shrinkWrap: true,
//                       itemCount: _filtered.length,
//                       separatorBuilder: (_, __) => const Divider(height: 1),
//                       itemBuilder: (_, i) {
//                         final c = _filtered[i];
//                         return ListTile(
//                           title: Text(c.name),
//                           subtitle: Text(PhoneNormalizer.display(c.phone)),
//                           onTap: () => Navigator.of(context).pop(c),
//                         );
//                       },
//                     ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
