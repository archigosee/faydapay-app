import 'dart:async'; // For Timer
import 'package:flutter/material.dart';
import '../models/credit_profile.dart';
import '../services/api_service.dart';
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
  final ApiService _api = ApiService();
  CreditProfile? _profile;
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
        final requests = await _api.getPendingConsents('demo-fayda-sub');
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

    if (approved == true) {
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
      // In production, replace with the real Fayda sub from the JWT claims
      final profile = await _api.getMyScore('demo-fayda-sub');
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    } catch (e) {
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
          'Your credit limit: ${_profile!.limit.toStringAsFixed(0)} ETB',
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
            Text('Processing your loan via Telebirr...'),
          ],
        ),
        duration: Duration(seconds: 2),
        backgroundColor: Color(0xFF1A4A8E),
      ),
    );

    // Simulate backend call delay
    await Future.delayed(const Duration(seconds: 2));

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
        content: const Text(
          '5,000 ETB has been sent to your Telebirr wallet.\n\n'
          'Transaction logged for NBE compliance.',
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
            child: const Column(
              children: [
                Text(
                  'Your Financial Passport',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A4A8E),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Powered by Fayda National ID',
                  style: TextStyle(fontSize: 13, color: Color(0xFF999999)),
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
            'Disbursed via Telebirr · NBE Compliant',
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
