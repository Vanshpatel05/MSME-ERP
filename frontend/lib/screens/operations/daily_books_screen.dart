import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/daily_book_model.dart';
import '../../providers/branch_provider.dart';
import '../../providers/operations_provider.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/responsive_scaffold.dart';
import '../../widgets/currency_text.dart';

class DailyBooksScreen extends StatefulWidget {
  const DailyBooksScreen({super.key});

  @override
  State<DailyBooksScreen> createState() => _DailyBooksScreenState();
}

class _DailyBooksScreenState extends State<DailyBooksScreen> {
  DateTime? _filterDate;
  String? _lastBranchId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _filterDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final branchId = context.read<BranchProvider>().selectedBranchId;
    await context.read<OperationsProvider>().loadDailyBooks(
          branchId: branchId != null && branchId != 'all' ? branchId : null,
        );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }

  bool _isToday(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    return _isSameDay(date, now);
  }

  List<DailyBookModel> _getDisplayBooks(
    List<DailyBookModel> rawBooks,
    String? currentBranchId,
  ) {
    if (currentBranchId != null &&
        currentBranchId.isNotEmpty &&
        currentBranchId != 'all') {
      return rawBooks;
    }

    final Map<String, List<DailyBookModel>> grouped = {};
    for (final b in rawBooks) {
      final local = b.date.toLocal();
      final key =
          '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => []).add(b);
    }

    final list = grouped.entries.map((e) {
      final parts = e.key.split('-');
      final dayDate = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      return DailyBookModel.aggregate(e.value, dayDate);
    }).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  void _onDateSelected(DateTime date) {
    final localDate = date.toLocal();
    final cleanDate = DateTime(localDate.year, localDate.month, localDate.day);
    setState(() {
      _filterDate = cleanDate;
    });
  }

  void _goToPreviousDay() {
    final current = (_filterDate ?? DateTime.now()).toLocal();
    final prev = DateTime(current.year, current.month, current.day - 1);
    _onDateSelected(prev);
  }

  void _goToNextDay() {
    final current = (_filterDate ?? DateTime.now()).toLocal();
    final next = DateTime(current.year, current.month, current.day + 1);
    _onDateSelected(next);
  }

  void _resetToToday() {
    _onDateSelected(DateTime.now());
  }

  Future<void> _pickFilterDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _filterDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) {
      _onDateSelected(picked);
    }
  }

  Widget _buildDateToolbar(BuildContext context) {
    final activeDate = _filterDate ?? DateTime.now();
    final isToday = _isToday(activeDate);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 600;

          final prevButton = IconButton(
            icon: const Icon(Icons.chevron_left),
            iconSize: 22,
            tooltip: 'Previous Day',
            splashRadius: 20,
            color: AppColors.textPrimary,
            onPressed: _goToPreviousDay,
          );

          final nextButton = IconButton(
            icon: const Icon(Icons.chevron_right),
            iconSize: 22,
            tooltip: 'Next Day',
            splashRadius: 20,
            color: AppColors.textPrimary,
            onPressed: _goToNextDay,
          );

          final dateDisplay = isNarrow
              ? Formatters.formatDate(activeDate)
              : DateFormat('EEE, dd MMM yyyy').format(activeDate);

          final datePickerBtn = InkWell(
            onTap: _pickFilterDate,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    dateDisplay,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 16,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ),
          );

          final todayBtn = isToday
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'Today',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                )
              : OutlinedButton(
                  onPressed: _resetToToday,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: const BorderSide(color: AppColors.primary),
                  ),
                  child: const Text(
                    'Today',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                );

          if (isNarrow) {
            return Row(
              children: [
                prevButton,
                Expanded(
                  child: Center(child: datePickerBtn),
                ),
                nextButton,
                const SizedBox(width: 6),
                todayBtn,
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  prevButton,
                  const SizedBox(width: 4),
                  datePickerBtn,
                  const SizedBox(width: 4),
                  nextButton,
                  const SizedBox(width: 10),
                  todayBtn,
                ],
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                tooltip: 'Refresh Data',
                splashRadius: 20,
                color: AppColors.textSecondary,
                onPressed: _loadData,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(List<DailyBookModel> books) {
    final activeDate = _filterDate ?? DateTime.now();
    final isToday = _isToday(activeDate);

    String? actionLabel;
    VoidCallback? onAction;

    if (!isToday) {
      actionLabel = 'View Today';
      onAction = _resetToToday;
    } else if (books.isNotEmpty) {
      actionLabel = 'View Latest (${Formatters.formatDate(books.first.date)})';
      onAction = () => _onDateSelected(books.first.date);
    }

    return EmptyStateWidget(
      icon: Icons.menu_book_outlined,
      title: 'No Daily Book for Selected Date',
      subtitle:
          'No transactions recorded for ${Formatters.formatDate(activeDate)}. Select another date or record a sale/payment.',
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ops = context.watch<OperationsProvider>();
    final branchProvider = context.watch<BranchProvider>();
    final books = ops.dailyBooks;

    final currentBranchId = branchProvider.selectedBranchId;
    if (_lastBranchId != currentBranchId) {
      _lastBranchId = currentBranchId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadData();
      });
    }

    final displayBooks = _getDisplayBooks(books, currentBranchId);

    final targetDate = _filterDate ??
        DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        );

    DailyBookModel? currentBook;
    if (displayBooks.isNotEmpty) {
      try {
        currentBook =
            displayBooks.firstWhere((b) => _isSameDay(b.date, targetDate));
      } catch (_) {
        currentBook = null;
      }
    }

    return ResponsiveScaffold(
      title: 'Daily Book',
      currentRoute: '/daily-books',
      body: Column(
        children: [
          _buildDateToolbar(context),
          Expanded(
            child: Builder(
              builder: (context) {
                if (ops.isLoading && displayBooks.isEmpty) {
                  return const LoadingIndicator(message: 'Loading daily book...');
                }

                if (ops.errorMessage != null) {
                  return ErrorStateWidget(
                    message: ops.errorMessage!,
                    onRetry: _loadData,
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isDesktop = constraints.maxWidth >= 900;

                    if (!isDesktop) {
                      if (currentBook == null) {
                        return RefreshIndicator(
                          onRefresh: () async => _loadData(),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height: 420,
                                child: _buildEmptyState(displayBooks),
                              ),
                            ],
                          ),
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () async => _loadData(),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: _buildDailyBookContent(
                            currentBook,
                            branchProvider,
                          ),
                        ),
                      );
                    }

                    // Desktop split-pane layout
                    return Row(
                      children: [
                        // Left panel: Date list for quick selection
                        Container(
                          width: 280,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              right: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Recorded Dates',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '${displayBooks.length}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 1),
                              Expanded(
                                child: displayBooks.isEmpty
                                    ? const Center(
                                        child: Text(
                                          'No dates recorded',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      )
                                    : RefreshIndicator(
                                        onRefresh: () async => _loadData(),
                                        child: ListView.separated(
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          itemCount: displayBooks.length,
                                          separatorBuilder: (_, __) =>
                                              const Divider(height: 1),
                                          itemBuilder: (context, i) {
                                            final book = displayBooks[i];
                                            final isSelected =
                                                _isSameDay(book.date, targetDate);

                                            return ListTile(
                                              selected: isSelected,
                                              selectedTileColor:
                                                  AppColors.primary
                                                      .withValues(alpha: 0.06),
                                              title: Text(
                                                Formatters.formatDate(book.date),
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: isSelected
                                                      ? AppColors.primary
                                                      : AppColors.textPrimary,
                                                ),
                                              ),
                                              subtitle: CurrencyText(
                                                Formatters.currency(
                                                  book.closingBalance,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: book.closingBalance >= 0
                                                      ? AppColors.success
                                                      : AppColors.danger,
                                                ),
                                              ),
                                              onTap: () =>
                                                  _onDateSelected(book.date),
                                            );
                                          },
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),

                        // Right panel: Daily book detailed view or Empty state
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: () async => _loadData(),
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(28),
                              child: Center(
                                child: Container(
                                  constraints:
                                      const BoxConstraints(maxWidth: 780),
                                  child: currentBook != null
                                      ? _buildDailyBookContent(
                                          currentBook,
                                          branchProvider,
                                        )
                                      : _buildEmptyState(displayBooks),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyBookContent(
    DailyBookModel book,
    BranchProvider branchProvider,
  ) {
    final isAllBranches = book.branchId == 'all' ||
        branchProvider.selectedBranchId == null ||
        branchProvider.selectedBranchId == 'all';
    final branchName = isAllBranches
        ? 'All Branches'
        : (book.branch?.name ?? branchProvider.getBranchName(book.branchId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Heading Date & Branch Selected
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Formatters.formatDate(book.date),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(
                  Icons.storefront,
                  size: 15,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  branchName,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Closing Cash in Drawer Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: book.closingBalance >= 0
                  ? AppColors.success.withValues(alpha: 0.4)
                  : AppColors.danger.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CLOSING CASH IN DRAWER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2),
                    Text(
                      'End of day physical drawer balance',
                      style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CurrencyText(
                Formatters.currency(book.closingBalance),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: book.closingBalance >= 0
                      ? AppColors.success
                      : AppColors.danger,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Metrics Grid (Opening Balance, Cash Sales, Credit Sales, UPI Sales, Customer Payments Received, Expense)
        const Text(
          'Daily Activity Breakdown',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        LayoutBuilder(
          builder: (context, constraints) {
            final colCount = constraints.maxWidth >= 650 ? 2 : 1;
            return GridView.count(
              crossAxisCount: colCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 3.2,
              children: [
                _metricCard(
                  'Opening Balance',
                  book.openingBalance,
                  Icons.account_balance_wallet_outlined,
                  AppColors.primary,
                ),
                _metricCard(
                  'Cash Sales',
                  book.effectiveCashSales,
                  Icons.money,
                  AppColors.success,
                  onTap: () => context.go('/sales'),
                ),
                _metricCard(
                  'Credit Sales',
                  book.effectiveCreditSales,
                  Icons.credit_card,
                  const Color(0xFFD97706),
                  onTap: () => context.go('/sales'),
                ),
                _metricCard(
                  'UPI Sales / Collections',
                  book.effectiveUpiSales,
                  Icons.qr_code,
                  const Color(0xFF6D28D9),
                  onTap: () => context.go('/sales'),
                ),
                _metricCard(
                  'Customer Payments Received',
                  book.customerPayments,
                  Icons.payments,
                  const Color(0xFF0284C7),
                  onTap: () => context.go('/customer-ledger'),
                ),
                _metricCard(
                  'Expense',
                  book.expenses,
                  Icons.outbox,
                  AppColors.danger,
                  onTap: () => context.go('/expenses'),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        // Calculation Summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Calculation Summary',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Opening Balance (+)'),
                  CurrencyText(
                    Formatters.currency(book.openingBalance),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Collections (+)'),
                  CurrencyText(
                    Formatters.currency(book.totalCollections),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Expenses (-)'),
                  CurrencyText(
                    Formatters.currency(book.expenses),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
              if (book.totalRefunds > 0) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Refunds (-)'),
                    CurrencyText(
                      Formatters.currency(book.totalRefunds),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Closing Drawer Balance',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  CurrencyText(
                    Formatters.currency(book.closingBalance),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: book.closingBalance >= 0
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricCard(
    String title,
    double amount,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: color.withValues(alpha: 0.1),
                  child: Icon(icon, color: color, size: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      CurrencyText(
                        Formatters.currency(amount),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: AppColors.textMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
