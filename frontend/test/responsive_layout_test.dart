import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/storage/local_storage.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/providers/branch_provider.dart';
import 'package:frontend/repositories/auth_repository.dart';
import 'package:frontend/repositories/branch_repository.dart';
import 'package:frontend/widgets/responsive_scaffold.dart';
import 'package:frontend/widgets/responsive_field_row.dart';
import 'package:frontend/widgets/responsive_dialog_title.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shared scaffold does not overflow across screen widths', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await LocalStorage.create();
    final apiClient = ApiClient(storage: storage);
    final authProvider = AuthProvider(
      authRepository: AuthRepository(apiClient: apiClient, storage: storage),
    );
    final branchProvider = BranchProvider(
      branchRepository: BranchRepository(apiClient: apiClient),
      storage: storage,
    );

    addTearDown(authProvider.dispose);
    addTearDown(branchProvider.dispose);

    for (final width in [320.0, 375.0, 575.0, 768.0, 900.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<BranchProvider>.value(value: branchProvider),
          ],
          child: MaterialApp(
            home: ResponsiveScaffold(
              title: 'Orders and Deliveries',
              currentRoute: '/orders',
              actions: [
                ElevatedButton.icon(
                  onPressed: null,
                  icon: Icon(Icons.add),
                  label: Text('Create New Order'),
                ),
                SizedBox(width: 8),
                IconButton(
                  onPressed: null,
                  tooltip: 'Refresh Orders',
                  icon: Icon(Icons.refresh),
                ),
              ],
              body: SizedBox.expand(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'width: $width');
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('responsive field groups fit narrow dialogs at larger text', (
    tester,
  ) async {
    for (final width in [280.0, 320.0, 375.0, 480.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: ResponsiveFieldRow(
                    fields: [
                      TextFormField(
                        decoration: const InputDecoration(
                          labelText: 'Supplier / Mill Name',
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        value: 'branch',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Receiving Branch',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'branch',
                            child: Text('Branch with a long location name'),
                          ),
                        ],
                        onChanged: (_) {},
                      ),
                      DropdownButtonFormField<String>(
                        value: 'transfer',
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Payment Mode',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'transfer',
                            child: Text('Bank Transfer'),
                          ),
                        ],
                        onChanged: (_) {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'width: $width');
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('long dialog titles do not overflow on phone widths', (
    tester,
  ) async {
    for (final width in [320.0, 375.0, 480.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AlertDialog(
                title: const ResponsiveDialogTitle(
                  icon: Icons.payment_outlined,
                  title:
                      'Receive Payment - A Very Long Construction Company Customer Name',
                ),
                content: const SizedBox(height: 20),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'width: $width');
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
