import '../core/utils/decimal_utils.dart';

class CustomerLedgerModel {
  final String id;
  final String customerId;
  final DateTime transactionDate;
  final String transactionType;
  final String? referenceId;
  final double debit;
  final double credit;
  final String? createdBy;
  final DateTime? createdAt;
  double runningBalance; // computed for display in ledger view

  CustomerLedgerModel({
    required this.id,
    required this.customerId,
    required this.transactionDate,
    required this.transactionType,
    this.referenceId,
    this.debit = 0.0,
    this.credit = 0.0,
    this.createdBy,
    this.createdAt,
    this.runningBalance = 0.0,
  });

  factory CustomerLedgerModel.fromJson(Map<String, dynamic> json) {
    return CustomerLedgerModel(
      id: json['_id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      transactionDate: json['transactionDate'] != null
          ? DateTime.tryParse(json['transactionDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      transactionType: json['transactionType']?.toString() ?? 'adjustment',
      referenceId: json['referenceId']?.toString(),
      debit: DecimalUtils.toDouble(json['debit']),
      credit: DecimalUtils.toDouble(json['credit']),
      createdBy: json['createdBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  bool get isSale => transactionType == 'sale';
  bool get isPayment => transactionType == 'payment';
  bool get isOpeningBalance => transactionType == 'opening_balance';
  bool get isAdjustment => transactionType == 'adjustment';

  DateTime get entryDate => transactionDate;
  String get entryType => transactionType;
  String get reference => referenceId ?? '';
  String get description => isSale
      ? 'Credit Sale'
      : (isPayment
          ? 'Payment Received'
          : (isOpeningBalance ? 'Opening Balance' : 'Adjustment'));
}
