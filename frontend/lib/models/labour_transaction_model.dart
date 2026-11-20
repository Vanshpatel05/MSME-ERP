import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'labour_model.dart';

class LabourTransactionModel {
  final String id;
  final String labourId;
  final LabourModel? labour;
  final String branchId;
  final BranchModel? branch;
  final DateTime transactionDate;
  final String transactionType; // 'earning' or 'withdrawal'
  final double amount;
  final String? notes;
  final String? createdBy;
  final DateTime? createdAt;

  LabourTransactionModel({
    required this.id,
    required this.labourId,
    this.labour,
    required this.branchId,
    this.branch,
    required this.transactionDate,
    required this.transactionType,
    required this.amount,
    this.notes,
    this.createdBy,
    this.createdAt,
  });

  factory LabourTransactionModel.fromJson(Map<String, dynamic> json) {
    LabourModel? lObj;
    String lId = '';
    if (json['labourId'] is Map) {
      lObj = LabourModel.fromJson(json['labourId'] as Map<String, dynamic>);
      lId = lObj.id;
    } else {
      lId = json['labourId']?.toString() ?? '';
    }

    BranchModel? bObj;
    String bId = '';
    if (json['branchId'] is Map) {
      bObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = bObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return LabourTransactionModel(
      id: json['_id']?.toString() ?? '',
      labourId: lId,
      labour: lObj,
      branchId: bId,
      branch: bObj,
      transactionDate: json['transactionDate'] != null
          ? DateTime.tryParse(json['transactionDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      transactionType: json['transactionType']?.toString() ?? 'earning',
      amount: DecimalUtils.toDouble(json['amount']),
      notes: json['notes']?.toString(),
      createdBy: json['createdBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  bool get isEarning => transactionType == 'earning';
  bool get isWithdrawal => transactionType == 'withdrawal';
}
