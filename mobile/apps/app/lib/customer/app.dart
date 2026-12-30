import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../notifications/notifications.dart';
import 'features/account/account_screen.dart';
import 'features/basket/basket_screen.dart';
import 'features/booking/address_form.dart';
import 'features/booking/booking_screen.dart';
import 'features/business/business_screen.dart';
import 'features/home/home_screen.dart';
import 'features/home/info_sections.dart';
import 'features/orders/approval_screen.dart';
import 'features/orders/order_screen.dart';
import 'features/orders/orders_screen.dart';
import 'state.dart';

GoRouter buildRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => _Shell(shell),
      branches: [
        for (final (path, screen) in const [
          ('/', HomeScreen()),
          ('/basket', BasketScreen()),
          ('/orders', OrdersScreen()),
          ('/account', AccountScreen()),
        ])
          StatefulShellBranch(
            routes: [GoRoute(path: path, builder: (_, _) => screen)],
          ),
      ],
    ),
    GoRoute(
      path: '/sign-in',
      builder: (_, state) =>
          _SignInScreen(booking: state.uri.queryParameters['next'] == 'book'),
    ),
    GoRoute(
      path: '/info/:page',
      builder: (_, state) => InfoScreen(state.pathParameters['page']!),
    ),
    GoRoute(path: '/book', builder: (_, _) => const BookingScreen()),
    GoRoute(path: '/business', builder: (_, _) => const BusinessScreen()),
    GoRoute(path: '/address', builder: (_, _) => const AddressFormScreen()),
    GoRoute(
      path: '/order/:id',
      builder: (_, state) => OrderScreen(state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'approve',
          builder: (_, state) => ApprovalScreen(state.pathParameters['id']!),
        ),
      ],
    ),
  ],
);

class CustomerApp extends ConsumerStatefulWidget {
  const CustomerApp({this.initialLocation = '/', super.key});
  final String initialLocation;
  @override
  ConsumerState<CustomerApp> createState() => _CustomerAppState();
}

class _CustomerAppState extends ConsumerState<CustomerApp> {
  late final _router = buildRouter(initialLocation: widget.initialLocation);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(userIdProvider, (previous, next) {
      final push = ref.read(pushServiceProvider);
      final user = next.value;
      if (user != null && user != previous?.value) push.register(user);
    });
    return BrandApp(
      language: ref.watch(languageProvider),
      title: (l) => l.appName,
      router: _router,
    );
  }
}

void _openOrder(BuildContext context, WidgetRef ref, String orderId) =>
    unawaited(context.push('/order/$orderId'));

class _Shell extends ConsumerWidget {
  const _Shell(this.shell);
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final count = ref.watch(basketProvider.select((b) => b.count));
    final signedIn = ref.watch(userIdProvider).value != null;
    return Scaffold(
      appBar: signedIn
          ? AppBar(
              title: Text(l.appName),
              actions: const [NotificationBell(onOpen: _openOrder)],
            )
          : null,
      body: NotificationWatcher(
        onOpen: _openOrder,
        child: SafeArea(bottom: false, child: shell),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: l.tabHome,
          ),
          NavigationDestination(
            // The basket hops when something is added to it.
            icon: TweenAnimationBuilder<double>(
              key: ValueKey(count),
              tween: Tween(
                begin: count == 0 || stillness(context) ? 1 : 1.35,
                end: 1,
              ),
              duration: const Duration(milliseconds: 450),
              curve: Curves.elasticOut,
              builder: (_, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: const Icon(Icons.shopping_basket_outlined),
              ),
            ),
            label: l.tabBasket,
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_laundry_service_outlined),
            label: l.tabOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            label: l.tabAccount,
          ),
        ],
      ),
    );
  }
}

class _SignInScreen extends ConsumerWidget {
  const _SignInScreen({required this.booking});

  /// Came from "Book order", so go on with the booking afterwards.
  final bool booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final count = ref.watch(basketProvider.select((b) => b.count));
    return Scaffold(
      appBar: AppBar(title: Text(l.appName)),
      body: SignInFlow(
        title: l.signInTitle,
        hint: l.signInHint,
        google: ref.watch(googleSignInProvider),
        onCancel: () => context.pop(),
        onDone: () {
          ref.invalidate(profileProvider);
          booking ? context.pushReplacement('/book') : context.pop();
        },
        header: booking && count > 0
            ? Panel(
                color: Brand.lime,
                child: Text(
                  '${l.basketKept}: ${l.itemCount(count)}',
                  style: context.text.titleMedium,
                ),
              )
            : null,
      ),
    );
  }
}
