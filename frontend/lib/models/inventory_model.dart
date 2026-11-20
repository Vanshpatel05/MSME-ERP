import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'product_model.dart';

class InventoryModel {
  final String id;
  final String productId;
  final ProductModel? product;
  final String branchId;
  final BranchModel? branch;
  final double quantity;
  final double reservedQuantity;
  final double availableQuantity;
  final String unit;
  final DateTime? updatedAt;
  final DateTime? createdAt;

  InventoryModel({
    required this.id,
    required this.productId,
    this.product,
    required this.branchId,
    this.branch,
    required this.quantity,
    required this.reservedQuantity,
    required this.availableQuantity,
    required this.unit,
    this.updatedAt,
    this.createdAt,
  });

  factory InventoryModel.fromJson(Map<String, dynamic> json) {
    ProductModel? productObj;
    String pId = '';
    if (json['productId'] is Map) {
      productObj = ProductModel.fromJson(json['productId'] as Map<String, dynamic>);
      pId = productObj.id;
    } else {
      pId = json['productId']?.toString() ?? '';
    }

    BranchModel? branchObj;
    String bId = '';
    if (json['branchId'] is Map) {
      branchObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = branchObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return InventoryModel(
      id: json['_id']?.toString() ?? '',
      productId: pId,
      product: productObj,
      branchId: bId,
      branch: branchObj,
      quantity: DecimalUtils.toDouble(json['quantity']),
      reservedQuantity: DecimalUtils.toDouble(json['reservedQuantity']),
      availableQuantity: DecimalUtils.toDouble(json['availableQuantity']),
      unit: json['unit']?.toString() ?? 'Nos',
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  bool get isNegative => availableQuantity < 0;
  bool get isLowStock => availableQuantity <= 5 && availableQuantity >= 0;
  bool get isOut => availableQuantity == 0;
  bool get isAvailable => availableQuantity > 0;

  InventoryModel copyWithProduct(ProductModel? p) {
    return InventoryModel(
      id: id,
      productId: productId,
      product: p ?? product,
      branchId: branchId,
      branch: branch,
      quantity: quantity,
      reservedQuantity: reservedQuantity,
      availableQuantity: availableQuantity,
      unit: unit,
      updatedAt: updatedAt,
      createdAt: createdAt,
    );
  }
}
