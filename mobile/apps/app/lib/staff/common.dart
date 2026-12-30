import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Who may open each area. The same table as the website's `staff-pages.ts`;
/// the backend enforces it.
abstract final class Access {
  static bool desk(StaffRole r) =>
      r == StaffRole.owner ||
      r == StaffRole.branchManager ||
      r == StaffRole.dispatcher;
  static bool floor(StaffRole r) =>
      r == StaffRole.owner ||
      r == StaffRole.branchManager ||
      r == StaffRole.laundryStaff;
  static bool reports(StaffRole r) =>
      r == StaffRole.owner || r == StaffRole.branchManager;

  /// Items, money and complaints: a dispatcher only moves orders.
  static bool manages(StaffRole r) => reports(r);
}

String roleName(AppLocalizations l, StaffRole r) => switch (r) {
  StaffRole.owner => l.roleOwner,
  StaffRole.branchManager => l.roleBranchManager,
  StaffRole.dispatcher => l.roleDispatcher,
  StaffRole.laundryStaff => l.roleLaundryStaff,
  StaffRole.rider => l.roleRider,
  StaffRole.unknown => '',
};

String issueName(AppLocalizations l, IssueKind k) => switch (k) {
  IssueKind.stain => l.issueStain,
  IssueKind.tear => l.issueTear,
  IssueKind.damage => l.issueDamage,
  IssueKind.missing => l.issueMissing,
  IssueKind.other || IssueKind.unknown => l.issueOther,
};

extension LocalName on BuildContext {
  String name(LocalText? text) => text?.of(arabic: isArabic) ?? '';
}

Future<void> push(BuildContext context, Widget screen) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen));

/// A pushed page with a title.
class StaffPage extends StatelessWidget {
  const StaffPage({required this.title, required this.body, super.key});
  final String title;
  final Widget body;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: body,
  );
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: context.text.titleLarge);
}

/// A number and its state, on two lines when they do not fit on one.
class Spread extends StatelessWidget {
  const Spread(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 10,
      runSpacing: 6,
      children: children,
    ),
  );
}

/// Choices in a row that scrolls sideways.
class Choices<T> extends StatelessWidget {
  const Choices({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelect,
    super.key,
  });
  final List<T> values;
  final bool Function(T) selected;
  final String Function(T) label;
  final void Function(T) onSelect;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      spacing: 8,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(label(v)),
            selected: selected(v),
            onSelected: (_) => onSelect(v),
          ),
      ],
    ),
  );
}

/// A text field that searches when the keyboard's search key is pressed.
class SearchField extends StatelessWidget {
  const SearchField({required this.label, required this.onSearch, super.key});
  final String label;
  final ValueChanged<String> onSearch;
  @override
  Widget build(BuildContext context) => TextField(
    textInputAction: TextInputAction.search,
    maxLength: 40,
    onSubmitted: (v) => onSearch(normaliseDigits(v.trim())),
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      prefixIcon: const Icon(Icons.search_rounded),
    ),
  );
}
