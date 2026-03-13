import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sablepay_flutter/sablepay_flutter.dart';

class PaymentStatusScreen extends StatefulWidget {
  const PaymentStatusScreen({super.key});

  @override
  State<PaymentStatusScreen> createState() => _PaymentStatusScreenState();
}

class _PaymentStatusScreenState extends State<PaymentStatusScreen> {
  final _controller = TextEditingController();

  bool _loading = false;
  bool _isPolling = false;
  PaymentStatusResponse? _status;
  String _error = '';
  Timer? _pollTimer;

  Future<void> _lookupStatus() async {
    final paymentId = _controller.text.trim();
    if (paymentId.isEmpty) return;

    setState(() {
      _loading = true;
      _error = '';
      _status = null;
    });

    try {
      final sdk = SablePay.getInstance();
      final response = await sdk.getPaymentStatus(paymentId);
      setState(() {
        _status = response;
      });
    } catch (error) {
      setState(() {
        _error = '$error';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  void _togglePolling() {
    if (_isPolling) {
      _stopPolling();
    } else {
      _startPolling();
    }
  }

  void _startPolling() {
    final paymentId = _controller.text.trim();
    if (paymentId.isEmpty) return;

    setState(() {
      _isPolling = true;
      _error = '';
    });

    Future<void> poll() async {
      try {
        final sdk = SablePay.getInstance();
        final response = await sdk.getPaymentStatus(paymentId);

        if (!mounted) return;

        setState(() {
          _status = response;
        });

        if (isTerminal(response.status)) {
          _stopPolling();
          return;
        }
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _error = '$error';
        });
      }

      _pollTimer = Timer(const Duration(seconds: 3), poll);
    }

    poll();
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (mounted) {
      setState(() {
        _isPolling = false;
      });
    }
  }

  @override
  void dispose() {
    _stopPolling();
    _controller.dispose();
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
                'Payment Status Lookup',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
              ),
              const SizedBox(height: 16),
              const Text('PAYMENT ID'),
              const SizedBox(height: 6),
              TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter payment ID (UUID)',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _loading ? null : _lookupStatus,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF1A1A2E),
                        foregroundColor: Colors.white,
                      ),
                      child: Text(_loading ? 'Loading...' : 'Lookup Status'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _controller.text.trim().isEmpty
                          ? null
                          : _togglePolling,
                      child: Text(_isPolling ? 'Stop Polling' : 'Start Polling'),
                    ),
                  ),
                ],
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(_error, style: const TextStyle(color: Color(0xFFEF4444))),
              ],
              if (_isPolling) ...[
                const SizedBox(height: 12),
                const Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text('Polling every 3s...'),
                  ],
                ),
              ],
              if (_status != null) ...[
                const SizedBox(height: 16),
                _StatusRow(label: 'Payment ID', value: _status!.paymentId),
                _StatusRow(
                  label: 'Status',
                  value: _status!.status,
                  valueStyle: _statusColor(_status!.status),
                ),
                _StatusRow(label: 'Amount', value: formatAmount(_status!.amount)),
                if (_status!.transactionId != null)
                  _StatusRow(
                    label: 'Transaction ID',
                    value: _status!.transactionId!,
                  ),
                if (_status!.paidToken != null)
                  _StatusRow(label: 'Paid Token', value: _status!.paidToken!),
                if (_status!.paidNetwork != null)
                  _StatusRow(label: 'Network', value: _status!.paidNetwork!),
                if (_status!.paidAmount != null)
                  _StatusRow(
                    label: 'Paid Amount',
                    value: '\$${_status!.paidAmount}',
                    valueStyle: const TextStyle(color: Color(0xFF10B981)),
                  ),
                _StatusRow(label: 'Created At', value: _status!.createdAt),
                if (_status!.completedAt != null)
                  _StatusRow(label: 'Completed At', value: _status!.completedAt!),
                if (_status!.expiresAt != null)
                  _StatusRow(label: 'Expires At', value: _status!.expiresAt!),
              ],
            ],
          ),
        ),
      ),
    );
  }

  TextStyle? _statusColor(String status) {
    if (isCompleted(status)) {
      return const TextStyle(color: Color(0xFF10B981));
    }
    if (isFailed(status) || isExpired(status)) {
      return const TextStyle(color: Color(0xFFEF4444));
    }
    return null;
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? valueStyle;

  const _StatusRow({
    required this.label,
    required this.value,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Color(0xFF64748B))),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: valueStyle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
