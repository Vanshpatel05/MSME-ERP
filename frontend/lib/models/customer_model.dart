import '../core/utils/decimal_utils.dart';

class CustomerModel {
  final String id;
  final String customerCode;
  final String name;
  final String? customerType;
  final String? phone;
  final String? address;
  final String? email;
  final String? pan;
  final String? gstNumber;
  final double creditLimit;
  final double openingBalance;
  final String? openingBalanceType;
  final String status;
  final String? notes;
  final double outstanding;
  final DateTime? createdAt;

  CustomerModel({
    required this.id,
    required this.customerCode,
    required this.name,
    this.customerType,
    this.phone,
    this.address,
    this.email,
    this.pan,
    this.gstNumber,
    this.creditLimit = 0.0,
    this.openingBalance = 0.0,
    this.openingBalanceType,
    this.status = 'active',
    this.notes,
    this.outstanding = 0.0,
    this.createdAt,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      customerCode: json['customerCode']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Customer',
      customerType: json['customerType']?.toString(),
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      email: json['email']?.toString(),
      pan: json['pan']?.toString(),
      gstNumber: json['gstNumber']?.toString(),
      creditLimit: DecimalUtils.toDouble(json['creditLimit']),
      openingBalance: DecimalUtils.toDouble(json['openingBalance']),
      openingBalanceType: json['openingBalanceType']?.toString(),
      status: json['status']?.toString() ?? 'active',
      notes: json['notes']?.toString(),
      outstanding: DecimalUtils.toDouble(json['outstanding']),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'customerCode': customerCode,
      'name': name,
      'customerType': customerType,
      'phone': phone,
      'address': address,
      'email': email,
      'pan': pan,
      'gstNumber': gstNumber,
      'creditLimit': creditLimit,
      'openingBalance': openingBalance,
      'openingBalanceType': openingBalanceType,
      'status': status,
      'notes': notes,
    };
  }

  bool get isWalkIn => customerType?.toLowerCase() == 'walk-in';
  bool get isContractor => customerType?.toLowerCase() == 'contractor';
  bool get isRetailer => customerType?.toLowerCase() == 'retailer';
  double get currentBalance => outstanding;
}
