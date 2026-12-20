import 'package:flutter/material.dart';

/// Flat inset-grouped card.
///
/// Keeps the original API so existing call sites stay unchanged; the iOS
/// redesign removed the pointer-following light effect.
class LightFollowCard extends StatelessWidget {
  const LightFollowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderRadius = 20,
    this.highlightColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final double borderRadius;
  final Color? highlightColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: color ?? scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Standard iOS-style modal bottom sheet (slide-up, 13pt top corners).
Future<T?> showImmersiveSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    builder: builder,
  );
}

/// M3 alert dialog (sleepy style): 28pt corners, text + filled actions,
/// red filled button for destructive confirmations.
Future<bool?> showImmersiveConfirm({
  required BuildContext context,
  required String title,
  required String message,
  required String cancelLabel,
  required String confirmLabel,
  bool destructive = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
}

/// Short transient message.
///
/// Plain messages disappear quickly; messages with an action (e.g. undo)
/// stay for four seconds so the user has time to react.
void showBriefSnack(
  BuildContext context,
  String message, {
  SnackBarAction? action,
  Color? backgroundColor,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final duration =
      action == null ? const Duration(milliseconds: 1400) : const Duration(seconds: 4);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        content: Text(message),
        action: action,
        backgroundColor: backgroundColor,
      ),
    );
}