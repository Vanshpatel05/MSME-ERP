import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'product_model.dart';

class StockReceiptItemModel {
  final String id;
  final String receiptId;
  final String productId;
  final ProductModel? product;
  final double quantity;
  final String unit;

  StockReceiptItemModel({
    required this.id,
    required this.receiptId,
    required this.productId,
    this.product,
    required this.quantity,
    required this.unit,
  });

  factory StockReceiptItemModel.fromJson(Map<String, dynamic> json) {
    ProductModel? pObj;
    String pId = '';
    if (json['productId'] is Map) {
      pObj = ProductModel.fromJson(json['productId'] as Map<String, dynamic>);
      pId = pObj.id;
    } else {
      pId = json['productId']?.toString() ?? '';
    }

    return StockReceiptItemModel(
      id: json['_id']?.toString() ?? '',
      receiptId: json['receiptId']?.toString() ?? '',
      productId: pId,
      product: pObj,
      quantity: DecimalUtils.toDouble(json['quantity']),
      unit: json['unit']?.toString() ?? 'Nos',
    );
  }
}

class StockReceiptModel {
  final String id;
  final String? purchaseId;
  final String branchId;
  final BranchModel? branch;
  final DateTime receiptDate;
  final String status;
  final List<StockReceiptItemModel>? items;
  final DateTime? createdAt;

  StockReceiptModel({
    required this.id,
    this.purchaseId,
    required this.branchId,
    this.branch,
    required this.receiptDate,
    required this.status,
    this.items,
    this.createdAt,
  });

  factory StockReceiptModel.fromJson(Map<String, dynamic> json) {
    BranchModel? bObj;
    String bId = '';
    if (json['branchId'] is Map) {
      bObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = bObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return StockReceiptModel(
      id: json['_id']?.toString() ?? '',
      purchaseId: json['purchaseId']?.toString(),
      branchId: bId,
      branch: bObj,
      receiptDate: json['receiptDate'] != null
          ? DateTime.tryParse(json['receiptDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      status: json['status']?.toString() ?? 'received',
      items: (json['items'] as List<dynamic>?)
          ?.map((e) => StockReceiptItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
