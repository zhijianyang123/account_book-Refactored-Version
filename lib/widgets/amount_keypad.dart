import 'package:account_new/utils/calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 4×4 amount keypad with live calculation.
///
/// Each key gives visible press feedback: it darkens and scales down while
/// held, so the user can tell exactly which key was hit.
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({
    super.key,
    required this.onKey,
    required this.onBackspace,
    this.calculatorEnabled = true,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final bool calculatorEnabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final keyColor = scheme.surfaceContainerHigh;
    final pressedColor = scheme.surfaceContainerHighest;

    Widget cell(String label, {bool isOperator = false}) {
      final enabled = !isOperator || calculatorEnabled;
      return _KeyCap(
        color: keyColor,
        pressedColor: pressedColor,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onKey(label);
              }
            : null,
        child: Text(
          label,
          style: TextStyle(
            fontSize: isOperator ? 22 : 25,
            fontWeight: isOperator ? FontWeight.w500 : FontWeight.w400,
            color: isOperator
                ? (enabled ? scheme.primary : scheme.outline)
                : scheme.onSurface,
          ),
        ),
      );
    }

    Widget row(List<Widget> children) => Row(children: children);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
      child: Column(
        children: [
          row([
            cell('7'),
            cell('8'),
            cell('9'),
            _KeyCap(
              color: keyColor,
              pressedColor: pressedColor,
              onTap: () {
                HapticFeedback.selectionClick();
                onBackspace();
              },
              child: Icon(Icons.backspace_outlined,
                  size: 22, color: scheme.onSurfaceVariant),
            ),
          ]),
          row([
            cell('4'),
            cell('5'),
            cell('6'),
            cell('+', isOperator: true),
          ]),
          row([
            cell('1'),
            cell('2'),
            cell('3'),
            cell('-', isOperator: true),
          ]),
          row([
            cell('.'),
            cell('0'),
            cell(Calculator.multiply, isOperator: true),
            cell(Calculator.divide, isOperator: true),
          ]),
        ],
      ),
    );
  }
}

/// One key cap with press-down animation (darken + scale).
class _KeyCap extends StatefulWidget {
  const _KeyCap({
    required this.color,
    required this.pressedColor,
    required this.onTap,
    required this.child,
  });

  final Color color;
  final Color pressedColor;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_KeyCap> createState() => _KeyCapState();
}

class _KeyCapState extends State<_KeyCap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed ? 0.92 : 1,
            duration: const Duration(milliseconds: 90),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              height: 50,
              decoration: BoxDecoration(
                color: _pressed ? widget.pressedColor : widget.color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}