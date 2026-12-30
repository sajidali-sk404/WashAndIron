import 'dart:async';

import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.tr;
    final language = Panel(
      onTap: ref.read(languageProvider.notifier).toggle,
      child: Row(
        children: [
          const Icon(Icons.language_rounded, color: Brand.blue),
          const SizedBox(width: 12),
          Expanded(child: Text(l.language, style: context.text.bodyLarge)),
          Text(l.otherLanguage, style: context.text.titleMedium),
        ],
      ),
    );
    if (ref.watch(userIdProvider).value == null) {
      return PageBody(
        children: [
          Text(l.tabAccount, style: context.text.headlineMedium),
          Text(l.accountGuest, style: context.text.bodyLarge),
          FilledButton(
            onPressed: () => unawaited(context.push('/sign-in')),
            child: Text(l.signInTitle),
          ),
          language,
        ],
      );
    }
    final auth = ref.read(authRepositoryProvider);
    return PageBody(
      children: [
        Text(l.tabAccount, style: context.text.headlineMedium),
        Loaded(
          value: ref.watch(profileProvider),
          retry: () => ref.invalidate(profileProvider),
          data: (p) => Panel(
            color: Brand.navy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.fullName ?? '',
                  style: context.text.titleLarge?.copyWith(color: Brand.white),
                ),
                Ltr(
                  p.phone ?? '',
                  style: context.text.bodyLarge?.copyWith(color: Brand.white),
                ),
              ],
            ),
          ),
        ),
        Text(l.savedAddresses, style: context.text.titleLarge),
        Loaded(
          value: ref.watch(addressesProvider),
          retry: () => ref.invalidate(addressesProvider),
          data: (list) => Column(
            spacing: 10,
            children: [
              for (final a in list)
                Panel(
                  padding: const EdgeInsetsDirectional.only(
                    start: 16,
                    end: 6,
                    top: 8,
                    bottom: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          [?a.label, a.line].join('\n'),
                          style: context.text.bodyLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: l.deleteAddress,
                        color: Brand.error,
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () =>
                            unawaited(_deleteAddress(context, ref, a)),
                      ),
                    ],
                  ),
                ),
              ActionButton(
                label: l.addAddress,
                outlined: true,
                onPressed: () => context.push('/address'),
              ),
            ],
          ),
        ),
        language,
        ActionButton(
          label: l.signOut,
          outlined: true,
          onPressed: () async {
            await ref.read(pushServiceProvider).unregister();
            await auth.signOut();
          },
        ),
        ActionButton(
          label: l.deleteAccount,
          outlined: true,
          danger: true,
          onPressed: () async {
            if (!await confirmDialog(
              context,
              title: l.deleteAccountQuestion,
              message: l.deleteAccountHint,
              confirm: l.deleteAccount,
              cancel: l.notNow,
            )) {
              return;
            }
            await auth.deleteAccount();
            if (context.mounted) showMessage(context, l.accountDeleted);
          },
        ),
      ],
    );
  }

  Future<void> _deleteAddress(
    BuildContext context,
    WidgetRef ref,
    Address address,
  ) async {
    final l = context.tr;
    if (!await confirmDialog(
      context,
      title: l.deleteAddress,
      message: address.line,
      confirm: l.deleteAddress,
      cancel: l.notNow,
    )) {
      return;
    }
    try {
      await ref.read(customerRepositoryProvider).deleteAddress(address.id);
    } on Object catch (error) {
      if (context.mounted) {
        showMessage(context, errorText(l, errorCode(error)));
      }
    }
    ref.invalidate(addressesProvider);
  }
}
