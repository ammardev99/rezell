// // guest_order_screen.dart
// //
// // Guest order entry. Navigates to ReceiptScreen on save.

// import 'package:flutter/material.dart';

// import '../../core/extensions.dart';
// import '../../data/models/enums.dart';
// import '../../data/models/order.dart';
// import '../../data/models/product.dart';
// import '../../data/repositories/order_repository.dart';
// import '../../data/repositories/product_repository.dart';
// import '../../widgets/payment_toggle.dart';
// import '../../widgets/qty_stepper.dart';
// import 'receipt_screen.dart';

// class GuestOrderScreen extends StatefulWidget {
//   const GuestOrderScreen({super.key});

//   @override
//   State<GuestOrderScreen> createState() => _GuestOrderScreenState();
// }

// class _GuestOrderScreenState extends State<GuestOrderScreen> {
//   final _name = TextEditingController();
//   final _phone = TextEditingController();
//   final _notes = TextEditingController();
//   final Map<String, int> _qty = {};
//   PaymentStatus _payment = PaymentStatus.pending;
//   List<Product> _products = [];

//   @override
//   void initState() {
//     super.initState();
//     _products = ProductRepository.instance
//         .getAll()
//         .where((p) => p.inStock)
//         .toList();
//   }

//   @override
//   void dispose() {
//     _name.dispose();
//     _phone.dispose();
//     _notes.dispose();
//     super.dispose();
//   }

//   List<OrderItem> _items() {
//     final list = <OrderItem>[];
//     for (final p in _products) {
//       final q = _qty[p.id] ?? 0;
//       if (q == 0) continue;
//       list.add(
//         OrderItem.compute(
//           productId: p.id,
//           productSize: p.size,
//           productType: p.type,
//           unitPrice: p.unitPrice,
//           deposit: p.deposit,
//           quantity: q,
//         ),
//       );
//     }
//     return list;
//   }

//   double _total() => _items().fold(0.0, (s, i) => s + i.lineTotal);

//   Future<void> _save() async {
//     final items = _items();
//     if (items.isEmpty) {
//       context.showSnack('Add at least one product', isError: true);
//       return;
//     }
//     final order = Order.newOrder(
//       source: OrderSource.guest,
//       customerName: _name.text.trim().isEmpty ? null : _name.text.trim(),
//       customerPhone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
//       items: items,
//       paymentStatus: _payment,
//       notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
//     );
//     final saved = await OrderRepository.instance.save(order);
//     if (!mounted) return;
//     Navigator.of(context).pushReplacement(
//       MaterialPageRoute(builder: (_) => ReceiptScreen(orderId: saved.id)),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Guest order')),
//       body: _products.isEmpty
//           ? const Center(
//               child: Padding(
//                 padding: EdgeInsets.all(32),
//                 child: Text('No in-stock products. Add products in Items.'),
//               ),
//             )
//           : ListView(
//               padding: const EdgeInsets.all(16),
//               children: [
//                 Row(
//                   children: [
//                     Expanded(
//                       child: TextField(
//                         controller: _name,
//                         textCapitalization: TextCapitalization.words,
//                         decoration: const InputDecoration(
//                           labelText: 'Name (optional)',
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: TextField(
//                         controller: _phone,
//                         keyboardType: TextInputType.phone,
//                         decoration: const InputDecoration(
//                           labelText: 'Phone (optional)',
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 const Text(
//                   'Products',
//                   style: TextStyle(fontWeight: FontWeight.w600),
//                 ),
//                 const SizedBox(height: 8),
//                 ..._products.map(
//                   (p) => _ProductRow(
//                     product: p,
//                     quantity: _qty[p.id] ?? 0,
//                     onChanged: (v) => setState(() {
//                       if (v == 0) {
//                         _qty.remove(p.id);
//                       } else {
//                         _qty[p.id] = v;
//                       }
//                     }),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 TextField(
//                   controller: _notes,
//                   maxLines: 2,
//                   decoration: const InputDecoration(
//                     labelText: 'Notes (optional)',
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 Row(
//                   children: [
//                     const Text(
//                       'Payment',
//                       style: TextStyle(fontWeight: FontWeight.w600),
//                     ),
//                     const Spacer(),
//                     PaymentToggle(
//                       value: _payment,
//                       onChanged: (v) => setState(() => _payment = v),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 const Divider(),
//                 Padding(
//                   padding: const EdgeInsets.symmetric(vertical: 8),
//                   child: Row(
//                     children: [
//                       const Text(
//                         'Total',
//                         style: TextStyle(
//                           fontWeight: FontWeight.w600,
//                           fontSize: 16,
//                         ),
//                       ),
//                       const Spacer(),
//                       Text(
//                         _total().asMoney,
//                         style: const TextStyle(
//                           fontWeight: FontWeight.w700,
//                           fontSize: 16,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 FilledButton(
//                   onPressed: _save,
//                   child: const Text('Save & show receipt'),
//                 ),
//               ],
//             ),
//     );
//   }
// }

// class _ProductRow extends StatelessWidget {
//   final Product product;
//   final int quantity;
//   final ValueChanged<int> onChanged;
//   const _ProductRow({
//     required this.product,
//     required this.quantity,
//     required this.onChanged,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final effective = product.effectiveUnitPrice;
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 8),
//       child: Row(
//         children: [
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   product.label,
//                   style: const TextStyle(fontWeight: FontWeight.w600),
//                 ),
//                 Text(
//                   effective.asMoney,
//                   style: Theme.of(context).textTheme.bodySmall,
//                 ),
//               ],
//             ),
//           ),
//           QtyStepper(value: quantity, min: 0, onChanged: onChanged),
//         ],
//       ),
//     );
//   }
// }
