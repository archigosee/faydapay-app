import '../config/app_config.dart';
import '../models/credit_profile.dart';
import '../models/wallet_transaction.dart';
import 'api_service.dart';
import 'mock_api_service.dart';

/// Result of a (mock) loan disbursement.
class LoanResult {
  final String transactionId;
  final double amount;
  final double newBalance; // wallet balance after disbursement
  const LoanResult(this.transactionId, this.amount, this.newBalance);
}

/// Clean interface over the FaydaPay backend. Two implementations:
/// - [ApiService]: real HTTP calls to faydapay-backend
/// - [MockApiService]: in-app mock (demo mode), fake data + mock payment rail
abstract class FaydaPayApi {
  Future<CreditProfile> getMyScore(String faydaSub);
  Future<List<dynamic>> getPendingConsents(String faydaSub);
  Future<void> approveConsent(String consentID);
  Future<void> denyConsent(String consentID);
  Future<LoanResult> requestLoan(String faydaSub, double amount);
  Future<double> getWalletBalance(String faydaSub);
  Future<List<WalletTransaction>> getTransactions(String faydaSub);
}

FaydaPayApi? _instance;

/// Shared API instance picked by [kDemoMode].
FaydaPayApi createApi() =>
    _instance ??= kDemoMode ? MockApiService() : ApiService();
