import '../core/utils/decimal_utils.dart';

class ProductModel {
  final String id;
  final String name;
  final String productCode;
  final String unit;
  final double sellingPrice;
  final String? stockGroup;
  final String status;
  final DateTime? createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.productCode,
    required this.unit,
    required this.sellingPrice,
    this.stockGroup,
    this.status = 'active',
    this.createdAt,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      productCode: json['productCode']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'Nos',
      sellingPrice: DecimalUtils.toDouble(json['sellingPrice']),
      stockGroup: json['stockGroup']?.toString(),
      status: json['status']?.toString() ?? 'active',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'productCode': productCode,
      'unit': unit,
      'sellingPrice': sellingPrice,
      'stockGroup': stockGroup,
      'status': status,
    };
  }

  bool get isActive => status == 'active';
  String get displayName => '$name ($productCode)';
}
