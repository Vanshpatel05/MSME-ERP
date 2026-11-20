import '../core/utils/decimal_utils.dart';

class CustomerSiteModel {
  final String id;
  final String siteCode;
  final String customerId;
  final String siteName;
  final String siteAddress;
  final String status;
  final String? contactPerson;
  final String? contactPhone;
  final String? notes;
  final DateTime? createdAt;
  final double totalInvoiced;
  final double totalPaid;
  final double outstanding;
  final int salesCount;

  CustomerSiteModel({
    required this.id,
    required this.siteCode,
    required this.customerId,
    required this.siteName,
    required this.siteAddress,
    this.status = 'active',
    this.contactPerson,
    this.contactPhone,
    this.notes,
    this.createdAt,
    this.totalInvoiced = 0.0,
    this.totalPaid = 0.0,
    this.outstanding = 0.0,
    this.salesCount = 0,
  });

  factory CustomerSiteModel.fromJson(Map<String, dynamic> json) {
    return CustomerSiteModel(
      id: json['_id']?.toString() ?? '',
      siteCode: json['siteCode']?.toString() ?? '',
      customerId: json['customerId'] is Map
          ? (json['customerId']['_id']?.toString() ?? '')
          : (json['customerId']?.toString() ?? ''),
      siteName: json['siteName']?.toString() ?? '',
      siteAddress: json['siteAddress']?.toString() ?? '',
      status: json['status']?.toString() ?? 'active',
      contactPerson: json['contactPerson']?.toString(),
      contactPhone: json['contactPhone']?.toString(),
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      totalInvoiced: DecimalUtils.toDouble(json['totalInvoiced']),
      totalPaid: DecimalUtils.toDouble(json['totalPaid']),
      outstanding: DecimalUtils.toDouble(json['outstanding']),
      salesCount: json['salesCount'] is num ? (json['salesCount'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'siteCode': siteCode,
      'customerId': customerId,
      'siteName': siteName,
      'siteAddress': siteAddress,
      'status': status,
      'contactPerson': contactPerson,
      'contactPhone': contactPhone,
      'notes': notes,
    };
  }
}
