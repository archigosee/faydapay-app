import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../demo/demo_data.dart';
import '../services/auth_service.dart';
import '../services/session.dart';
import 'dashboard_screen.dart';

// Localized strings — replace with proper i18n package in production
const _kSubtitle = 'Your Identity, Your Credit.';
const _kSubtitleAm = 'ማንነትዎ፣ ብድርዎ።';
const _kLoginBtn = 'Login with Fayda ID';
const _kLoginBtnAm = 'በፋይዳ መታወቂያ ግቡ';
const _kWhatIsFayda = 'What is Fayda ID?';
const _kFaydaExplain =
    'Fayda ID is Ethiopia\'s National Digital Identity. '
    'FaydaPay uses it to verify you and build your credit profile — '
    'without ever storing your ID number.';
const _kFaydaExplainAm =
    'ፋይዳ ማንነት የኢትዮጵያ ብሔራዊ ዲጂታል መታወቂያ ነው። '
    'FaydaPay ያንን  ለማረጋገጥ እና ብድር መዝገቦን ለመገንባት ይጠቀምበታል — '
    'ቁጥርዎን ሳናስቀምጥ።';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _goToDashboard() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DashboardScreen()),
    );
  }

  /// Demo mode: pick a FAKE identity instead of the real eSignet flow.
  Future<void> _handleDemoLogin() async {
    final picked = await showModalBottomSheet<DemoIdentity>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            const Text(
              'Choose a demo identity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Fictional people for demo only. No real Fayda data is used.',
              style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 8),
            for (final d in kDemoIdentities)
              ListTile(
                key: Key('demo-${d.sub}'),
                leading: CircleAvatar(
                  backgroundColor: const Color(0x1A1A4A8E),
                  child: Text(d.name[0]),
                ),
                title: Text(d.name),
                subtitle: Text('${d.maskedFin} · score ${d.score} (${d.tierHint})'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(ctx, d),
              ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 700)); // mock e-KYC
    Session.faydaSub = picked.sub;
    Session.displayName = picked.name;
    if (!mounted) return;
    setState(() => _isLoading = false);
    _goToDashboard();
  }

  Future<void> _downloadApk() async {
    await launchUrl(Uri.parse(kApkDownloadPath), webOnlyWindowName: '_self');
  }

  Future<void> _handleLogin() async {
    if (kDemoMode) return _handleDemoLogin();
    setState(() => _isLoading = true);
    try {
      final success = await _authService.loginWithFayda();
      if (!mounted) return;
      Session.faydaSub = await _authService.getFaydaSub();
      if (!mounted) return;
      if (success) _goToDashboard();
    } catch (e) {
      if (!mounted) return;
      _showAuthError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showAuthError(String detail) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 20)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline,
                color: Color(0xFFDC2626),
                size: 24,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Authentication Failed',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Could not connect to Fayda eSignet. Please check your connection and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _handleLogin();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A4A8E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Try Again',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFaydaInfo() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Color(0xFF1A4A8E), size: 20),
            SizedBox(width: 8),
            Text(
              _kWhatIsFayda,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _kFaydaExplain,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Color(0xFF374151),
              ),
            ),
            SizedBox(height: 12),
            Text(
              _kFaydaExplainAm,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Fayda Shield Icon
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(26, 74, 142, 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    size: 64,
                    color: Color(0xFF1A4A8E),
                  ),
                ),
                const SizedBox(height: 24),

                // App Title
                const Text(
                  'FaydaPay',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A4A8E),
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  _kSubtitle,
                  style: TextStyle(fontSize: 16, color: Color(0xFF666666)),
                ),
                const SizedBox(height: 4),
                const Text(
                  _kSubtitleAm,
                  style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
                ),
                const SizedBox(height: 52),

                // Login Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A4A8E),
                      disabledBackgroundColor: const Color.fromRGBO(
                        26,
                        74,
                        142,
                        0.6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 4,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _kLoginBtn,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                _kLoginBtnAm,
                                style: TextStyle(
                                  color: Color(0xAAFFFFFF),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // "What is Fayda ID?" info link
                GestureDetector(
                  onTap: _showFaydaInfo,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.help_outline,
                        size: 15,
                        color: Color(0xFF1A4A8E),
                      ),
                      SizedBox(width: 4),
                      Text(
                        _kWhatIsFayda,
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1A4A8E),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),

                if (kIsWeb) ...[
                  OutlinedButton.icon(
                    key: const Key('download-apk'),
                    onPressed: _downloadApk,
                    icon: const Icon(Icons.android),
                    label: const Text('Download Android APK'),
                  ),
                  const SizedBox(height: 24),
                ],

                // Compliance Footer
                Text(
                  kDemoMode
                      ? 'DEMO MODE · fake identities · mock payments'
                      : 'Authorized by National ID Program of Ethiopia',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF999999)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  kDemoMode
                      ? 'Portfolio demo, not affiliated with NIDP. No real money or ID data.'
                      : 'Secured by NIDP eSignet · MOSIP Standards',
                  style: const TextStyle(fontSize: 11, color: Color(0xFFBBBBBB)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
