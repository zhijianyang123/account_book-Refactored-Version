import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// iOS-style route: slides in from the right and supports edge-swipe back.
Route<T> appRoute<T>(Widget page, {bool fullscreenDialog = false}) {
  return CupertinoPageRoute<T>(
    builder: (_) => page,
    fullscreenDialog: fullscreenDialog,
  );
}

/// Bouncing scroll physics on every platform, without the Android glow.
class IOSScrollBehavior extends MaterialScrollBehavior {
  const IOSScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: RangeMaintainingScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Geometry of the floating dock tab bar (sleepy NavDockSpec).
///
/// The dock overlays the content; scrollables reserve [extent] of extra
/// bottom padding so the last item can scroll clear of it.
class DockSpec {
  DockSpec._();

  static const double horizontalMargin = 16;
  static const double bottomFloat = 12;
  static const double capsuleHeight = 70;
  static const double itemGap = 4;
  static const double innerPad = 8;

  /// Total vertical space the dock occupies, including the gesture inset.
  static double extent(BuildContext context) =>
      capsuleHeight +
      bottomFloat +
      MediaQuery.paddingOf(context).bottom.clamp(bottomFloat, double.infinity);
}

/// Subpage top bar: solid surface, centered 22pt title, M3 back arrow.
class GlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GlassAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.actions,
    this.showBack = true,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canPop = ModalRoute.of(context)?.canPop ?? false;

    Widget? leadingWidget = leading;
    if (leadingWidget == null && showBack && canPop) {
      leadingWidget = IconButton(
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back_rounded),
      );
    }

    return Material(
      color: scheme.surface,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: kToolbarHeight,
          child: NavigationToolbar(
            leading: leadingWidget,
            middle: titleWidget ??
                (title == null
                    ? null
                    : Text(
                        title!,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurface,
                        ),
                      )),
            trailing: actions == null
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: actions!),
            centerMiddle: true,
            middleSpacing: 8,
          ),
        ),
      ),
    );
  }
}

/// 32pt left-aligned large title for top-level pages (M3 headlineLarge).
class IOSLargeTitle extends StatelessWidget {
  const IOSLargeTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final title = Text(
      text,
      style: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: trailing == null
          ? Align(alignment: Alignment.centerLeft, child: title)
          : Row(
              children: [
                Expanded(child: title),
                trailing!,
              ],
            ),
    );
  }
}

/// Floating top panel matching the bottom dock style (soft shadow, rounded
/// surfaceContainer) so scrollable content glides underneath without a hard cut.
class FloatingTopPanel extends StatelessWidget {
  const FloatingTopPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0),
    this.borderRadius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: margin,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: scheme.surfaceContainer.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Section header above a grouped card (sleepy sectionHead: 15pt medium).
class IOSSectionHeader extends StatelessWidget {
  const IOSSectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 22, 16, 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Sliding segmented control with M3 container colors (sleepy switcher look).
class IOSSegmented<T extends Object> extends StatelessWidget {
  const IOSSegmented({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.selectedColor,
  });

  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CupertinoSlidingSegmentedControl<T>(
      groupValue: value,
      backgroundColor: scheme.surfaceContainerHigh,
      thumbColor: scheme.secondaryContainer,
      onValueChanged: (next) {
        if (next == null || next == value) return;
        HapticFeedback.selectionClick();
        onChanged(next);
      },
      children: {
        for (final entry in items.entries)
          entry.key: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Text(
              entry.value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: entry.key == value
                    ? FontWeight.w600
                    : FontWeight.w500,
                color: entry.key == value
                    ? (selectedColor ?? scheme.onSecondaryContainer)
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
      },
    );
  }
}