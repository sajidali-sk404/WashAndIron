import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../notifications/notifications.dart';
import 'common.dart';
import 'dispatch_screen.dart';
import 'floor_order_screen.dart';
import 'floor_screen.dart';
import 'more_screen.dart';
import 'order_screen.dart';
import 'orders_screen.dart';
import 'reports_screen.dart';

/// The staff side: owner, branch manager, dispatcher and laundry staff. There is
/// no basket or booking here, and each role gets only its own areas.
class StaffApp extends ConsumerWidget {
  const StaffApp(this.role, {super.key});
  final StaffRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BrandApp(
    language: ref.watch(languageProvider),
    title: (l) => l.appName,
    home: _Shell(role),
  );
}

class _Shell extends StatefulWidget {
  const _Shell(this.role);
  final StaffRole role;
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;

  void _openOrder(BuildContext context, WidgetRef ref, String orderId) =>
      unawaited(
        push(
          context,
          Access.desk(widget.role)
              ? DeskOrderScreen(orderId)
              : FloorOrderScreen(orderId),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final role = widget.role;
    final areas = <(String, IconData, Widget)>[
      if (Access.desk(role)) ...[
        (l.dashOrders, Icons.receipt_long_rounded, const OrdersScreen()),
        (l.dashDispatch, Icons.two_wheeler_rounded, const DispatchScreen()),
      ],
      if (Access.floor(role))
        (l.dashFloor, Icons.local_laundry_service_rounded, const FloorScreen()),
      if (Access.reports(role))
        (l.dashReports, Icons.bar_chart_rounded, const ReportsScreen()),
      (l.navMore, Icons.menu_rounded, MoreScreen(role)),
    ];
    return Scaffold(
      body: NotificationWatcher(
        onOpen: _openOrder,
        child: Column(
          children: [
            AppBar(
              title: Text(areas[_index].$1),
              actions: [
                NotificationBell(onOpen: _openOrder),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 16),
                  child: Center(child: Pill(roleName(l, role))),
                ),
              ],
            ),
            Expanded(child: areas[_index].$3),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final (label, icon, _) in areas)
            NavigationDestination(icon: Icon(icon), label: label),
        ],
      ),
    );
  }
}
