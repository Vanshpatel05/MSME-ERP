import '../core/utils/decimal_utils.dart';
import 'branch_model.dart';

class DailyBookModel {
  final String id;
  final String branchId;
  final BranchModel? branch;
  final DateTime bookDate;
  final double openingBalance;
  final double cashSales;
  final double upiSales;
  final double creditSales;
  final double cashReceived;
  final double upiReceived;
  final double bankReceived;
  final double otherReceived;
  final double cashRefunded;
  final double upiRefunded;
  final double bankRefunded;
  final double otherRefunded;
  final double labourWithdrawals;
  final double totalSales;
  final double totalCollections;
  final double totalSalesReturns;
  final double totalRefunds;
  final double totalExpenses;
  final double closingBalance;
  final String status;
  final DateTime? createdAt;

  DailyBookModel({
    required this.id,
    required this.branchId,
    this.branch,
    required this.bookDate,
    this.openingBalance = 0.0,
    this.cashSales = 0.0,
    this.upiSales = 0.0,
    this.creditSales = 0.0,
    this.cashReceived = 0.0,
    this.upiReceived = 0.0,
    this.bankReceived = 0.0,
    this.otherReceived = 0.0,
    this.cashRefunded = 0.0,
    this.upiRefunded = 0.0,
    this.bankRefunded = 0.0,
    this.otherRefunded = 0.0,
    this.labourWithdrawals = 0.0,
    this.totalSales = 0.0,
    this.totalCollections = 0.0,
    this.totalSalesReturns = 0.0,
    this.totalRefunds = 0.0,
    this.totalExpenses = 0.0,
    this.closingBalance = 0.0,
    this.status = 'open',
    this.createdAt,
  });

  factory DailyBookModel.fromJson(Map<String, dynamic> json) {
    BranchModel? bObj;
    String bId = '';
    if (json['branchId'] is Map) {
      bObj = BranchModel.fromJson(json['branchId'] as Map<String, dynamic>);
      bId = bObj.id;
    } else {
      bId = json['branchId']?.toString() ?? '';
    }

    return DailyBookModel(
      id: json['_id']?.toString() ?? '',
      branchId: bId,
      branch: bObj,
      bookDate: json['bookDate'] != null
          ? (DateTime.tryParse(json['bookDate'].toString())?.toLocal() ??
              DateTime.now())
          : DateTime.now(),
      openingBalance: DecimalUtils.toDouble(json['openingBalance']),
      cashSales: DecimalUtils.toDouble(json['cashSales']),
      upiSales: DecimalUtils.toDouble(json['upiSales']),
      creditSales: DecimalUtils.toDouble(json['creditSales']),
      cashReceived: DecimalUtils.toDouble(json['cashReceived']),
      upiReceived: DecimalUtils.toDouble(json['upiReceived']),
      bankReceived: DecimalUtils.toDouble(json['bankReceived']),
      otherReceived: DecimalUtils.toDouble(json['otherReceived']),
      cashRefunded: DecimalUtils.toDouble(json['cashRefunded']),
      upiRefunded: DecimalUtils.toDouble(json['upiRefunded']),
      bankRefunded: DecimalUtils.toDouble(json['bankRefunded']),
      otherRefunded: DecimalUtils.toDouble(json['otherRefunded']),
      labourWithdrawals: DecimalUtils.toDouble(json['labourWithdrawals']),
      totalSales: DecimalUtils.toDouble(json['totalSales']),
      totalCollections: DecimalUtils.toDouble(json['totalCollections']),
      totalSalesReturns: DecimalUtils.toDouble(json['totalSalesReturns']),
      totalRefunds: DecimalUtils.toDouble(json['totalRefunds']),
      totalExpenses: DecimalUtils.toDouble(json['totalExpenses']),
      closingBalance: DecimalUtils.toDouble(json['closingBalance']),
      status: json['status']?.toString() ?? 'open',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal()
          : null,
    );
  }

  DateTime get date => bookDate;
  double get expenses => totalExpenses;
  double get effectiveCashSales => cashSales;
  double get effectiveUpiSales {
    if (upiSales > 0) return upiSales;
    final diff = totalSales - (cashSales + creditSales);
    if (diff > 0) return diff;
    return upiReceived;
  }
  double get effectiveCreditSales => creditSales;
  double get customerPayments => cashReceived + upiReceived + bankReceived + otherReceived;

  static DailyBookModel aggregate(List<DailyBookModel> books, DateTime date) {
    if (books.isEmpty) {
      return DailyBookModel(
        id: 'all',
        branchId: 'all',
        bookDate: date,
      );
    }
    if (books.length == 1) {
      final b = books.first;
      return DailyBookModel(
        id: 'all_${b.id}',
        branchId: 'all',
        branch: BranchModel(
          id: 'all',
          name: 'All Branches',
          code: 'ALL',
          address: '',
          status: 'active',
        ),
        bookDate: b.bookDate,
        openingBalance: b.openingBalance,
        cashSales: b.effectiveCashSales,
        upiSales: b.effectiveUpiSales,
        creditSales: b.effectiveCreditSales,
        cashReceived: b.cashReceived,
        upiReceived: b.upiReceived,
        bankReceived: b.bankReceived,
        otherReceived: b.otherReceived,
        cashRefunded: b.cashRefunded,
        upiRefunded: b.upiRefunded,
        bankRefunded: b.bankRefunded,
        otherRefunded: b.otherRefunded,
        labourWithdrawals: b.labourWithdrawals,
        totalSales: b.totalSales,
        totalCollections: b.totalCollections,
        totalSalesReturns: b.totalSalesReturns,
        totalRefunds: b.totalRefunds,
        totalExpenses: b.totalExpenses,
        closingBalance: b.closingBalance,
        status: b.status,
      );
    }

    double openingBalance = 0;
    double cashSales = 0;
    double upiSales = 0;
    double creditSales = 0;
    double cashReceived = 0;
    double upiReceived = 0;
    double bankReceived = 0;
    double otherReceived = 0;
    double cashRefunded = 0;
    double upiRefunded = 0;
    double bankRefunded = 0;
    double otherRefunded = 0;
    double labourWithdrawals = 0;
    double totalSales = 0;
    double totalCollections = 0;
    double totalSalesReturns = 0;
    double totalRefunds = 0;
    double totalExpenses = 0;
    double closingBalance = 0;

    for (final b in books) {
      openingBalance += b.openingBalance;
      cashSales += b.effectiveCashSales;
      upiSales += b.effectiveUpiSales;
      creditSales += b.effectiveCreditSales;
      cashReceived += b.cashReceived;
      upiReceived += b.upiReceived;
      bankReceived += b.bankReceived;
      otherReceived += b.otherReceived;
      cashRefunded += b.cashRefunded;
      upiRefunded += b.upiRefunded;
      bankRefunded += b.bankRefunded;
      otherRefunded += b.otherRefunded;
      labourWithdrawals += b.labourWithdrawals;
      totalSales += b.totalSales;
      totalCollections += b.totalCollections;
      totalSalesReturns += b.totalSalesReturns;
      totalRefunds += b.totalRefunds;
      totalExpenses += b.totalExpenses;
      closingBalance += b.closingBalance;
    }

    return DailyBookModel(
      id: 'all_${date.millisecondsSinceEpoch}',
      branchId: 'all',
      branch: BranchModel(
        id: 'all',
        name: 'All Branches',
        code: 'ALL',
        address: '',
        status: 'active',
      ),
      bookDate: date,
      openingBalance: openingBalance,
      cashSales: cashSales,
      upiSales: upiSales,
      creditSales: creditSales,
      cashReceived: cashReceived,
      upiReceived: upiReceived,
      bankReceived: bankReceived,
      otherReceived: otherReceived,
      cashRefunded: cashRefunded,
      upiRefunded: upiRefunded,
      bankRefunded: bankRefunded,
      otherRefunded: otherRefunded,
      labourWithdrawals: labourWithdrawals,
      totalSales: totalSales,
      totalCollections: totalCollections,
      totalSalesReturns: totalSalesReturns,
      totalRefunds: totalRefunds,
      totalExpenses: totalExpenses,
      closingBalance: closingBalance,
      status: 'open',
    );
  }
}
