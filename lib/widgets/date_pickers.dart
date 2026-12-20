import 'package:account_new/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Flat horizontal-swipe year / month / day date picker (no calendar, no 3D drum).
Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initial,
  DateTime? firstDate,
  DateTime? lastDate,
}) {
  final first = firstDate ?? DateTime(_firstYear, 1, 1);
  final last = lastDate ?? DateTime(_lastYear, 12, 31);
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FlatDatePickerSheet(
      initial: initial,
      firstDate: first,
      lastDate: last,
    ),
  );
}

/// Flat month picker: year switcher + a 4×3 grid of months.
Future<DateTime?> showAppMonthPicker(
  BuildContext context, {
  required DateTime initial,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _MonthPickerDialog(initial: initial),
  );
}

const int _firstYear = 2000;
const int _lastYear = 2100;

const List<String> _monthEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

class _FlatDatePickerSheet extends StatefulWidget {
  const _FlatDatePickerSheet({
    required this.initial,
    required this.firstDate,
    required this.lastDate,
  });

  final DateTime initial;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_FlatDatePickerSheet> createState() => _FlatDatePickerSheetState();
}

class _FlatDatePickerSheetState extends State<_FlatDatePickerSheet> {
  late int _year;
  late int _month;
  late int _day;

  late final ScrollController _yearCtrl;
  late final ScrollController _monthCtrl;
  late final ScrollController _dayCtrl;

  static const double _yearItemExtent = 76;
  static const double _monthItemExtent = 64;
  static const double _dayItemExtent = 52;

  int get _minYear => widget.firstDate.year;
  int get _maxYear => widget.lastDate.year;
  int get _daysInMonth => DateUtils.getDaysInMonth(_year, _month);

  @override
  void initState() {
    super.initState();
    final clamped = _clampDate(widget.initial);
    _year = clamped.year;
    _month = clamped.month;
    _day = clamped.day;

    _yearCtrl = ScrollController();
    _monthCtrl = ScrollController();
    _dayCtrl = ScrollController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToSelected(_yearCtrl, _year - _minYear, _yearItemExtent, animate: false);
      _scrollToSelected(_monthCtrl, _month - 1, _monthItemExtent, animate: false);
      _scrollToSelected(_dayCtrl, _day - 1, _dayItemExtent, animate: false);
    });
  }

  @override
  void dispose() {
    _yearCtrl.dispose();
    _monthCtrl.dispose();
    _dayCtrl.dispose();
    super.dispose();
  }

  DateTime _clampDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final first = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      widget.firstDate.day,
    );
    final last = DateTime(
      widget.lastDate.year,
      widget.lastDate.month,
      widget.lastDate.day,
    );
    if (normalized.isBefore(first)) return first;
    if (normalized.isAfter(last)) return last;
    return normalized;
  }

  void _scrollToSelected(
    ScrollController controller,
    int index,
    double itemExtent, {
    bool animate = true,
  }) {
    if (!controller.hasClients) return;
    final viewport = controller.position.viewportDimension;
    final target = (index * itemExtent - (viewport - itemExtent) / 2)
        .clamp(0.0, controller.position.maxScrollExtent);
    if (animate) {
      controller.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      controller.jumpTo(target);
    }
  }

  void _selectYear(int year) {
    if (year == _year) return;
    HapticFeedback.selectionClick();
    setState(() {
      _year = year;
      final maxDay = _daysInMonth;
      if (_day > maxDay) _day = maxDay;
      final clamped = _clampDate(DateTime(_year, _month, _day));
      _year = clamped.year;
      _month = clamped.month;
      _day = clamped.day;
    });
    _scrollToSelected(_yearCtrl, _year - _minYear, _yearItemExtent);
  }

  void _selectMonth(int month) {
    if (month == _month) return;
    HapticFeedback.selectionClick();
    setState(() {
      _month = month;
      final maxDay = _daysInMonth;
      if (_day > maxDay) _day = maxDay;
      final clamped = _clampDate(DateTime(_year, _month, _day));
      _year = clamped.year;
      _month = clamped.month;
      _day = clamped.day;
    });
    _scrollToSelected(_monthCtrl, _month - 1, _monthItemExtent);
  }

  void _selectDay(int day) {
    if (day == _day) return;
    HapticFeedback.selectionClick();
    setState(() {
      final clamped = _clampDate(DateTime(_year, _month, day));
      _year = clamped.year;
      _month = clamped.month;
      _day = clamped.day;
    });
    _scrollToSelected(_dayCtrl, _day - 1, _dayItemExtent);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isEn = t.languageCode == 'en';
    final yearCount = _maxYear - _minYear + 1;
    final dayCount = _daysInMonth;
    final preview = isEn
        ? '${_monthEn[_month - 1]} $_day, $_year'
        : '$_year年${_month.toString().padLeft(2, '0')}月${_day.toString().padLeft(2, '0')}日';

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(t.t('common_cancel')),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      preview,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context)
                      .pop(DateTime(_year, _month, _day)),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  child: Text(t.t('common_confirm')),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StripSection(
              label: isEn ? 'Year' : '年',
              controller: _yearCtrl,
              itemCount: yearCount,
              itemExtent: _yearItemExtent,
              selectedIndex: _year - _minYear,
              labelBuilder: (i) => '${_minYear + i}',
              onSelect: (i) => _selectYear(_minYear + i),
            ),
            const SizedBox(height: 14),
            _StripSection(
              label: isEn ? 'Month' : '月',
              controller: _monthCtrl,
              itemCount: 12,
              itemExtent: _monthItemExtent,
              selectedIndex: _month - 1,
              labelBuilder: (i) => isEn ? _monthEn[i] : '${i + 1}月',
              onSelect: (i) => _selectMonth(i + 1),
            ),
            const SizedBox(height: 14),
            _StripSection(
              label: isEn ? 'Day' : '日',
              controller: _dayCtrl,
              itemCount: dayCount,
              itemExtent: _dayItemExtent,
              selectedIndex: _day - 1,
              labelBuilder: (i) => isEn ? '${i + 1}' : '${i + 1}日',
              onSelect: (i) => _selectDay(i + 1),
            ),
          ],
        ),
      ),
    );
  }
}

class _StripSection extends StatelessWidget {
  const _StripSection({
    required this.label,
    required this.controller,
    required this.itemCount,
    required this.itemExtent,
    required this.selectedIndex,
    required this.labelBuilder,
    required this.onSelect,
  });

  final String label;
  final ScrollController controller;
  final int itemCount;
  final double itemExtent;
  final int selectedIndex;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.builder(
            controller: controller,
            scrollDirection: Axis.horizontal,
            itemExtent: itemExtent,
            itemCount: itemCount,
            itemBuilder: (context, index) {
              final selected = index == selectedIndex;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Material(
                  color: selected
                      ? scheme.primary
                      : scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelect(index),
                    child: Center(
                      child: Text(
                        labelBuilder(index),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                          color: selected
                              ? scheme.onPrimary
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({required this.initial});

  final DateTime initial;

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year = widget.initial.year.clamp(_firstYear, _lastYear);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final isEn = t.languageCode == 'en';

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: _year > _firstYear
                      ? () => setState(() => _year--)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded, size: 20),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '$_year',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _year < _lastYear
                      ? () => setState(() => _year++)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.5,
              children: [
                for (var month = 1; month <= 12; month++)
                  _monthCell(
                    context,
                    label: isEn ? _monthEn[month - 1] : '$month月',
                    selected: _year == widget.initial.year &&
                        month == widget.initial.month,
                    onTap: () => Navigator.of(context)
                        .pop(DateTime(_year, month, 1)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.t('common_cancel')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthCell(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
