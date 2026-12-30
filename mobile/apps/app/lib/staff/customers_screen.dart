import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'state.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});
  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    return StaffPage(
      title: l.customersTitle,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: SearchField(
              label: l.customersSearch,
              onSearch: (v) => setState(() => _search = v),
            ),
          ),
          Expanded(
            child: Loaded(
              value: ref.watch(customersProvider(_search)),
              retry: () => ref.invalidate(customersProvider(_search)),
              data: (list) => PageBody(
                children: [
                  if (list.isEmpty) EmptyState(message: l.customersNone),
                  for (final c in list)
                    Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name ?? l.dashNoDetails,
                            style: context.text.titleMedium,
                          ),
                          if (c.phone case final phone?) Ltr(phone),
                          Text('${l.customersOrders}: ${c.orders}'),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
