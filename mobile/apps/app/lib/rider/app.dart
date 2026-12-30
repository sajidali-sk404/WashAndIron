import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../notifications/notifications.dart';
import 'features/capture/capture_screen.dart';
import 'features/jobs/delivery_screen.dart';
import 'features/jobs/jobs_screen.dart';
import 'features/jobs/pickup_screen.dart';
import 'state.dart';

GoRouter buildRouter({String initialLocation = '/'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    ShellRoute(
      builder: (_, _, child) => _Gate(child),
      routes: [
        GoRoute(path: '/', builder: (_, _) => const JobsScreen()),
        GoRoute(
          path: '/pickup/:id',
          builder: (_, s) => PickupScreen(s.pathParameters['id']!),
          routes: [
            GoRoute(
              path: 'capture',
              builder: (_, s) => CaptureScreen(
                orderId: s.pathParameters['id']!,
                itemId: s.uri.queryParameters['item'],
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/delivery/:id',
          builder: (_, s) => DeliveryScreen(s.pathParameters['id']!),
        ),
      ],
    ),
  ],
);

class RiderApp extends ConsumerStatefulWidget {
  const RiderApp({this.initialLocation = '/', super.key});
  final String initialLocation;
  @override
  ConsumerState<RiderApp> createState() => _RiderAppState();
}

class _RiderAppState extends ConsumerState<RiderApp> {
  late final _router = buildRouter(initialLocation: widget.initialLocation);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BrandApp(
    language: ref.watch(languageProvider),
    title: (l) => l.appName,
    router: _router,
  );
}

/// Only an active rider gets past here. The backend enforces it as well.
class _Gate extends ConsumerWidget {
  const _Gate(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    // Keep sending whatever screen is open.
    ref.watch(uploadQueueProvider);
    final user = ref.watch(userIdProvider);
    if (user.isLoading && !user.hasValue) return const Scaffold();
    if (user.value == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l.riderAppName),
          actions: const [LanguageButton()],
        ),
        body: SignInFlow(
          title: l.riderSignInTitle,
          hint: l.riderSignInHint,
          askName: false,
          onDone: () {},
        ),
      );
    }
    final rider = ref.watch(isRiderProvider);
    if (rider.value == true) {
      return NotificationWatcher(onOpen: openJob, child: child);
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.riderAppName)),
      body: Loaded(
        value: rider,
        retry: () => ref.invalidate(isRiderProvider),
        data: (_) => PageBody(
          children: [
            EmptyState(
              message: l.notRider,
              icon: Icons.no_accounts_rounded,
              action: ActionButton(
                label: l.signOut,
                onPressed: () => signOutSafely(ref.read),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The job for this order, or the list when the job is no longer theirs.
void openJob(BuildContext context, WidgetRef ref, String orderId) {
  final router = GoRouter.of(context);
  unawaited(() async {
    ref.invalidate(jobsProvider);
    try {
      final jobs = await ref.read(jobsProvider.future);
      final job = jobs.where((j) => j.order.id == orderId).firstOrNull;
      if (job == null) return router.go('/');
      final page = job.kind == JobKind.pickup ? 'pickup' : 'delivery';
      await router.push('/$page/$orderId');
    } on Object {
      router.go('/');
    }
  }());
}

class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    style: TextButton.styleFrom(foregroundColor: Brand.white),
    onPressed: ref.read(languageProvider.notifier).toggle,
    child: Text(context.tr.otherLanguage),
  );
}

/// The count of items that still wait on this phone.
class WaitingBanner extends ConsumerWidget {
  const WaitingBanner({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(waitingCountProvider).value ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Panel(
        color: Brand.lime,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const Icon(Icons.cloud_upload_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr.photosWaiting(count),
                style: context.text.titleMedium,
              ),
            ),
            TextButton(
              onPressed: () =>
                  unawaited(ref.read(uploadQueueProvider).run(force: true)),
              child: Text(context.tr.retry),
            ),
          ],
        ),
      ),
    );
  }
}
