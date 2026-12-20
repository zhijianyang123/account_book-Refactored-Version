import 'dart:async';

import 'package:account_new/db/app_database.dart';
import 'package:account_new/db/budget_dao.dart';
import 'package:account_new/db/category_dao.dart';
import 'package:account_new/db/transaction_dao.dart';
import 'package:account_new/models/budget.dart';
import 'package:account_new/models/tx_filter.dart';
import 'package:account_new/models/tx_record.dart';
import 'package:account_new/utils/constants.dart';
import 'package:account_new/utils/date_x.dart';
import 'package:account_new/utils/stats_calculator.dart';
import 'package:flutter/widgets.dart';

class StatsProvider extends ChangeNotifier with WidgetsBindingObserver {
  StatsProvider({
    TransactionDao? txDao,
    CategoryDao? categoryDao,
    BudgetDao? budgetDao,
  }) : _txDao = txDao ?? TransactionDao(AppDatabase.instance),
       _categoryDao = categoryDao ?? CategoryDao(AppDatabase.instance),
       _budgetDao = budgetDao ?? BudgetDao(AppDatabase.instance) {
    WidgetsBinding.instance.addObserver(this);
    _scheduleDailyRefresh();
  }

  final TransactionDao _txDao;
  final CategoryDao _categoryDao;
  final BudgetDao _budgetDao;

  static const String week = 'week';
  static const String month = 'month';
  static const String year = 'year';

  String _rangeType = month;
  DateTime _anchor = DateTime.now();
  String _amountType = TxType.expense;
  int _firstWeekday = 1;
  bool _loading = false;
  bool _hasData = false;

  int _incomeCents = 0;
  int _expenseCents = 0;
  List<CategoryStat> _expenseCategories = const [];
  List<CategoryStat> _incomeCategories = const [];
  List<TrendPoint> _trend = const [];
  List<Budget> _activeBudgets = const [];
  final Map<int, int> _budgetUsage = <int, int>{};
  Timer? _dailyRefreshTimer;
  int _currentMonthIncomeCents = 0;
  int _currentMonthExpenseCents = 0;

  String get rangeType => _rangeType;
  DateTime get anchor => _anchor;
  String get amountType => _amountType;
  bool get loading => _loading;

  /// Whether at least one load has completed. Used to avoid replacing the
  /// whole page with a spinner while switching periods.
  bool get hasData => _hasData;

  int get incomeCents => _incomeCents;
  int get expenseCents => _expenseCents;
  int get totalCents =>
      _amountType == TxType.expense ? _expenseCents : _incomeCents;
  List<CategoryStat> get expenseCategories => _expenseCategories;
  List<CategoryStat> get incomeCategories => _incomeCategories;
  List<TrendPoint> get trend => _trend;

  /// All budgets whose period covers today, in display order.
  ///
  /// Budgets drop out automatically once their end date passes; the daily
  /// refresh timer and app-resume reload keep this list current.
  List<Budget> get activeBudgets => _activeBudgets;

  int budgetUsageOf(Budget budget) =>
      budget.id == null ? 0 : (_budgetUsage[budget.id] ?? 0);

  int budgetRemainingOf(Budget budget) =>
      budget.amountCents - budgetUsageOf(budget);

  bool budgetOverspentOf(Budget budget) => budgetRemainingOf(budget) < 0;

  int budgetDailyAvailableOf(Budget budget) =>
      _dailyAvailable(budget, budgetRemainingOf(budget));

  // Legacy single-budget getters for the profile summary: the first active
  // total budget, preferring month, then year, then week, then custom.
  Budget? get activeBudget {
    const priority = [
      BudgetPeriod.month,
      BudgetPeriod.year,
      BudgetPeriod.week,
      BudgetPeriod.custom,
    ];
    for (final period in priority) {
      for (final budget in _activeBudgets) {
        if (budget.categoryId == null && budget.periodType == period) {
          return budget;
        }
      }
    }
    return null;
  }

  int get budgetUsedCents =>
      activeBudget == null ? 0 : budgetUsageOf(activeBudget!);
  int get budgetRemainingCents =>
      (activeBudget?.amountCents ?? 0) - budgetUsedCents;
  bool get budgetOverspent => activeBudget != null && budgetRemainingCents < 0;

  int get budgetDailyAvailableCents =>
      _dailyAvailable(activeBudget, budgetRemainingCents);

  int _dailyAvailable(Budget? budget, int remainingCents) {
    if (budget == null) return 0;
    final end = DateX.parseDate(budget.endDate);
    final remainingDays =
        end.difference(DateX.startOfDay(DateTime.now())).inDays + 1;
    if (remainingDays <= 0) return remainingCents;
    return remainingCents ~/ remainingDays;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(load());
  }

  void _scheduleDailyRefresh() {
    _dailyRefreshTimer?.cancel();
    final now = DateTime.now();
    final nextRefresh = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    _dailyRefreshTimer = Timer(nextRefresh.difference(now), () {
      unawaited(load());
      _scheduleDailyRefresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dailyRefreshTimer?.cancel();
    super.dispose();
  }

  int get currentMonthIncomeCents => _currentMonthIncomeCents;
  int get currentMonthExpenseCents => _currentMonthExpenseCents;
  int get currentMonthBalanceCents =>
      _currentMonthIncomeCents - _currentMonthExpenseCents;

  DateTime get rangeStart {
    switch (_rangeType) {
      case week:
        return DateX.startOfWeek(_anchor, firstWeekday: _firstWeekday);
      case year:
        return DateX.startOfYear(_anchor);
      default:
        return DateX.startOfMonth(_anchor);
    }
  }

  DateTime get rangeEndExclusive {
    switch (_rangeType) {
      case week:
        return rangeStart.add(const Duration(days: 7));
      case year:
        return DateX.endOfYearExclusive(_anchor);
      default:
        return DateX.endOfMonthExclusive(_anchor);
    }
  }

  String get rangeLabel {
    switch (_rangeType) {
      case week:
        final end = rangeEndExclusive.subtract(const Duration(days: 1));
        return '${DateX.toDateString(rangeStart)} ~ ${DateX.toDateString(end)}';
      case year:
        return '${_anchor.year}';
      default:
        return '${_anchor.year}-${_anchor.month.toString().padLeft(2, '0')}';
    }
  }

  List<StatsBucket> get buckets {
    final result = <StatsBucket>[];
    if (_rangeType == year) {
      for (var m = 1; m <= 12; m++) {
        result.add(
          StatsBucket(
            start: DateTime(_anchor.year, m, 1),
            endExclusive: DateTime(_anchor.year, m + 1, 1),
            label: '$m',
          ),
        );
      }
    } else {
      final end = rangeEndExclusive;
      var cursor = rangeStart;
      while (cursor.isBefore(end)) {
        final next = cursor.add(const Duration(days: 1));
        result.add(
          StatsBucket(
            start: cursor,
            endExclusive: next,
            label: '${cursor.day}',
          ),
        );
        cursor = next;
      }
    }
    return result;
  }

  Future<void> setRangeType(String type) async {
    _rangeType = type;
    await load();
  }

  Future<void> setAnchor(DateTime anchor) async {
    _anchor = anchor;
    await load();
  }

  Future<void> setAmountType(String type) async {
    if (_amountType == type) return;
    _amountType = type;
    notifyListeners();
  }

  Future<void> previous() async {
    _anchor = _shiftAnchor(-1);
    await load();
  }

  Future<void> next() async {
    _anchor = _shiftAnchor(1);
    await load();
  }

  DateTime _shiftAnchor(int delta) {
    switch (_rangeType) {
      case week:
        return _anchor.add(Duration(days: 7 * delta));
      case year:
        return DateTime(_anchor.year + delta, _anchor.month, 1);
      default:
        return DateTime(_anchor.year, _anchor.month + delta, 1);
    }
  }

  bool get isCurrentPeriod {
    final now = DateTime.now();
    return !now.isBefore(rangeStart) && now.isBefore(rangeEndExclusive);
  }

  Future<void> load({int? firstWeekday}) async {
    if (firstWeekday != null) _firstWeekday = firstWeekday;
    _loading = true;
    notifyListeners();

    final start = rangeStart;
    final end = rangeEndExclusive;
    final endInclusive = end.subtract(const Duration(days: 1));

    final transactions = await _txDao.query(
      TxFilter(
        startDate: DateX.toDateString(start),
        endDate: DateX.toDateString(endInclusive),
      ),
    );

    var income = 0;
    var expense = 0;
    final expenseTotals = <int?, int>{};
    final incomeTotals = <int?, int>{};

    for (final tx in transactions) {
      if (tx.type == TxType.expense) {
        expense += tx.amountCents;
        expenseTotals.update(
          tx.categoryId,
          (v) => v + tx.amountCents,
          ifAbsent: () => tx.amountCents,
        );
      } else {
        income += tx.amountCents;
        incomeTotals.update(
          tx.categoryId,
          (v) => v + tx.amountCents,
          ifAbsent: () => tx.amountCents,
        );
      }
    }

    _incomeCents = income;
    _expenseCents = expense;

    final categoryNames = {
      for (final c in await _categoryDao.getAll()) c.id!: c.name,
    };
    _expenseCategories = _toSortedStats(expenseTotals, categoryNames);
    _incomeCategories = _toSortedStats(incomeTotals, categoryNames);

    _trend = _buildTrend(transactions);
    await _loadBudgetUsage();
    await _loadCurrentMonth();

    _loading = false;
    _hasData = true;
    notifyListeners();
  }

  List<CategoryStat> _toSortedStats(
    Map<int?, int> totals,
    Map<int, String> names,
  ) {
    final list =
        totals.entries
            .map(
              (e) => CategoryStat(
                id: e.key,
                name: e.key == null ? '' : (names[e.key] ?? ''),
                amountCents: e.value,
              ),
            )
            .toList()
          ..sort((a, b) => b.amountCents.compareTo(a.amountCents));
    return list;
  }

  List<TrendPoint> _buildTrend(List<TxRecord> transactions) {
    final result = <TrendPoint>[];
    for (final bucket in buckets) {
      var income = 0;
      var expense = 0;
      for (final tx in transactions) {
        final date = DateX.parseDate(tx.date);
        if (date.isBefore(bucket.start) ||
            !date.isBefore(bucket.endExclusive)) {
          continue;
        }
        if (tx.type == TxType.expense) {
          expense += tx.amountCents;
        } else {
          income += tx.amountCents;
        }
      }
      result.add(
        TrendPoint(
          start: bucket.start,
          label: bucket.label,
          incomeCents: income,
          expenseCents: expense,
        ),
      );
    }
    return result;
  }

  Future<void> _loadBudgetUsage() async {
    final budgets = await _budgetDao.getAll();
    final now = DateTime.now();

    const periodOrder = [
      BudgetPeriod.month,
      BudgetPeriod.week,
      BudgetPeriod.year,
      BudgetPeriod.custom,
    ];
    int periodRank(Budget b) {
      final index = periodOrder.indexOf(b.periodType);
      return index < 0 ? periodOrder.length : index;
    }

    final active = budgets.where((b) => b.isActiveOn(now)).toList()
      ..sort((a, b) {
        // Total budgets first, then category budgets; within each group by
        // period granularity and start date.
        final categoryCompare =
            (a.categoryId != null ? 1 : 0) - (b.categoryId != null ? 1 : 0);
        if (categoryCompare != 0) return categoryCompare;
        final periodCompare = periodRank(a) - periodRank(b);
        if (periodCompare != 0) return periodCompare;
        return a.startDate.compareTo(b.startDate);
      });

    _budgetUsage.clear();
    for (final budget in active) {
      _budgetUsage[budget.id!] = await _calculateBudgetUsage(budget);
    }
    _activeBudgets = active;
  }

  Future<int> _calculateBudgetUsage(Budget budget) async {
    final start = DateX.parseDate(budget.startDate);
    final end = DateX.parseDate(budget.endDate);
    final items = await _txDao.query(
      TxFilter(
        types: const {TxType.expense},
        startDate: DateX.toDateString(start),
        endDate: DateX.toDateString(end),
        categoryIds: budget.categoryId == null
            ? const <int>{}
            : {budget.categoryId!},
      ),
    );
    return items.fold<int>(0, (sum, tx) => sum + tx.amountCents);
  }

  Future<void> _loadCurrentMonth() async {
    final start = DateX.startOfMonth(DateTime.now());
    final end = DateX.endOfMonthExclusive(start);
    final items = await _txDao.query(
      TxFilter(
        startDate: DateX.toDateString(start),
        endDate: DateX.toDateString(end.subtract(const Duration(days: 1))),
      ),
    );
    var income = 0;
    var expense = 0;
    for (final tx in items) {
      if (tx.type == TxType.expense) {
        expense += tx.amountCents;
      } else {
        income += tx.amountCents;
      }
    }
    _currentMonthIncomeCents = income;
    _currentMonthExpenseCents = expense;
  }
}
