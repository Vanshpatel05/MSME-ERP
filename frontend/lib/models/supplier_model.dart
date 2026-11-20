import '../core/utils/decimal_utils.dart';

class SupplierModel {
  final String id;
  final String supplierCode;
  final String name;
  final String status;
  final String? phone;
  final String? address;
  final String? email;
  final String? gstNumber;
  final String? pan;
  final double openingBalance;
  final String? notes;
  final DateTime? createdAt;

  SupplierModel({
    required this.id,
    required this.supplierCode,
    required this.name,
    this.status = 'active',
    this.phone,
    this.address,
    this.email,
    this.gstNumber,
    this.pan,
    this.openingBalance = 0.0,
    this.notes,
    this.createdAt,
  });

  factory SupplierModel.fromJson(Map<String, dynamic> json) {
    return SupplierModel(
      id: json['_id']?.toString() ?? '',
      supplierCode: json['supplierCode']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      email: json['email']?.toString(),
      gstNumber: json['gstNumber']?.toString(),
      pan: json['pan']?.toString(),
      openingBalance: DecimalUtils.toDouble(json['openingBalance']),
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'supplierCode': supplierCode,
      'name': name,
      'status': status,
      'phone': phone,
      'address': address,
      'email': email,
      'gstNumber': gstNumber,
      'pan': pan,
      'openingBalance': openingBalance,
      'notes': notes,
    };
  }

  double get currentBalance => openingBalance;
}
