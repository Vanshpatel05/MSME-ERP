import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'customer_model.dart';
import 'customer_site_model.dart';
import 'order_item_model.dart';
import 'sale_model.dart';

class OrderModel {
  final String id;
  final String saleId;
  final SaleModel? sale;
  final String? customerId;
  final CustomerModel? customer;
  final String sellingBranchId;
  final BranchModel? sellingBranch;
  final String fulfillmentBranchId;
  final BranchModel? fulfillmentBranch;
  final String? siteId;
  final CustomerSiteModel? site;
  final String deliveryAddress;
  final String paymentType;
  final String status;
  final DateTime orderDate;
  final DateTime? expectedDeliveryDate;
  final DateTime? actualDeliveryDate;
  final String? deliveryNotes;
  final String? notes;
  final DateTime? createdAt;
  final double deliveryCharge;
  final List<OrderItemModel> items;

  OrderModel({
    required this.id,
    required this.saleId,
    this.sale,
    this.customerId,
    this.customer,
    required this.sellingBranchId,
    this.sellingBranch,
    required this.fulfillmentBranchId,
    this.fulfillmentBranch,
    this.siteId,
    this.site,
    required this.deliveryAddress,
    required this.paymentType,
    required this.status,
    required this.orderDate,
    this.expectedDeliveryDate,
    this.actualDeliveryDate,
    this.deliveryNotes,
    this.notes,
    this.createdAt,
    this.deliveryCharge = 0.0,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    SaleModel? saleObj;
    String saleId = '';
    if (json['saleId'] is Map) {
      saleObj = SaleModel.fromJson(
        Map<String, dynamic>.from(json['saleId'] as Map),
      );
      saleId = saleObj.id;
    } else {
      saleId = json['saleId']?.toString() ?? '';
    }

    CustomerModel? customerObj;
    String? custId;
    if (json['customerId'] is Map) {
      customerObj = CustomerModel.fromJson(
        Map<String, dynamic>.from(json['customerId'] as Map),
      );
      custId = customerObj.id;
    } else {
      custId = json['customerId']?.toString();
    }

    BranchModel? sBranchObj;
    String sBranchId = '';
    if (json['sellingBranchId'] is Map) {
      sBranchObj = BranchModel.fromJson(
        Map<String, dynamic>.from(json['sellingBranchId'] as Map),
      );
      sBranchId = sBranchObj.id;
    } else {
      sBranchId = json['sellingBranchId']?.toString() ?? '';
    }

    BranchModel? fBranchObj;
    String fBranchId = '';
    if (json['fulfillmentBranchId'] is Map) {
      fBranchObj = BranchModel.fromJson(
        Map<String, dynamic>.from(json['fulfillmentBranchId'] as Map),
      );
      fBranchId = fBranchObj.id;
    } else {
      fBranchId = json['fulfillmentBranchId']?.toString() ?? '';
    }

    CustomerSiteModel? siteObj;
    String? siteId;
    if (json['siteId'] is Map) {
      siteObj = CustomerSiteModel.fromJson(
        Map<String, dynamic>.from(json['siteId'] as Map),
      );
      siteId = siteObj.id;
    } else {
      siteId = json['siteId']?.toString();
    }

    final rawNotes = json['notes']?.toString() ?? json['deliveryNotes']?.toString();

    return OrderModel(
      id: json['_id']?.toString() ?? '',
      saleId: saleId,
      sale: saleObj,
      customerId: custId,
      customer: customerObj,
      sellingBranchId: sBranchId,
      sellingBranch: sBranchObj,
      fulfillmentBranchId: fBranchId,
      fulfillmentBranch: fBranchObj,
      siteId: siteId,
      site: siteObj,
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      paymentType: json['paymentType']?.toString() ?? (saleObj?.paymentType ?? 'cash'),
      status: json['status']?.toString() ?? 'pending',
      orderDate: json['orderDate'] != null
          ? DateTime.tryParse(json['orderDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      expectedDeliveryDate: json['expectedDeliveryDate'] != null
          ? DateTime.tryParse(json['expectedDeliveryDate'].toString())
          : null,
      actualDeliveryDate: json['actualDeliveryDate'] != null
          ? DateTime.tryParse(json['actualDeliveryDate'].toString())
          : null,
      deliveryNotes: rawNotes,
      notes: rawNotes,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      deliveryCharge: DecimalUtils.toDouble(json['deliveryCharges']),
      items: json['items'] is List
          ? (json['items'] as List)
                .whereType<Map>()
                .map(
                  (item) =>
                      OrderItemModel.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }

  String get orderNumber =>
      'ORD-${id.length > 6 ? id.substring(id.length - 6).toUpperCase() : id}';
  String get deliveryStatus => status;
  BranchModel? get branch => sellingBranch;

  bool get isDelivered => status.toLowerCase() == 'delivered';
  bool get isDispatched => status.toLowerCase() == 'dispatched';
  bool get isPending => status.toLowerCase() == 'pending';
  bool get isCancelled => status.toLowerCase() == 'cancelled';

  String get effectivePaymentStatus {
    if (sale != null) return sale!.paymentStatus;
    return paymentType.toLowerCase() == 'cash' ? 'paid' : 'unpaid';
  }

  double get totalAmount => sale?.totalAmount ?? 0.0;
  double get paidAmount => sale?.paidAmount ?? 0.0;
  double get outstandingAmount => sale?.outstandingAmount ?? 0.0;
  bool get isFullyPaid =>
      effectivePaymentStatus.toLowerCase() == 'paid' ||
      (sale != null && outstandingAmount <= 0.001);
}
