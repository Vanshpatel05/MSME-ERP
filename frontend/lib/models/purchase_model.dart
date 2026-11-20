import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'product_model.dart';
import 'supplier_model.dart';

class PurchaseItemModel {
  final String id;
  final String productId;
  final ProductModel? product;
  final double quantity;
  final String unit;
  final double purchasePrice;
  final double lineTotal;

  PurchaseItemModel({
    required this.id,
    required this.productId,
    this.product,
    required this.quantity,
    required this.unit,
    required this.purchasePrice,
    required this.lineTotal,
  });

  factory PurchaseItemModel.fromJson(Map<String, dynamic> json) {
    ProductModel? pObj;
    String pId = '';
    if (json['productId'] is Map) {
      pObj = ProductModel.fromJson(json['productId'] as Map<String, dynamic>);
      pId = pObj.id;
    } else {
      pId = json['productId']?.toString() ?? '';
    }

    return PurchaseItemModel(
      id: json['_id']?.toString() ?? '',
      productId: pId,
      product: pObj,
      quantity: DecimalUtils.toDouble(json['quantity']),
      unit: json['unit']?.toString() ?? 'Nos',
      purchasePrice: DecimalUtils.toDouble(json['purchasePrice']),
      lineTotal: DecimalUtils.toDouble(json['lineTotal']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'quantity': quantity,
      'unit': unit,
      'purchasePrice': purchasePrice,
      'lineTotal': lineTotal,
    };
  }

  double get unitPrice => purchasePrice;
  double get total => lineTotal;
}

class PurchaseModel {
  final String id;
  final String supplierId;
  final SupplierModel? supplier;
  final String branchId;
  final BranchModel? branch;
  final DateTime purchaseDate;
  final String invoiceNumber;
  final double subtotal;
  final double taxAmount;
  final double totalAmount;
  final String paymentStatus;
  final List<PurchaseItemModel>? items;
  final DateTime? createdAt;

  PurchaseModel({
    required this.id,
    required this.supplierId,
    this.supplier,
    required this.branchId,
    this.branch,
    required this.purchaseDate,
    required this.invoiceNumber,
    this.subtotal = 0.0,
    this.taxAmount = 0.0,
    required this.totalAmount,
    this.paymentStatus = 'pending',
    this.items,
    this.createdAt,
  });

  factory PurchaseModel.fromJson(Map<String, dynamic> json) {
    SupplierModel? sObj;
    String sId = '';
    if (json['supplierId'] is Map) {
      sObj = SupplierModel.fromJson(json['supplierId'] as Map<String, dynamic>);
      sId = sObj.id;
    } else {
      sId = json['supplierId']?.toString() ?? '';
    }

    BranchModel? bObj;
    String bId = '';
    if (json['branchId'] is Map) {
      bObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = bObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return PurchaseModel(
      id: json['_id']?.toString() ?? '',
      supplierId: sId,
      supplier: sObj,
      branchId: bId,
      branch: bObj,
      purchaseDate: json['purchaseDate'] != null
          ? DateTime.tryParse(json['purchaseDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      invoiceNumber: json['invoiceNumber']?.toString() ?? '',
      subtotal: DecimalUtils.toDouble(json['subtotal']),
      taxAmount: DecimalUtils.toDouble(json['taxAmount']),
      totalAmount: DecimalUtils.toDouble(json['totalAmount']),
      paymentStatus: json['paymentStatus']?.toString() ?? 'pending',
      items: (json['items'] as List<dynamic>?)
          ?.map((e) => PurchaseItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  String get purchaseNumber => invoiceNumber.isNotEmpty ? invoiceNumber : 'PUR-${id.length > 6 ? id.substring(id.length - 6).toUpperCase() : id}';
  double get finalAmount => totalAmount;
}
