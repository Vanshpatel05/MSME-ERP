import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';

class LabourModel {
  final String id;
  final String branchId;
  final BranchModel? branch;
  final String name;
  final String? phone;
  final String labourType;
  final String status;
  final double dailyRate;
  final String? notes;
  final DateTime? createdAt;
  final double totalEarned;
  final double totalWithdrawn;
  final double currentBalance;

  LabourModel({
    required this.id,
    required this.branchId,
    this.branch,
    required this.name,
    this.phone,
    required this.labourType,
    this.status = 'active',
    this.dailyRate = 0.0,
    this.notes,
    this.createdAt,
    this.totalEarned = 0.0,
    this.totalWithdrawn = 0.0,
    this.currentBalance = 0.0,
  });

  factory LabourModel.fromJson(Map<String, dynamic> json) {
    BranchModel? bObj;
    String bId = '';
    if (json['branchId'] is Map) {
      bObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = bObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return LabourModel(
      id: json['_id']?.toString() ?? '',
      branchId: bId,
      branch: bObj,
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      labourType: json['labourType']?.toString() ?? 'General',
      status: json['status']?.toString() ?? 'active',
      dailyRate: DecimalUtils.toDouble(json['dailyRate']),
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      totalEarned: DecimalUtils.toDouble(json['totalEarned']),
      totalWithdrawn: DecimalUtils.toDouble(json['totalWithdrawn']),
      currentBalance: DecimalUtils.toDouble(json['currentBalance']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'branchId': branchId,
      'name': name,
      'phone': phone,
      'labourType': labourType,
      'status': status,
      'dailyRate': dailyRate,
      'notes': notes,
    };
  }
}
