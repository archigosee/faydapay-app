import 'dart:async'; // For Timer
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/credit_profile.dart';
import '../services/faydapay_api.dart';
import '../services/session.dart';
import 'login_screen.dart';
import 'wallet_screen.dart';
import '../utils/format.dart';
import '../widgets/credit_score_gauge.dart';

/// The Dashboard screen displayed after a successful Fayda login.
/// Fetches the user's FaydaScore from the Go backend and renders
/// the radial gauge visualization.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FaydaPayApi _api = createApi();
  // Falls back to the simulator citizen Abebe if no session sub is known.
  String get _sub => Session.faydaSub ?? 'fayda_8822_9911';
  static const double _loanAmount = 5000;
  CreditProfile? _profile;
  double _wallet = 0;
  bool _isLoading = true;
  String? _error;

  Timer? _consentPollTimer;

  @override
  void initState() {
    super.initState();
    _fetchScore();
    _startConsentPolling();
  }

  @override
  void dispose() {
    _consentPollTimer?.cancel();
    super.dispose();
  }

  // [GOLDEN FEATURE 2] Simulated Push Notification (CIBA)
  void _startConsentPolling() {
    // Check every 5 seconds if a bank is requesting access
    _consentPollTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      // In prod, use real Fayda Sub from Auth token
      try {
        final requests = await _api.getPendingConsents(_sub);
        if (requests.isNotEmpty && mounted) {
          _showConsentDialog(requests.first);
        }
      } catch (e) {
        // Silent fail on polling error
      }
    });
  }

  Future<void> _showConsentDialog(dynamic request) async {
    // Pause polling while dialog is open to avoid spam
    _consentPollTimer?.cancel();

    final approved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield, color: Color(0xFF1A4A8E)),
            SizedBox(width: 8),
            Text('Access Request'),
          ],
        ),
        content: Text(
          '${request['bank_id']} is requesting to view your credit score.\n\n'
          'Do you approve this access?',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Deny', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A4A8E),
            ),
            child: const Text('Approve', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (approved != true) {
      await _api.denyConsent(request['id']);
    } else {
      await _api.approveConsent(request['id']);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Access Granted. Trust Badge secured.')),
        );
      }
    }

    // Resume polling
    _startConsentPolling();
  }

  Future<void> _fetchScore() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Simulator user (Abebe); in production use sub from JWT
      final profile = await _api.getMyScore(_sub);
      final wallet = await _api.getWalletBalance(_sub);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _wallet = wallet;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLoanRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Loan Request'),
        content: Text(
          'Apply for a 5,000 ETB micro-loan?\n\n'
          'Your borrowing power: ${formatEtb(_profile!.netBorrowingPower)}'
          '${kDemoMode ? '\n\nDemo: mock payment, no real money moves.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2ECC71),
            ),
            child: const Text(
              'Apply Now',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // Show processing indicator
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            ),
            SizedBox(width: 12),
            Text(kDemoMode
                ? 'Processing via mock Telebirr (demo)...'
                : 'Processing your loan via Telebirr...'),
          ],
        ),
        duration: Duration(seconds: 2),
        backgroundColor: Color(0xFF1A4A8E),
      ),
    );

    LoanResult result;
    try {
      result = await _api.requestLoan(_sub, _loanAmount);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.block, color: Color(0xFFE74C3C), size: 48),
          title: const Text('Loan Declined'),
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if (!mounted) return;
    await _fetchScore();
    if (!mounted) return;

    // Show success modal
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: Color(0xFF2ECC71),
          size: 48,
        ),
        title: const Text('Loan Approved!'),
        content: Text(
          '${formatEtb(result.amount)} has been sent to your '
          '${kDemoMode ? 'demo ' : ''}Telebirr wallet.\n\n'
          'Transaction ${result.transactionId}',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A4A8E),
            ),
            child: const Text('Done', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        title: const Text(
          'FaydaPay Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1A4A8E),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () {
              Session.clear();
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF1A4A8E)),
            SizedBox(height: 16),
            Text(
              'Calculating your FaydaScore...',
              style: TextStyle(color: Color(0xFF666666)),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Color(0xFFE74C3C)),
            const SizedBox(height: 16),
            Text(
              'Could not load your score',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[700],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _fetchScore,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A4A8E),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Welcome Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                if (Session.displayName != null) ...[
                  Text(
                    'Selam, ${Session.displayName}',
                    style: const TextStyle(fontSize: 15, color: Color(0xFF374151)),
                  ),
                  const SizedBox(height: 6),
                ],
                const Text(
                  'Your Financial Passport',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A4A8E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  kDemoMode
                      ? 'Demo · mock Fayda e-KYC'
                      : 'Powered by Fayda National ID',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF999999)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Credit Score Gauge
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CreditScoreGauge(profile: _profile!),
          ),
          const SizedBox(height: 16),
          _buildSummaryCard(),
          const SizedBox(height: 24),

          // Loan Request Button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _handleLoanRequest,
              icon: const Icon(Icons.monetization_on, color: Colors.white),
              label: const Text(
                'Apply for 5,000 ETB Loan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2ECC71),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 4,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            kDemoMode
                ? 'Demo: mock Telebirr rail · no real money'
                : 'Disbursed via Telebirr · NBE Compliant',
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  Future<void> _openWallet() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WalletScreen(faydaSub: _sub)),
    );
    if (mounted) _fetchScore();
  }

  Widget _row(String label, String value, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(color: Color(0xFF6B7280))),
            ),
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w600, color: color),
            ),
          ],
        ),
      );

  Widget _buildSummaryCard() {
    final p = _profile!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Credit limit', formatEtb(p.limit)),
          _row('Cross-bank debt', formatEtb(p.globalDebt),
              color: p.globalDebt > 0 ? const Color(0xFFE67E22) : null),
          _row('Borrowing power', formatEtb(p.netBorrowingPower),
              color: const Color(0xFF1A4A8E)),
          const Divider(),
          _row(kDemoMode ? 'Demo wallet' : 'Wallet',
              formatEtb(_wallet),
              color: const Color(0xFF2ECC71)),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('open-wallet'),
              onPressed: _openWallet,
              icon: const Icon(Icons.receipt_long, size: 18),
              label: const Text('Wallet & history'),
            ),
          ),
        ],
      ),
    );
  }
}
