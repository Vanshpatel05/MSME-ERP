import '../core/utils/decimal_utils.dart';

class InventoryTransactionModel {
  final String id;
  final String productId;
  final String branchId;
  final String transactionType;
  final double quantity;
  final double previousQuantity;
  final double newQuantity;
  final String? referenceType;
  final String? referenceId;
  final String? description;
  final String? createdBy;
  final DateTime? createdAt;

  InventoryTransactionModel({
    required this.id,
    required this.productId,
    required this.branchId,
    required this.transactionType,
    required this.quantity,
    required this.previousQuantity,
    required this.newQuantity,
    this.referenceType,
    this.referenceId,
    this.description,
    this.createdBy,
    this.createdAt,
  });

  factory InventoryTransactionModel.fromJson(Map<String, dynamic> json) {
    return InventoryTransactionModel(
      id: json['_id']?.toString() ?? '',
      productId: json['productId'] is Map
          ? (json['productId']['_id']?.toString() ?? '')
          : (json['productId']?.toString() ?? ''),
      branchId: json['branchId'] is Map
          ? (json['branchId']['_id']?.toString() ?? '')
          : (json['branchId']?.toString() ?? ''),
      transactionType: json['transactionType']?.toString() ?? 'stock_out',
      quantity: DecimalUtils.toDouble(json['quantity']),
      previousQuantity: DecimalUtils.toDouble(json['previousQuantity']),
      newQuantity: DecimalUtils.toDouble(json['newQuantity']),
      referenceType: json['referenceType']?.toString(),
      referenceId: json['referenceId']?.toString(),
      description: json['description']?.toString(),
      createdBy: json['createdBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  bool get isStockIn => transactionType == 'stock_in';
  bool get isStockOut => transactionType == 'stock_out';
  double get quantityChange => isStockIn ? quantity : -quantity;
}
