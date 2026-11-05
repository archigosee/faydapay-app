import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/wallet_transaction.dart';
import '../services/faydapay_api.dart';
import '../utils/format.dart';

enum TxFilter { all, moneyIn, moneyOut, loans }

enum TxSort { newest, oldest, largest }

/// Wallet balance + transaction history with filter/sort and
/// loading / error / empty states.
class WalletScreen extends StatefulWidget {
  final String faydaSub;
  final FaydaPayApi? api; // injectable for tests
  const WalletScreen({super.key, required this.faydaSub, this.api});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  static const _primary = Color(0xFF1A4A8E);
  static const _success = Color(0xFF2ECC71);
  static const _danger = Color(0xFFE74C3C);

  late final FaydaPayApi _api = widget.api ?? createApi();
  bool _loading = true;
  String? _error;
  double _balance = 0;
  List<WalletTransaction> _all = [];
  TxFilter _filter = TxFilter.all;
  TxSort _sort = TxSort.newest;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.getWalletBalance(widget.faydaSub),
        _api.getTransactions(widget.faydaSub),
      ]);
      if (!mounted) return;
      setState(() {
        _balance = results[0] as double;
        _all = List.of(results[1] as List<WalletTransaction>);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<WalletTransaction> get _visible {
    final list = _all.where((t) => switch (_filter) {
          TxFilter.all => true,
          TxFilter.moneyIn => t.isCredit,
          TxFilter.moneyOut => !t.isCredit,
          TxFilter.loans => t.type == TxType.loanDisbursement,
        }).toList();
    list.sort((a, b) => switch (_sort) {
          TxSort.newest => b.timestamp.compareTo(a.timestamp),
          TxSort.oldest => a.timestamp.compareTo(b.timestamp),
          TxSort.largest => b.amount.abs().compareTo(a.amount.abs()),
        });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        title: Text(kDemoMode ? 'Demo Wallet' : 'Wallet'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : RefreshIndicator(onRefresh: _load, child: _buildContent()),
    );
  }

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 56, color: _danger),
              const SizedBox(height: 12),
              const Text('Could not load your wallet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );

  Widget _buildContent() {
    final visible = _visible;
    final moneyIn =
        _all.where((t) => t.isCredit && t.status != TxStatus.failed).fold<double>(0, (a, t) => a + t.amount);
    final moneyOut =
        _all.where((t) => !t.isCredit && t.status != TxStatus.failed).fold<double>(0, (a, t) => a + t.amount);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [_primary, Color(0xFF2A6BC4)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(kDemoMode ? 'Demo Telebirr balance' : 'Telebirr balance',
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              Text(formatEtb(_balance),
                  key: const Key('wallet-balance'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(children: [
                _stat('In', formatEtb(moneyIn, signed: true)),
                const SizedBox(width: 24),
                _stat('Out', formatEtb(moneyOut)),
              ]),
              if (kDemoMode) ...[
                const SizedBox(height: 10),
                const Text('Mock payment rail · no real money',
                    style: TextStyle(color: Colors.white60, fontSize: 11)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Text('Transactions',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const Spacer(),
            DropdownButton<TxSort>(
              value: _sort,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: TxSort.newest, child: Text('Newest')),
                DropdownMenuItem(value: TxSort.oldest, child: Text('Oldest')),
                DropdownMenuItem(value: TxSort.largest, child: Text('Largest')),
              ],
              onChanged: (v) => setState(() => _sort = v ?? _sort),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final f in TxFilter.values)
              ChoiceChip(
                label: Text(switch (f) {
                  TxFilter.all => 'All',
                  TxFilter.moneyIn => 'Money in',
                  TxFilter.moneyOut => 'Money out',
                  TxFilter.loans => 'Loans',
                }),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty) _buildEmpty() else ...visible.map(_txTile),
      ],
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      );

  Widget _buildEmpty() {
    final none = _all.isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(none ? Icons.receipt_long : Icons.filter_alt_off,
              size: 52, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text(none ? 'No transactions yet' : 'Nothing matches this filter',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            none
                ? 'Apply for a micro-loan on the dashboard and it will show up here.'
                : 'Try another filter.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          if (!none) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _filter = TxFilter.all),
              child: const Text('Show all'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _txTile(WalletTransaction t) {
    final icon = switch (t.type) {
      TxType.loanDisbursement => Icons.monetization_on,
      TxType.topUp => Icons.add_card,
      TxType.payment => Icons.storefront,
      TxType.airtime => Icons.phone_android,
    };
    final failed = t.status == TxStatus.failed;
    final color = failed ? Colors.grey : (t.isCredit ? _success : Colors.black87);
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              (t.isCredit ? _success : _primary).withAlpha(30),
          child: Icon(icon, color: t.isCredit ? _success : _primary),
        ),
        title: Text(t.description, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${t.typeLabel} · ${formatDateTime(t.timestamp)}\n${t.id}',
            style: const TextStyle(fontSize: 12)),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(formatEtb(t.amount, signed: true),
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: color,
                    decoration: failed ? TextDecoration.lineThrough : null)),
            if (t.status != TxStatus.completed)
              Text(t.status == TxStatus.pending ? 'Pending' : 'Failed',
                  style: TextStyle(
                      fontSize: 11,
                      color: failed ? _danger : const Color(0xFFE67E22))),
          ],
        ),
      ),
    );
  }
}
