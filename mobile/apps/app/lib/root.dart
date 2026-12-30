import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'customer/app.dart';
import 'rider/app.dart';
import 'role.dart';
import 'staff/app.dart';

/// One app, one sign-in. The role decides which part of it exists: each is a
/// separate app shell, so no screen of one can be reached from another.
class Root extends ConsumerStatefulWidget {
  const Root({super.key});
  @override
  ConsumerState<Root> createState() => _RootState();
}

class _RootState extends ConsumerState<Root> {
  Widget? _shown;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userIdProvider);
    final account = ref.watch(accountProvider);
    if (!user.hasValue) return _plain(const SizedBox.shrink());
    if (user.value == null) return _shown = const CustomerApp();
    if (account.value case final a? when a.user == user.value) {
      return _shown = switch (a.role) {
        null => const CustomerApp(),
        StaffRole.rider => const RiderApp(),
        StaffRole.unknown => _plain(const _UpdateNeeded()),
        final role => StaffApp(role, key: ValueKey(role)),
      };
    }
    if (account.hasError && !account.isLoading) {
      return _plain(
        Loaded<Object?>(
          value: AsyncError(account.error!, StackTrace.empty),
          retry: () => ref.invalidate(accountProvider),
          data: (_) => const SizedBox.shrink(),
        ),
      );
    }
    // While someone signs in from the customer screens, leave them in place.
    final shown = _shown;
    return shown is CustomerApp
        ? shown
        : _plain(const Center(child: CircularProgressIndicator()));
  }

  Widget _plain(Widget body) => BrandApp(
    language: ref.watch(languageProvider),
    title: (l) => l.appName,
    home: Scaffold(body: body),
  );
}

class _UpdateNeeded extends ConsumerWidget {
  const _UpdateNeeded();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: EmptyState(
      message: context.tr.updateApp,
      action: ActionButton(
        label: context.tr.signOut,
        onPressed: ref.read(authRepositoryProvider).signOut,
      ),
    ),
  );
}
