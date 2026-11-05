/// One entry in the (demo) Telebirr wallet history.
enum TxType { loanDisbursement, topUp, payment, airtime }

enum TxStatus { completed, pending, failed }

class WalletTransaction {
  final String id;
  final TxType type;

  /// Signed ETB amount: positive = money in, negative = money out.
  final double amount;
  final DateTime timestamp;
  final String description;
  final TxStatus status;

  const WalletTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.timestamp,
    required this.description,
    this.status = TxStatus.completed,
  });

  bool get isCredit => amount > 0;

  String get typeLabel => switch (type) {
        TxType.loanDisbursement => 'Micro-loan',
        TxType.topUp => 'Top-up',
        TxType.payment => 'Payment',
        TxType.airtime => 'Airtime',
      };
}
