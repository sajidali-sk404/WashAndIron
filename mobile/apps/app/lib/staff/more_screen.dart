import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'customers_screen.dart';
import 'places_screen.dart';
import 'prices_screen.dart';
import 'team_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen(this.role, {super.key});
  final StaffRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final owner = role == StaffRole.owner;
    Widget entry(String label, IconData icon, Widget screen) => Panel(
      onTap: () => unawaited(push(context, screen)),
      child: Row(
        spacing: 14,
        children: [
          Icon(icon, color: Brand.blue),
          Expanded(child: Text(label, style: context.text.titleMedium)),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
    return PageBody(
      children: [
        if (Access.desk(role))
          entry(
            l.dashCustomers,
            Icons.people_alt_rounded,
            const CustomersScreen(),
          ),
        entry(l.dashPrices, Icons.sell_rounded, PricesScreen(canEdit: owner)),
        if (owner) ...[
          entry(l.dashPlaces, Icons.map_rounded, const PlacesScreen()),
          entry(l.dashStaff, Icons.badge_rounded, const TeamScreen()),
        ],
        OutlinedButton(
          onPressed: ref.read(languageProvider.notifier).toggle,
          child: Text(l.otherLanguage),
        ),
        ActionButton(
          label: l.signOut,
          outlined: true,
          danger: true,
          onPressed: () async {
            await ref.read(pushServiceProvider).unregister();
            await ref.read(authRepositoryProvider).signOut();
          },
        ),
      ],
    );
  }
}
