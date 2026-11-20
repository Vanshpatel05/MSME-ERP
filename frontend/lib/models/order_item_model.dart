import '../core/utils/decimal_utils.dart';
import 'product_model.dart';

class OrderItemModel {
  final String id;
  final String orderId;
  final String productId;
  final ProductModel? product;
  final double quantity;
  final double unitPrice;
  final double discount;
  final double taxAmount;
  final double lineTotal;

  const OrderItemModel({
    required this.id,
    required this.orderId,
    required this.productId,
    this.product,
    required this.quantity,
    required this.unitPrice,
    required this.discount,
    required this.taxAmount,
    required this.lineTotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    ProductModel? productObj;
    String productId = '';

    if (json['productId'] is Map) {
      productObj = ProductModel.fromJson(
        Map<String, dynamic>.from(json['productId'] as Map),
      );
      productId = productObj.id;
    } else {
      productId = json['productId']?.toString() ?? '';
    }

    return OrderItemModel(
      id: json['_id']?.toString() ?? '',
      orderId: json['orderId']?.toString() ?? '',
      productId: productId,
      product: productObj,
      quantity: DecimalUtils.toDouble(json['quantity']),
      unitPrice: DecimalUtils.toDouble(json['unitPrice']),
      discount: DecimalUtils.toDouble(json['discount']),
      taxAmount: DecimalUtils.toDouble(json['taxAmount']),
      lineTotal: DecimalUtils.toDouble(json['lineTotal']),
    );
  }
}
