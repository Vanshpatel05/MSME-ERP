import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';

class PaymentModel {
  final String id;
  final String? customerId;
  final String? saleId;
  final DateTime paymentDate;
  final double amount;
  final String paymentMode;
  final String branchId;
  final BranchModel? branch;
  final String? receivedBy;
  final DateTime? createdAt;
  final String? referenceNumber;
  final String? notes;

  PaymentModel({
    required this.id,
    this.customerId,
    this.saleId,
    required this.paymentDate,
    required this.amount,
    required this.paymentMode,
    required this.branchId,
    this.branch,
    this.receivedBy,
    this.createdAt,
    this.referenceNumber,
    this.notes,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    BranchModel? branchObj;
    String bId = '';

    if (json['branchId'] is Map) {
      branchObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = branchObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return PaymentModel(
      id: json['_id']?.toString() ?? '',
      customerId: json['customerId'] is Map
          ? json['customerId']['_id']?.toString()
          : json['customerId']?.toString(),
      saleId: json['saleId']?.toString(),
      paymentDate: json['paymentDate'] != null
          ? DateTime.tryParse(json['paymentDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      amount: DecimalUtils.toDouble(json['amount']),
      paymentMode: json['paymentMode']?.toString() ?? 'cash',
      branchId: bId,
      branch: branchObj,
      receivedBy: json['receivedBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      referenceNumber: json['referenceNumber']?.toString(),
      notes: json['notes']?.toString(),
    );
  }
}
