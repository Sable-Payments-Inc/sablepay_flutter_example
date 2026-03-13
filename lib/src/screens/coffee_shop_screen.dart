import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sablepay_flutter/sablepay_flutter.dart';

class CoffeeShopScreen extends StatefulWidget {
  const CoffeeShopScreen({super.key});

  @override
  State<CoffeeShopScreen> createState() => _CoffeeShopScreenState();
}

enum _Step { menu, creating, qr, success, failed }

class _MenuItem {
  final String name;
  final String emoji;
  final double price;

  const _MenuItem(this.name, this.emoji, this.price);
}

class _CoffeeShopScreenState extends State<CoffeeShopScreen> {
  static const _menu = <_MenuItem>[
    _MenuItem('Espresso', '☕', 1),
    _MenuItem('Latte', '🥛', 1),
    _MenuItem('Mocha', '🍫', 1),
    _MenuItem('Croissant', '🥐', 1),
    _MenuItem('Muffin', '🧁', 1),
    _MenuItem('Cookie', '🍪', 1),
  ];

  final Map<String, int> _selected = <String, int>{};
  _Step _step = _Step.menu;

  CreatePaymentResponse? _payment;
  PaymentStatusResponse? _paymentStatus;
  String _error = '';
  Timer? _pollTimer;

  double get _totalAmount {
    var total = 0.0;
    for (final entry in _selected.entries) {
      final item = _menu.firstWhere((e) => e.name == entry.key);
      total += item.price * entry.value;
    }
    return total;
  }

  void _toggleItem(String name) {
    setState(() {
      if (_selected.containsKey(name)) {
        _selected.remove(name);
      } else {
        _selected[name] = 1;
      }
    });
  }

  Future<void> _createPayment() async {
    if (_totalAmount == 0) return;

    setState(() {
      _step = _Step.creating;
      _error = '';
    });

    try {
      final sdk = SablePay.getInstance();
      final items = _selected.entries.map((entry) {
        final menuItem = _menu.firstWhere((e) => e.name == entry.key);
        return PaymentItem(
          name: menuItem.name,
          quantity: entry.value,
          price: menuItem.price,
        );
      }).toList(growable: false);

      final response = await sdk.createPayment(
        CreatePaymentRequest(
          amount: _totalAmount,
          items: items,
          metadata: const {
            'source': 'flutter-example-app-coffee-shop',
          },
        ),
      );

      setState(() {
        _payment = response;
        _step = _Step.qr;
      });

      _pollStatus(response.paymentId);
    } catch (error) {
      setState(() {
        _error = '$error';
        _step = _Step.failed;
      });
    }
  }

  Future<void> _pollStatus(String paymentId) async {
    _pollTimer?.cancel();

    Future<void> poll() async {
      try {
        final sdk = SablePay.getInstance();
        final status = await sdk.getPaymentStatus(paymentId);

        if (!mounted) return;

        setState(() {
          _paymentStatus = status;
        });

        if (isCompleted(status.status)) {
          setState(() {
            _step = _Step.success;
          });
          return;
        }

        if (isFailed(status.status) || isExpired(status.status)) {
          setState(() {
            _step = _Step.failed;
          });
          return;
        }

        _pollTimer = Timer(const Duration(seconds: 3), poll);
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _error = '$error';
          _step = _Step.failed;
        });
      }
    }

    await poll();
  }

  void _reset() {
    _pollTimer?.cancel();
    setState(() {
      _selected.clear();
      _step = _Step.menu;
      _payment = null;
      _paymentStatus = null;
      _error = '';
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Coffee Shop POS',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
              ),
              const SizedBox(height: 16),
              if (_step == _Step.menu) _buildMenu(),
              if (_step == _Step.creating) _buildCreating(),
              if (_step == _Step.qr) _buildQr(),
              if (_step == _Step.success) _buildSuccess(),
              if (_step == _Step.failed) _buildFailed(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenu() {
    return Column(
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _menu.map((item) {
            final selected = _selected.containsKey(item.name);
            return InkWell(
              onTap: () => _toggleItem(item.name),
              child: Container(
                width: 96,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFF0F0FF) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFF1A1A2E)
                        : const Color(0xFFE2E8F0),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Text(item.emoji, style: const TextStyle(fontSize: 24)),
                    const SizedBox(height: 6),
                    Text(item.name),
                    Text('\$${item.price.toStringAsFixed(2)}'),
                  ],
                ),
              ),
            );
          }).toList(growable: false),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ORDER TOTAL'),
                  Text(
                    '\$${_totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text('${_selected.length} item${_selected.length == 1 ? '' : 's'}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _totalAmount == 0 ? null : _createPayment,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1A1A2E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Create Payment'),
          ),
        ),
      ],
    );
  }

  Widget _buildCreating() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 36),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Creating payment...'),
          ],
        ),
      ),
    );
  }

  Widget _buildQr() {
    final payment = _payment;
    if (payment == null) return const SizedBox.shrink();

    return Center(
      child: Column(
        children: [
          Text(
            '\$${_totalAmount.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Chip(label: Text('Awaiting Payment')),
          Text('ID: ${payment.paymentId}'),
          const SizedBox(height: 20),
          if (payment.paymentLink != null) ...[
            QrCodeWidget(data: payment.paymentLink!),
            const SizedBox(height: 12),
            const Text('SablePay', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Scan to pay - polling for confirmation...'),
            const SizedBox(height: 14),
          ],
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 8),
              Text('Checking status...'),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: _reset, child: const Text('Cancel')),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    return Center(
      child: Column(
        children: [
          const Text('✔', style: TextStyle(fontSize: 48)),
          Text(
            '\$${_totalAmount.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Chip(label: Text('Payment Completed')),
          if (_payment != null) Text('ID: ${_payment!.paymentId}'),
          const SizedBox(height: 14),
          if (_paymentStatus?.transactionId != null)
            Text('Transaction ID: ${_paymentStatus!.transactionId}'),
          if (_paymentStatus?.paidToken != null)
            Text('Paid Token: ${_paymentStatus!.paidToken}'),
          if (_paymentStatus?.paidAmount != null)
            Text('Paid Amount: \$${_paymentStatus!.paidAmount}'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _reset,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1A1A2E),
              foregroundColor: Colors.white,
            ),
            child: const Text('New Order'),
          ),
        ],
      ),
    );
  }

  Widget _buildFailed() {
    return Center(
      child: Column(
        children: [
          const Text('❌', style: TextStyle(fontSize: 48)),
          Text(
            '\$${_totalAmount.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Chip(
            label: Text(
              _paymentStatus != null && isExpired(_paymentStatus!.status)
                  ? 'Payment Expired'
                  : 'Payment Failed',
            ),
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_error, style: const TextStyle(color: Color(0xFFEF4444))),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _reset,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF1A1A2E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
