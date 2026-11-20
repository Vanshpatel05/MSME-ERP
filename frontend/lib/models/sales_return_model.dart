import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'sale_model.dart';

class ReturnableItemModel {
  final String saleItemId;
  final String productId;
  final String productName;
  final String productCode;
  final String unit;
  final double sellingPrice;
  final double soldQuantity;
  final double alreadyReturnedQuantity;
  final double remainingReturnableQuantity;

  ReturnableItemModel({
    required this.saleItemId,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.unit,
    required this.sellingPrice,
    required this.soldQuantity,
    required this.alreadyReturnedQuantity,
    required this.remainingReturnableQuantity,
  });

  factory ReturnableItemModel.fromJson(Map<String, dynamic> json) {
    String pId = '';
    String pName = '';
    String pCode = '';
    String pUnit = 'Nos';
    double pPrice = 0.0;

    if (json['productId'] is Map) {
      final pMap = json['productId'] as Map<String, dynamic>;
      pId = pMap['_id']?.toString() ?? '';
      pName = pMap['name']?.toString() ?? pMap['productName']?.toString() ?? '';
      pCode = pMap['productCode']?.toString() ?? '';
      pUnit = pMap['unit']?.toString() ?? 'Nos';
      pPrice = DecimalUtils.toDouble(pMap['sellingPrice']);
    } else {
      pId = json['productId']?.toString() ?? '';
    }

    if (pName.isEmpty) {
      pName = json['productName']?.toString() ??
          json['name']?.toString() ??
          'Product';
    }
    if (pCode.isEmpty) {
      pCode = json['productCode']?.toString() ?? '';
    }
    if (json['unit'] != null && json['unit'].toString().isNotEmpty) {
      pUnit = json['unit'].toString();
    }

    final sPrice = json['sellingPrice'] != null
        ? DecimalUtils.toDouble(json['sellingPrice'])
        : (json['returnPrice'] != null
            ? DecimalUtils.toDouble(json['returnPrice'])
            : pPrice);

    final sQty = DecimalUtils.toDouble(
      json['soldQuantity'] ?? json['originalQuantity'] ?? json['quantity'],
    );
    final retQty = DecimalUtils.toDouble(json['alreadyReturnedQuantity']);
    final remQty = json['remainingReturnableQuantity'] != null
        ? DecimalUtils.toDouble(json['remainingReturnableQuantity'])
        : (sQty - retQty).clamp(0.0, sQty);

    return ReturnableItemModel(
      saleItemId: json['originalSaleItemId']?.toString() ??
          json['saleItemId']?.toString() ??
          json['_id']?.toString() ??
          '',
      productId: pId,
      productName: pName,
      productCode: pCode,
      unit: pUnit,
      sellingPrice: sPrice,
      soldQuantity: sQty,
      alreadyReturnedQuantity: retQty,
      remainingReturnableQuantity: remQty,
    );
  }
}

class ReturnableSaleModel {
  final SaleModel sale;
  final List<ReturnableItemModel> items;
  final double currentInvoiceTotal;
  final double totalPaid;
  final double currentOutstanding;
  final double excessAmount;
  final bool hasReturnableItems;

  ReturnableSaleModel({
    required this.sale,
    required this.items,
    required this.currentInvoiceTotal,
    required this.totalPaid,
    required this.currentOutstanding,
    required this.excessAmount,
    required this.hasReturnableItems,
  });

  factory ReturnableSaleModel.fromJson(Map<String, dynamic> json) {
    final saleData = json['sale'] is Map
        ? Map<String, dynamic>.from(json['sale'] as Map)
        : <String, dynamic>{};

    final itemsList = (json['items'] as List<dynamic>?)
            ?.map((e) => ReturnableItemModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final invoiceData = json['invoice'] is Map
        ? json['invoice'] as Map<String, dynamic>
        : (json['totals'] is Map ? json['totals'] as Map<String, dynamic> : json);

    // If saleData totalAmount is missing or 0, populate from invoiceData
    if (saleData['totalAmount'] == null || saleData['totalAmount'] == 0) {
      saleData['totalAmount'] = invoiceData['originalInvoiceTotal'] ??
          invoiceData['currentInvoiceTotal'] ??
          0;
    }

    final origTotal = DecimalUtils.toDouble(
      invoiceData['originalInvoiceTotal'] ??
          invoiceData['currentInvoiceTotal'] ??
          saleData['totalAmount'],
    );
    final curTotal = DecimalUtils.toDouble(
      invoiceData['currentInvoiceTotal'] ?? origTotal,
    );
    final paid = DecimalUtils.toDouble(invoiceData['totalPaid']);
    final outst = DecimalUtils.toDouble(invoiceData['currentOutstanding']);
    final excess = DecimalUtils.toDouble(invoiceData['excessAmount']);

    return ReturnableSaleModel(
      sale: SaleModel.fromJson(saleData),
      items: itemsList,
      currentInvoiceTotal: curTotal > 0 ? curTotal : origTotal,
      totalPaid: paid,
      currentOutstanding: outst,
      excessAmount: excess,
      hasReturnableItems: json['hasReturnableItems'] == true ||
          itemsList.any((it) => it.remainingReturnableQuantity > 0),
    );
  }
}

class SalesReturnModel {
  final String id;
  final String? returnNumber;
  final String originalSaleId;
  final String? invoiceNumber;
  final String? customerName;
  final String? customerPhone;
  final String returnBranchId;
  final BranchModel? returnBranch;
  final DateTime returnDate;
  final double totalReturnAmount;
  final double refundAmount;
  final String refundMode;
  final String? notes;
  final DateTime? createdAt;

  SalesReturnModel({
    required this.id,
    this.returnNumber,
    required this.originalSaleId,
    this.invoiceNumber,
    this.customerName,
    this.customerPhone,
    required this.returnBranchId,
    this.returnBranch,
    required this.returnDate,
    required this.totalReturnAmount,
    required this.refundAmount,
    required this.refundMode,
    this.notes,
    this.createdAt,
  });

  String get effectiveCustomerName {
    if (customerName != null && customerName!.trim().isNotEmpty) {
      return customerName!.trim();
    }
    return 'Walk-in Customer';
  }

  String get effectiveInvoiceNumber {
    if (invoiceNumber != null && invoiceNumber!.trim().isNotEmpty) {
      return invoiceNumber!.trim();
    }
    return originalSaleId;
  }

  factory SalesReturnModel.fromJson(Map<String, dynamic> json) {
    String saleId = '';
    String? invNum;
    String? custName;
    String? custPhone;

    if (json['originalSaleId'] is Map) {
      final saleMap = json['originalSaleId'] as Map<String, dynamic>;
      saleId = saleMap['_id']?.toString() ?? '';
      invNum = saleMap['invoiceNumber']?.toString();
      custName = saleMap['customerName']?.toString();
      custPhone = saleMap['customerPhone']?.toString();
    } else {
      saleId = json['originalSaleId']?.toString() ?? '';
    }

    if (json['customerId'] is Map) {
      final custMap = json['customerId'] as Map<String, dynamic>;
      custName = custMap['name']?.toString() ?? custName;
      custPhone = custMap['phone']?.toString() ?? custPhone;
    }

    BranchModel? branchObj;
    String branchId = '';
    if (json['returnBranchId'] is Map) {
      branchObj = BranchModel.fromJson(
        json['returnBranchId'] as Map<String, dynamic>,
      );
      branchId = branchObj.id;
    } else {
      branchId = json['returnBranchId']?.toString() ?? '';
    }

    return SalesReturnModel(
      id: json['_id']?.toString() ?? '',
      returnNumber: json['returnNumber']?.toString(),
      originalSaleId: saleId,
      invoiceNumber: invNum,
      customerName: custName,
      customerPhone: custPhone,
      returnBranchId: branchId,
      returnBranch: branchObj,
      returnDate: json['returnDate'] != null
          ? DateTime.tryParse(json['returnDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      totalReturnAmount: DecimalUtils.toDouble(
        json['totalAmount'] ?? json['totalReturnAmount'],
      ),
      refundAmount: DecimalUtils.toDouble(json['refundAmount']),
      refundMode: json['refundMode']?.toString() ?? 'none',
      notes: json['reason']?.toString() ?? json['notes']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
