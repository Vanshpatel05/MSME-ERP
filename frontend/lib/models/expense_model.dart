import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';

class ExpenseModel {
  final String id;
  final String branchId;
  final BranchModel? branch;
  final DateTime expenseDate;
  final String expenseCategory;
  final double amount;
  final String paymentMode;
  final String? createdBy;
  final DateTime? createdAt;

  ExpenseModel({
    required this.id,
    required this.branchId,
    this.branch,
    required this.expenseDate,
    required this.expenseCategory,
    required this.amount,
    required this.paymentMode,
    this.createdBy,
    this.createdAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    BranchModel? bObj;
    String bId = '';
    if (json['branchId'] is Map) {
      bObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = bObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return ExpenseModel(
      id: json['_id']?.toString() ?? '',
      branchId: bId,
      branch: bObj,
      expenseDate: json['expenseDate'] != null
          ? DateTime.tryParse(json['expenseDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      expenseCategory: json['expenseCategory']?.toString() ?? 'General',
      amount: DecimalUtils.toDouble(json['amount']),
      paymentMode: json['paymentMode']?.toString() ?? 'cash',
      createdBy: json['createdBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'expenseDate': expenseDate.toIso8601String(),
      'expenseCategory': expenseCategory,
      'amount': amount,
      'paymentMode': paymentMode,
    };
  }
}
