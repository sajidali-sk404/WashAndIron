import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'state.dart';

/// `yyyy-mm-dd`.
String isoDay(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime _riyadhToday() => DateTime.now().toUtc().add(const Duration(hours: 3));

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late String _to = isoDay(_riyadhToday());
  late String _from = isoDay(_riyadhToday().subtract(const Duration(days: 29)));

  Future<void> _pick(String current, ValueChanged<String> set) async {
    final day = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(current),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (day != null && mounted) setState(() => set(isoDay(day)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final key = reportsProvider(_from, _to);
    Widget date(String label, String value, ValueChanged<String> set) =>
        Expanded(
          child: OutlinedButton(
            onPressed: () => _pick(value, set),
            child: Text('$label: $value'),
          ),
        );
    return Loaded(
      value: ref.watch(key),
      retry: () => ref.invalidate(key),
      data: (rows) => PageBody(
        onRefresh: () => ref.refresh(key.future),
        children: [
          Row(
            spacing: 10,
            children: [
              date(l.reportsFrom, _from, (v) => _from = v),
              date(l.reportsTo, _to, (v) => _to = v),
            ],
          ),
          if (rows.isEmpty) EmptyState(message: l.reportsNone),
          for (final BranchReport r in rows)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Heading(context.name(r.branch)),
                  Text(
                    context.money(r.sales),
                    style: context.text.headlineMedium,
                  ),
                  Text(l.reportsSales, style: context.text.bodySmall),
                  ValueRow(l.reportsBooked, '${r.booked}'),
                  ValueRow(l.reportsDelivered, '${r.delivered}'),
                  ValueRow(l.reportsCancelled, '${r.cancelled}'),
                ],
              ),
            ),
          Text(l.reportsNote, style: context.text.bodySmall),
        ],
      ),
    );
  }
}
