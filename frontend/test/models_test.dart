import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/branch_model.dart';
import 'package:frontend/models/customer_model.dart';
import 'package:frontend/models/daily_book_model.dart';
import 'package:frontend/models/inventory_model.dart';
import 'package:frontend/models/sale_model.dart';
import 'package:frontend/models/sales_return_model.dart';

void main() {
  group('Backend Models Serialization Tests', () {
    test('CustomerModel parses Decimal128 balance and identifies category', () {
      final json = {
        '_id': '60c72b2f9b1d8b0015b6d911',
        'customerCode': 'CUST-001',
        'name': 'Ramesh Patel Construction',
        'customerType': 'Contractor',
        'phone': '9876543210',
        'creditLimit': {'\$numberDecimal': '500000'},
        'outstanding': {'\$numberDecimal': '125400.75'},
        'status': 'active',
      };

      final customer = CustomerModel.fromJson(json);
      expect(customer.id, '60c72b2f9b1d8b0015b6d911');
      expect(customer.customerCode, 'CUST-001');
      expect(customer.isContractor, isTrue);
      expect(customer.creditLimit, 500000.0);
      expect(customer.outstanding, 125400.75);
      expect(customer.currentBalance, 125400.75);
    });

    test('BranchModel distinguishes DCD-01 and DCD-02', () {
      final dcd01Json = {
        '_id': '6a7b581dad8de3b1dc976f64',
        'code': 'DCD-01',
        'name': 'Dipika Cement Depo',
        'address': 'Highway Branch',
      };

      final dcd02Json = {
        '_id': '6a7b58c1ad8de3b1dc976f65',
        'code': 'DCD-02',
        'name': 'Dipika Cement Depo',
        'address': 'Ganj Bazaar Branch',
      };

      final b1 = BranchModel.fromJson(dcd01Json);
      final b2 = BranchModel.fromJson(dcd02Json);

      expect(b1.isDcd01, isTrue);
      expect(b1.isDcd02, isFalse);
      expect(b2.isDcd01, isFalse);
      expect(b2.isDcd02, isTrue);
    });

    test('InventoryModel preserves negative stock quantity from backend', () {
      final json = {
        '_id': 'inv_101',
        'productId': 'prod_404',
        'branchId': '6a7b581dad8de3b1dc976f64',
        'availableQuantity': {'\$numberDecimal': '-1.0'},
      };

      final item = InventoryModel.fromJson(json);
      expect(item.availableQuantity, -1.0);
      expect(item.isAvailable, isFalse);
    });

    test('SaleModel maintains selling branch and fulfillment branch distinction', () {
      final json = {
        '_id': 'sale_999',
        'invoiceNumber': 'INV-2026-0001',
        'sellingBranchId': {
          '_id': '6a7b581dad8de3b1dc976f64',
          'code': 'DCD-01',
          'name': 'Dipika Cement Depo - Highway',
        },
        'fulfillmentBranchId': {
          '_id': '6a7b58c1ad8de3b1dc976f65',
          'code': 'DCD-02',
          'name': 'Dipika Cement Depo - Ganj Bazaar',
        },
        'saleDate': '2026-10-04T10:00:00.000Z',
        'totalAmount': {'\$numberDecimal': '45000.0'},
        'paymentType': 'credit',
        'paymentStatus': 'pending',
      };

      final sale = SaleModel.fromJson(json);
      expect(sale.invoiceNumber, 'INV-2026-0001');
      expect(sale.sellingBranchId, '6a7b581dad8de3b1dc976f64');
      expect(sale.fulfillmentBranchId, '6a7b58c1ad8de3b1dc976f65');
      expect(sale.sellingBranch?.code, 'DCD-01');
      expect(sale.fulfillmentBranch?.code, 'DCD-02');
      expect(sale.isCredit, isTrue);
      expect(sale.finalAmount, 45000.0);
    });

    test('DailyBookModel parses branch cash and inflow metrics correctly', () {
      final json = {
        '_id': 'book_888',
        'branchId': '6a7b581dad8de3b1dc976f64',
        'bookDate': '2026-10-04T00:00:00.000Z',
        'totalSales': {'\$numberDecimal': '125000.0'},
        'cashSales': {'\$numberDecimal': '45000.0'},
        'creditSales': {'\$numberDecimal': '80000.0'},
        'cashReceived': {'\$numberDecimal': '20000.0'},
        'upiReceived': {'\$numberDecimal': '15000.0'},
        'totalExpenses': {'\$numberDecimal': '3500.0'},
        'labourWithdrawals': {'\$numberDecimal': '1200.0'},
      };

      final book = DailyBookModel.fromJson(json);
      expect(book.totalSales, 125000.0);
      expect(book.cashSales, 45000.0);
      expect(book.creditSales, 80000.0);
      expect(book.expenses, 3500.0);
      expect(book.labourWithdrawals, 1200.0);
    });

    test('ReturnableItemModel and ReturnableSaleModel parse backend response correctly', () {
      final backendResponse = {
        'sale': {
          '_id': '65ba001',
          'invoiceNumber': 'DCD-INV-000042',
          'customerId': '65ca001',
          'customerName': 'Sharma Contractors',
          'customerPhone': '9876543210',
          'sellingBranchId': '6a7b581dad8de3b1dc976f64',
          'fulfillmentBranchId': '6a7b581dad8de3b1dc976f64',
          'saleDate': '2026-10-06T10:00:00.000Z',
          'paymentType': 'cash',
          'paymentStatus': 'paid',
        },
        'invoice': {
          'invoiceNumber': 'DCD-INV-000042',
          'originalInvoiceTotal': 3800.0,
          'totalReturnedAmount': 0.0,
          'currentInvoiceTotal': 3800.0,
          'totalPaid': 3800.0,
          'currentOutstanding': 0.0,
          'excessAmount': 0.0,
        },
        'items': [
          {
            'originalSaleItemId': '65item001',
            'productId': {
              '_id': '65prod001',
              'productCode': 'ACC-01',
              'name': 'ACC Gold 53 Grade',
              'category': 'Cement',
              'unit': 'Bags',
              'sellingPrice': 380.0,
              'status': 'active',
            },
            'originalQuantity': 10.0,
            'alreadyReturnedQuantity': 0.0,
            'remainingReturnableQuantity': 10.0,
            'unit': 'Bags',
            'sellingPrice': 380.0,
            'lineTotal': 3800.0,
            'fullyReturned': false,
          }
        ],
        'hasReturnableItems': true,
      };

      final returnableSale = ReturnableSaleModel.fromJson(backendResponse);
      expect(returnableSale.sale.invoiceNumber, 'DCD-INV-000042');
      expect(returnableSale.currentInvoiceTotal, 3800.0);
      expect(returnableSale.totalPaid, 3800.0);
      expect(returnableSale.currentOutstanding, 0.0);
      expect(returnableSale.items.length, 1);

      final item = returnableSale.items.first;
      expect(item.saleItemId, '65item001');
      expect(item.productId, '65prod001');
      expect(item.productName, 'ACC Gold 53 Grade');
      expect(item.productCode, 'ACC-01');
      expect(item.unit, 'Bags');
      expect(item.soldQuantity, 10.0);
      expect(item.remainingReturnableQuantity, 10.0);
      expect(item.sellingPrice, 380.0);
    });
  });
}
