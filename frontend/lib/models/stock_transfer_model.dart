import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';
import 'product_model.dart';

class StockTransferItemModel {
  final String id;
  final String transferId;
  final String productId;
  final ProductModel? product;
  final double quantity;
  final String unit;

  StockTransferItemModel({
    required this.id,
    required this.transferId,
    required this.productId,
    this.product,
    required this.quantity,
    required this.unit,
  });

  factory StockTransferItemModel.fromJson(Map<String, dynamic> json) {
    ProductModel? pObj;
    String pId = '';
    if (json['productId'] is Map) {
      pObj = ProductModel.fromJson(json['productId'] as Map<String, dynamic>);
      pId = pObj.id;
    } else {
      pId = json['productId']?.toString() ?? '';
    }

    return StockTransferItemModel(
      id: json['_id']?.toString() ?? '',
      transferId: json['transferId']?.toString() ?? '',
      productId: pId,
      product: pObj,
      quantity: DecimalUtils.toDouble(json['quantity']),
      unit: json['unit']?.toString() ?? 'Nos',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'quantity': quantity,
      'unit': unit,
    };
  }
}

class StockTransferModel {
  final String id;
  final String sourceBranchId;
  final BranchModel? sourceBranch;
  final String destinationBranchId;
  final BranchModel? destinationBranch;
  final DateTime transferDate;
  final List<StockTransferItemModel>? items;
  final DateTime? createdAt;

  // Status lifecycle fields
  final String status; // 'pending', 'completed', 'cancelled'
  final String? acceptedBy;
  final DateTime? acceptedAt;

  StockTransferModel({
    required this.id,
    required this.sourceBranchId,
    this.sourceBranch,
    required this.destinationBranchId,
    this.destinationBranch,
    required this.transferDate,
    this.items,
    this.createdAt,
    this.status = 'pending',
    this.acceptedBy,
    this.acceptedAt,
  });

  factory StockTransferModel.fromJson(Map<String, dynamic> json) {
    BranchModel? srcObj;
    String srcId = '';
    if (json['sourceBranchId'] is Map) {
      srcObj = BranchModel.fromJson(json['sourceBranchId'] as Map<String, dynamic>);
      srcId = srcObj.id;
    } else {
      srcId = json['sourceBranchId']?.toString() ?? '';
    }

    BranchModel? destObj;
    String destId = '';
    if (json['destinationBranchId'] is Map) {
      destObj = BranchModel.fromJson(json['destinationBranchId'] as Map<String, dynamic>);
      destId = destObj.id;
    } else {
      destId = json['destinationBranchId']?.toString() ?? '';
    }

    return StockTransferModel(
      id: json['_id']?.toString() ?? '',
      sourceBranchId: srcId,
      sourceBranch: srcObj,
      destinationBranchId: destId,
      destinationBranch: destObj,
      transferDate: json['transferDate'] != null
          ? DateTime.tryParse(json['transferDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      items: (json['items'] as List<dynamic>?)
          ?.map((e) => StockTransferItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      status: json['status']?.toString() ?? 'pending',
      acceptedBy: json['acceptedBy']?.toString(),
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'].toString())
          : null,
    );
  }

  String get transferNumber => 'TRF-${id.length > 6 ? id.substring(id.length - 6).toUpperCase() : id}';

  // Status helpers
  bool get isPending => status == 'pending';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  // Check if the current branch (passed as argument) is the destination branch
  bool isDestinationBranch(String branchId) => destinationBranchId == branchId;
}
