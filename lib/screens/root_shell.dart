import 'package:account_new/l10n/app_localizations.dart';
import 'package:account_new/models/tx_filter.dart';
import 'package:account_new/providers/transaction_provider.dart';
import 'package:account_new/screens/detail/detail_screen.dart';
import 'package:account_new/screens/detail/transaction_edit_screen.dart';
import 'package:account_new/screens/profile/profile_screen.dart';
import 'package:account_new/screens/stats/stats_screen.dart';
import 'package:account_new/widgets/ios_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

/// Hosts the three primary tabs and the "记一笔" floating button.
///
/// The dock tab bar overlays the content (sleepy "dock" semantics): pages draw
/// to the screen bottom and reserve [DockSpec.extent] of extra scroll padding
/// so nothing is permanently hidden behind the capsule.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => RootShellState();
}

class RootShellState extends State<RootShell> {
  int _index = 0;

  void selectTab(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  /// Switches to the 明细 tab and filters it by [categoryId].
  void openCategoryInDetail(int? categoryId) {
    final tx = context.read<TransactionProvider>();
    setState(() => _index = 0);
    tx.setFilter(
      TxFilter(categoryIds: categoryId == null ? const <int>{} : {categoryId}),
    );
  }

  Future<void> openAddEntry() async {
    await Navigator.of(context).push(
      appRoute<void>(
        const TransactionEditScreen(),
        fullscreenDialog: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final selecting = context.select<TransactionProvider, bool>(
      (provider) => provider.selectionActive,
    );
    final showFab = _index == 0 && !selecting;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _index,
              children: const [DetailScreen(), StatsScreen(), ProfileScreen()],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: RepaintBoundary(
              child: _DockNavigationBar(
                selectedIndex: _index,
                onSelected: selectTab,
                labels: [t.t('tab_detail'), t.t('tab_stats'), t.t('tab_profile')],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: DockSpec.extent(context)),
        child: IgnorePointer(
          ignoring: !showFab,
          child: AnimatedOpacity(
            opacity: showFab ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: AnimatedScale(
              scale: showFab ? 1 : 0.8,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: FloatingActionButton.extended(
                onPressed: openAddEntry,
                icon: const Icon(Icons.add_rounded),
                label: Text(t.t('add_entry')),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact floating capsule tab bar (sleepy "dock" style, classic variant).
///
/// Semi-solid surfaceContainer capsule with a soft shadow — no blur / liquid
/// glass. A secondaryContainer thumb slides between seats with a spring-like
/// curve; the selected seat's icon and label tint to onSecondaryContainer.
class _DockNavigationBar extends StatelessWidget {
  const _DockNavigationBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.labels,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<String> labels;

  static const _icons = <IconData>[
    Icons.receipt_long_rounded,
    Icons.pie_chart_rounded,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = labels.length;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: DockSpec.bottomFloat),
      child: Padding(
        padding: const EdgeInsets.only(bottom: DockSpec.bottomFloat),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: DockSpec.horizontalMargin),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              final seat = (totalWidth -
                      DockSpec.innerPad * 2 -
                      DockSpec.itemGap * (count - 1)) /
                  count;
              return Container(
                width: totalWidth,
                height: DockSpec.capsuleHeight,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer.withValues(alpha: 0.86),
                  borderRadius:
                      BorderRadius.circular(DockSpec.capsuleHeight / 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      left: DockSpec.innerPad +
                          selectedIndex * (seat + DockSpec.itemGap),
                      top: 7,
                      width: seat,
                      height: 56,
                      child: Container(
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: DockSpec.innerPad),
                        for (var index = 0; index < count; index++) ...[
                          if (index > 0)
                            const SizedBox(width: DockSpec.itemGap),
                          Expanded(child: _seatWidget(context, index, scheme)),
                        ],
                        const SizedBox(width: DockSpec.innerPad),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _seatWidget(BuildContext context, int index, ColorScheme scheme) {
    final selected = selectedIndex == index;
    final color =
        selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: labels[index],
      child: SizedBox(
        height: DockSpec.capsuleHeight,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => onSelected(index),
          child: ExcludeSemantics(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: const Duration(milliseconds: 200),
                  builder: (context, value, _) => Icon(
                    _icons[index],
                    size: 24,
                    color: value ?? color,
                  ),
                ),
                const SizedBox(height: 2),
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: const Duration(milliseconds: 200),
                  builder: (context, value, _) => Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 16 / 11,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w500,
                      color: value ?? color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}