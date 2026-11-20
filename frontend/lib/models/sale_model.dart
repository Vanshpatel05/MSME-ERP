import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'customer_model.dart';
import 'customer_site_model.dart';
import 'payment_model.dart';
import 'sale_item_model.dart';

class SaleModel {
  final String id;
  final String invoiceNumber;
  final String? customerId;
  final CustomerModel? customer;
  final String? customerName;
  final String? customerPhone;
  final String sellingBranchId;
  final BranchModel? sellingBranch;
  final String fulfillmentBranchId;
  final BranchModel? fulfillmentBranch;
  final String? siteId;
  final CustomerSiteModel? site;
  final DateTime saleDate;
  final double subtotal;
  final double discount;
  final double taxableAmount;
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double taxAmount;
  final double deliveryCharges;
  final double roundOff;
  final double totalAmount;
  final String paymentType;
  final String paymentStatus;
  final bool invoiceRequired;
  final String? notes;
  final String? deliveryAddress;
  final String? createdBy;
  final DateTime? createdAt;

  // Detail view properties
  final List<SaleItemModel>? items;
  final List<PaymentModel>? payments;
  final double? paidAmount;
  final double? outstandingAmount;

  SaleModel({
    required this.id,
    required this.invoiceNumber,
    this.customerId,
    this.customer,
    this.customerName,
    this.customerPhone,
    required this.sellingBranchId,
    this.sellingBranch,
    required this.fulfillmentBranchId,
    this.fulfillmentBranch,
    this.siteId,
    this.site,
    required this.saleDate,
    this.subtotal = 0.0,
    this.discount = 0.0,
    this.taxableAmount = 0.0,
    this.cgstAmount = 0.0,
    this.sgstAmount = 0.0,
    this.igstAmount = 0.0,
    this.taxAmount = 0.0,
    this.deliveryCharges = 0.0,
    this.roundOff = 0.0,
    required this.totalAmount,
    required this.paymentType,
    this.paymentStatus = 'pending',
    this.invoiceRequired = false,
    this.notes,
    this.deliveryAddress,
    this.createdBy,
    this.createdAt,
    this.items,
    this.payments,
    this.paidAmount,
    this.outstandingAmount,
  });

  factory SaleModel.fromJson(Map<String, dynamic> json) {
    CustomerModel? custObj;
    String? custId;
    if (json['customerId'] is Map) {
      custObj = CustomerModel.fromJson(json['customerId'] as Map<String, dynamic>);
      custId = custObj.id;
    } else {
      custId = json['customerId']?.toString();
    }

    BranchModel? sellBranchObj;
    String sBranchId = '';
    if (json['sellingBranchId'] is Map) {
      sellBranchObj = BranchModel.fromJson(json['sellingBranchId'] as Map<String, dynamic>);
      sBranchId = sellBranchObj.id;
    } else {
      sBranchId = json['sellingBranchId']?.toString() ?? '';
    }

    BranchModel? fulBranchObj;
    String fBranchId = '';
    if (json['fulfillmentBranchId'] is Map) {
      fulBranchObj = BranchModel.fromJson(json['fulfillmentBranchId'] as Map<String, dynamic>);
      fBranchId = fulBranchObj.id;
    } else {
      fBranchId = json['fulfillmentBranchId']?.toString() ?? '';
    }

    CustomerSiteModel? siteObj;
    String? sId;
    if (json['siteId'] is Map) {
      siteObj = CustomerSiteModel.fromJson(json['siteId'] as Map<String, dynamic>);
      sId = siteObj.id;
    } else {
      sId = json['siteId']?.toString();
    }

    return SaleModel(
      id: json['_id']?.toString() ?? '',
      invoiceNumber: json['invoiceNumber']?.toString() ?? '',
      customerId: custId,
      customer: custObj,
      customerName: json['customerName']?.toString() ?? custObj?.name,
      customerPhone: json['customerPhone']?.toString() ?? custObj?.phone,
      sellingBranchId: sBranchId,
      sellingBranch: sellBranchObj,
      fulfillmentBranchId: fBranchId,
      fulfillmentBranch: fulBranchObj,
      siteId: sId,
      site: siteObj,
      saleDate: json['saleDate'] != null
          ? DateTime.tryParse(json['saleDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      subtotal: DecimalUtils.toDouble(json['subtotal']),
      discount: DecimalUtils.toDouble(json['discount']),
      taxableAmount: DecimalUtils.toDouble(json['taxableAmount']),
      cgstAmount: DecimalUtils.toDouble(json['cgstAmount']),
      sgstAmount: DecimalUtils.toDouble(json['sgstAmount']),
      igstAmount: DecimalUtils.toDouble(json['igstAmount']),
      taxAmount: DecimalUtils.toDouble(json['taxAmount']),
      deliveryCharges: DecimalUtils.toDouble(json['deliveryCharges']),
      roundOff: DecimalUtils.toDouble(json['roundOff']),
      totalAmount: DecimalUtils.toDouble(json['totalAmount']),
      paymentType: json['paymentType']?.toString() ?? 'cash',
      paymentStatus: json['paymentStatus']?.toString() ?? 'pending',
      invoiceRequired: json['invoiceRequired'] == true,
      notes: json['notes']?.toString(),
      deliveryAddress: json['deliveryAddress']?.toString(),
      createdBy: json['createdBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      paidAmount: json['paidAmount'] != null ? DecimalUtils.toDouble(json['paidAmount']) : null,
      outstandingAmount: json['outstandingAmount'] != null
          ? DecimalUtils.toDouble(json['outstandingAmount'])
          : null,
    );
  }

  bool get isPaid => paymentStatus == 'paid';
  bool get isPartial => paymentStatus == 'partial';
  bool get isPending => paymentStatus == 'pending';

  bool get isCash => paymentType == 'cash';
  bool get isUpi => paymentType == 'upi';
  bool get isCredit => paymentType == 'credit';
  bool get isCod => paymentType == 'cod';

  String get effectiveCustomerName => customerName?.isNotEmpty == true
      ? customerName!
      : (customer?.name ?? 'Walk-in Customer');

  double get finalAmount => totalAmount;
  BranchModel? get branch => sellingBranch;

  SaleModel copyWithDetails({
    List<SaleItemModel>? items,
    List<PaymentModel>? payments,
    double? paidAmount,
    double? outstandingAmount,
    double? roundOff,
  }) {
    return SaleModel(
      id: id,
      invoiceNumber: invoiceNumber,
      customerId: customerId,
      customer: customer,
      customerName: customerName,
      customerPhone: customerPhone,
      sellingBranchId: sellingBranchId,
      sellingBranch: sellingBranch,
      fulfillmentBranchId: fulfillmentBranchId,
      fulfillmentBranch: fulfillmentBranch,
      siteId: siteId,
      site: site,
      saleDate: saleDate,
      subtotal: subtotal,
      discount: discount,
      taxableAmount: taxableAmount,
      cgstAmount: cgstAmount,
      sgstAmount: sgstAmount,
      igstAmount: igstAmount,
      taxAmount: taxAmount,
      deliveryCharges: deliveryCharges,
      roundOff: roundOff ?? this.roundOff,
      totalAmount: totalAmount,
      paymentType: paymentType,
      paymentStatus: paymentStatus,
      invoiceRequired: invoiceRequired,
      notes: notes,
      deliveryAddress: deliveryAddress,
      createdBy: createdBy,
      createdAt: createdAt,
      items: items ?? this.items,
      payments: payments ?? this.payments,
      paidAmount: paidAmount ?? this.paidAmount,
      outstandingAmount: outstandingAmount ?? this.outstandingAmount,
    );
  }
}
