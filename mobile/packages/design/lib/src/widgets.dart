import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'theme.dart';

extension BrandText on BuildContext {
  TextTheme get text => Theme.of(this).textTheme;
  String money(int halalas) => Fmt.money(halalas, arabic: isArabic);
}

/// Phone numbers, order numbers and codes stay left-to-right.
class Ltr extends StatelessWidget {
  const Ltr(this.value, {this.style, super.key});
  final String value;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) =>
      Text(value, textDirection: TextDirection.ltr, style: style);
}

/// A white rounded card.
class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.color = Brand.white,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.selected = false,
    super.key,
  });
  final Widget child;
  final Color color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final bool selected;
  @override
  Widget build(BuildContext context) => Pressable(
    enabled: onTap != null,
    child: Material(
      color: selected ? Brand.soft : color,
      elevation: color == Brand.white ? 2 : 0,
      shadowColor: Brand.navy.withValues(alpha: 0.18),
      animationDuration: const Duration(milliseconds: 220),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: selected
            ? const BorderSide(color: Brand.blue, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// A one-of-many choice, announced as such.
class ChoicePanel extends StatelessWidget {
  const ChoicePanel({
    required this.selected,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: Panel(
      selected: selected,
      onTap: onTap,
      padding: padding,
      child: child,
    ),
  );
}

class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    this.color = Brand.lime,
    this.textColor = Brand.navy,
    super.key,
  });
  final String label;
  final Color color;
  final Color textColor;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Text(
        label,
        style: context.text.labelMedium?.copyWith(color: textColor),
      ),
    ),
  );
}

/// A label and a value on one line.
class ValueRow extends StatelessWidget {
  const ValueRow(this.label, this.value, {this.strong = false, super.key});
  final String label;
  final String value;
  final bool strong;
  @override
  Widget build(BuildContext context) {
    final style = strong ? context.text.titleMedium : context.text.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(flex: 3, child: Text(label, style: style)),
          const SizedBox(width: 12),
          Flexible(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: style?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Open questions and sheets. A button waiting for one shows no spinner.
final _questions = ValueNotifier(0);

Future<T?> _question<T>(Future<T?> Function() show) {
  _questions.value++;
  return show().whenComplete(() => _questions.value--);
}

/// Shows a spinner while its action runs and cannot be pressed twice.
/// Failures appear as a translated message.
class ActionButton extends StatefulWidget {
  const ActionButton({
    required this.label,
    required this.onPressed,
    this.outlined = false,
    this.danger = false,
    this.icon,
    super.key,
  });
  final String label;
  final FutureOr<void> Function()? onPressed;
  final bool outlined;
  final bool danger;
  final IconData? icon;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } on Object catch (error) {
      if (mounted) {
        showMessage(context, errorText(context.tr, errorCode(error)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final press = widget.onPressed == null || _busy ? null : _run;
    final child = _busy
        ? ValueListenableBuilder(
            valueListenable: _questions,
            builder: (context, open, _) => SizedBox.square(
              dimension: 24,
              child: open > 0
                  ? null
                  : CircularProgressIndicator(
                      strokeWidth: 3,
                      semanticsLabel: context.tr.loading,
                    ),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
            ],
          );
    if (widget.outlined) {
      return OutlinedButton(
        onPressed: press,
        style: widget.danger
            ? OutlinedButton.styleFrom(
                foregroundColor: Brand.error,
                side: const BorderSide(color: Brand.error, width: 1.5),
              )
            : null,
        child: child,
      );
    }
    return FilledButton(onPressed: press, child: child);
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String confirm,
  required String cancel,
  String? message,
}) async =>
    await _question(
      () => showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: message == null ? null : Text(message),
          actionsOverflowButtonSpacing: 8,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(cancel),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Brand.error),
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirm),
            ),
          ],
        ),
      ),
    ) ??
    false;

/// Asks for a short text. Returns null when dismissed or left empty.
Future<String?> askForText(
  BuildContext context, {
  required String title,
  required String hint,
  required String action,
  int maxLength = 500,
}) => _question(
  () => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Brand.page,
    builder: (_) => _TextSheet(title, hint, action, maxLength),
  ),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet(this.title, this.hint, this.action, this.maxLength);
  final String title;
  final String hint;
  final String action;
  final int maxLength;
  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  final _controller = TextEditingController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Text(widget.title, style: context.text.headlineSmall),
          Text(widget.hint, style: context.text.bodySmall),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: widget.maxLength,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              semanticCounterText: '',
              label: Text(widget.title),
              alignLabelWithHint: true,
            ),
          ),
          FilledButton(
            onPressed: _controller.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, _controller.text.trim()),
            child: Text(widget.action),
          ),
        ],
      ),
    ),
  );
}

/// Scrolling content with the main actions fixed at the bottom.
class PageBody extends StatefulWidget {
  const PageBody({
    required this.children,
    this.actions = const [],
    this.onRefresh,
    super.key,
  });
  final List<Widget> children;
  final List<Widget> actions;
  final Future<void> Function()? onRefresh;
  @override
  State<PageBody> createState() => _PageBodyState();
}

class _PageBodyState extends State<PageBody> {
  /// Set once the first screenful has arrived, so scrolling back stays still.
  bool _entered = false;

  @override
  Widget build(BuildContext context) {
    final children = widget.children;
    final actions = widget.actions;
    final onRefresh = widget.onRefresh;
    final first = children.length < 7 ? children.length : 7;
    final list = ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) => Entrance(
        // Keeps state with its child, without answering to the child's key.
        key: switch (children[i].key) {
          final key? => ValueKey<Key>(key),
          null => null,
        },
        order: i < first ? i : 0,
        enabled: !_entered && i < first,
        onDone: i == first - 1 ? () => _entered = true : null,
        child: children[i],
      ),
    );
    return Column(
      children: [
        Expanded(
          child: onRefresh == null
              ? list
              : RefreshIndicator(onRefresh: onRefresh, child: list),
        ),
        if (actions.isNotEmpty)
          SafeArea(
            top: false,
            child: ConstrainedBox(
              // Very large text must not push the content off the screen.
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: actions,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Loading, error and data for anything asynchronous. Data already on screen
/// stays there while it is refreshed or when a refresh fails.
class Loaded<T> extends StatelessWidget {
  const Loaded({
    required this.value,
    required this.data,
    required this.retry,
    super.key,
  });
  final AsyncValue<T> value;
  final Widget Function(T value) data;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return data(value.value as T);
    if (value.error == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: CircularProgressIndicator(semanticsLabel: context.tr.loading),
        ),
      );
    }
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          spacing: 16,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: Brand.muted),
            Text(
              errorText(context.tr, errorCode(value.error!)),
              textAlign: TextAlign.center,
              style: context.text.bodyLarge,
            ),
            OutlinedButton(onPressed: retry, child: Text(context.tr.retry)),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({required this.message, this.icon, this.action, super.key});
  final String message;
  final IconData? icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Entrance(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
      child: Column(
        spacing: 16,
        children: [
          if (icon != null)
            CircleAvatar(
              radius: 40,
              backgroundColor: Brand.soft,
              child: Icon(icon, size: 38, color: Brand.blue),
            ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.text.bodyLarge,
          ),
          ?action,
        ],
      ),
    ),
  );
}

/// Buttons for a few, or tap the number to type many.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.name,
    required this.value,
    required this.onChanged,
    super.key,
  });
  final String name;
  final int value;
  final ValueChanged<int> onChanged;

  Future<void> _type(BuildContext context) async {
    final typed = await showDialog<int>(
      context: context,
      builder: (_) => _QuantityDialog(name: name, value: value),
    );
    if (typed != null) onChanged(typed);
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton.outlined(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        tooltip: context.tr.decrease(name),
        onPressed: value == 0 ? null : () => onChanged(value - 1),
        icon: const Icon(Icons.remove_rounded),
      ),
      Tooltip(
        message: context.tr.typeQuantity(name),
        child: InkWell(
          onTap: () => _type(context),
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, t) => ScaleTransition(
                  scale: t,
                  child: FadeTransition(opacity: t, child: child),
                ),
                child: Text(
                  '$value',
                  key: ValueKey(value),
                  style: context.text.titleMedium,
                ),
              ),
            ),
          ),
        ),
      ),
      IconButton.filled(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        tooltip: context.tr.increase(name),
        onPressed: () => onChanged(value + 1),
        icon: const Icon(Icons.add_rounded),
      ),
    ],
  );
}

class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.name, required this.value});
  final String name;
  final int value;
  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  late final _text = TextEditingController(
    text: widget.value == 0 ? '' : '${widget.value}',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() =>
      Navigator.pop(context, int.tryParse(digitsOnly(_text.text)) ?? 0);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.name),
    content: TextField(
      controller: _text,
      autofocus: true,
      maxLength: 4,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      onSubmitted: (_) => _done(),
      decoration: InputDecoration(
        labelText: context.tr.quantity,
        counterText: '',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr.notNow),
      ),
      FilledButton(
        // The theme stretches buttons, which a dialog cannot do.
        style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
        onPressed: _done,
        child: Text(context.tr.done),
      ),
    ],
  );
}
