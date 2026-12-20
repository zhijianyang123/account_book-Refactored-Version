import 'package:account_new/app.dart';
import 'package:account_new/db/app_database.dart';
import 'package:account_new/db/budget_dao.dart';
import 'package:account_new/db/category_dao.dart';
import 'package:account_new/db/saved_filter_dao.dart';
import 'package:account_new/db/settings_dao.dart';
import 'package:account_new/db/transaction_dao.dart';
import 'package:account_new/models/app_settings.dart';
import 'package:account_new/models/budget.dart';
import 'package:account_new/models/category.dart';
import 'package:account_new/models/saved_filter.dart';
import 'package:account_new/models/tx_filter.dart';
import 'package:account_new/models/tx_record.dart';
import 'package:account_new/providers/budget_provider.dart';
import 'package:account_new/providers/category_provider.dart';
import 'package:account_new/providers/saved_filter_provider.dart';
import 'package:account_new/providers/settings_provider.dart';
import 'package:account_new/providers/stats_provider.dart';
import 'package:account_new/providers/transaction_provider.dart';
import 'package:account_new/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _FakeSettingsDao extends SettingsDao {
  _FakeSettingsDao() : super(AppDatabase.instance);

  @override
  Future<Map<String, String>> raw() async => Defaults.defaultSettings;

  @override
  Future<AppSettings> load() async => AppSettings.fromMap(Defaults.defaultSettings);
}

class _FakeCategoryDao extends CategoryDao {
  _FakeCategoryDao() : super(AppDatabase.instance);

  @override
  Future<List<Category>> getAll({String? type, bool includeHidden = true}) async {
    var id = 1;
    return [
      for (final seed in Defaults.allCategories)
        Category(
          id: id++,
          name: seed.name,
          type: seed.type,
          icon: seed.icon,
          color: seed.color,
          isDefault: true,
        ),
    ];
  }
}

class _FakeTransactionDao extends TransactionDao {
  _FakeTransactionDao() : super(AppDatabase.instance);

  @override
  Future<List<TxRecord>> query(TxFilter filter,
          {bool includeDeleted = false}) async =>
      const [];

  @override
  Future<List<TxRecord>> all({bool includeDeleted = true}) async => const [];
}

class _FakeBudgetDao extends BudgetDao {
  _FakeBudgetDao() : super(AppDatabase.instance);

  @override
  Future<List<Budget>> getAll() async => const [];
}

class _FakeSavedFilterDao extends SavedFilterDao {
  _FakeSavedFilterDao() : super(AppDatabase.instance);

  @override
  Future<List<SavedFilter>> getAll() async => const [];
}

void main() {
  testWidgets('full app smoke: all three tabs render content', (tester) async {
    final settings = SettingsProvider(dao: _FakeSettingsDao());
    final categories = CategoryProvider(dao: _FakeCategoryDao());
    final transactions = TransactionProvider(dao: _FakeTransactionDao());
    final budgets = BudgetProvider(
      dao: _FakeBudgetDao(),
      txDao: _FakeTransactionDao(),
    );
    final savedFilters = SavedFilterProvider(dao: _FakeSavedFilterDao());
    final stats = StatsProvider(
      txDao: _FakeTransactionDao(),
      categoryDao: _FakeCategoryDao(),
      budgetDao: _FakeBudgetDao(),
    );

    await settings.load();
    await categories.load();
    await transactions.load();
    await budgets.load();
    await savedFilters.load();
    await stats.load(firstWeekday: settings.settings.firstWeekday);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider<CategoryProvider>.value(value: categories),
          ChangeNotifierProvider<TransactionProvider>.value(value: transactions),
          ChangeNotifierProvider<BudgetProvider>.value(value: budgets),
          ChangeNotifierProvider<SavedFilterProvider>.value(value: savedFilters),
          ChangeNotifierProvider<StatsProvider>.value(value: stats),
        ],
        child: const AccountApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Detail tab: large title + overview labels.
    expect(find.text('明细'), findsWidgets);
    expect(find.text('收入'), findsOneWidget);
    expect(find.text('支出'), findsOneWidget);
    expect(find.text('记一笔'), findsOneWidget);

    // Stats tab.
    await tester.tap(find.text('统计').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('总支出'), findsOneWidget);
    // Regression guard: the dock bar must not squeeze the body to zero height.
    expect(
      tester.getSize(find.byType(ListView).first).height,
      greaterThan(100),
    );

    // Profile tab.
    await tester.tap(find.text('我的').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('分类管理'), findsOneWidget);
    expect(find.text('预算管理'), findsOneWidget);

    stats.dispose();
  });
}