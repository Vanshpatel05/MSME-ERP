import '../core/utils/decimal_utils.dart';
import 'product_model.dart';

class SaleItemModel {
  final String id;
  final String? saleId;
  final String productId;
  final ProductModel? product;
  final double quantity;
  final String unit;
  final double sellingPrice;
  final double lineTotal;

  SaleItemModel({
    required this.id,
    this.saleId,
    required this.productId,
    this.product,
    required this.quantity,
    required this.unit,
    required this.sellingPrice,
    required this.lineTotal,
  });

  factory SaleItemModel.fromJson(Map<String, dynamic> json) {
    ProductModel? productObj;
    String pId = '';

    if (json['productId'] is Map) {
      productObj = ProductModel.fromJson(json['productId'] as Map<String, dynamic>);
      pId = productObj.id;
    } else {
      pId = json['productId']?.toString() ?? '';
    }

    return SaleItemModel(
      id: json['_id']?.toString() ?? '',
      saleId: json['saleId']?.toString(),
      productId: pId,
      product: productObj,
      quantity: DecimalUtils.toDouble(json['quantity']),
      unit: json['unit']?.toString() ?? (productObj?.unit ?? 'Nos'),
      sellingPrice: DecimalUtils.toDouble(json['sellingPrice']),
      lineTotal: DecimalUtils.toDouble(json['lineTotal']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'quantity': quantity,
      'unit': unit,
      'sellingPrice': sellingPrice,
      'lineTotal': lineTotal,
    };
  }
}
