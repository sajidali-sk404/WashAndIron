import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'api_repositories.dart';
import 'models.dart';
import 'platform.dart';
import 'repositories.dart';

// Plain providers for the pieces both apps share. Tests replace them with fakes.
/// Overridden in `main` with the address of the backend.
final apiProvider = Provider<ApiClient>((_) => throw UnimplementedError());
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => ApiAuthRepository(ref.watch(apiProvider)),
);
final catalogueRepositoryProvider = Provider<CatalogueRepository>(
  (ref) => ApiCatalogueRepository(ref.watch(apiProvider)),
);
final photoRepositoryProvider = Provider<PhotoRepository>(
  (ref) => ApiPhotoRepository(ref.watch(apiProvider)),
);
final pushServiceProvider = Provider<PushService>((_) => const NoPushService());

/// Overridden in `main` with storage that is already loaded.
final localStoreProvider = Provider<LocalStore>((_) => MemoryStore());

/// The signed-in user's id, or null for a guest.
final userIdProvider = StreamProvider<String?>(
  (ref) => ref.watch(authRepositoryProvider).userChanges.distinct(),
);

final catalogueProvider = FutureProvider<Catalogue>(
  (ref) => ref.watch(catalogueRepositoryProvider).load(),
  retry: (_, _) => null,
);

/// A short-lived link. It is fetched again when the photo is shown again.
final photoLinkProvider = FutureProvider.autoDispose
    .family<Uri, ({String path, bool issue})>(
      (ref, p) =>
          ref.watch(photoRepositoryProvider).link(p.path, issue: p.issue),
      retry: (_, _) => null,
    );

/// Changes every time the app comes back to the front.
final resumeProvider = NotifierProvider<ResumeCounter, int>(ResumeCounter.new);

class ResumeCounter extends Notifier<int> {
  @override
  int build() {
    final listener = AppLifecycleListener(onResume: () => state++);
    ref.onDispose(listener.dispose);
    return 0;
  }
}

/// Arabic unless the person chose English.
final languageProvider = NotifierProvider<LanguageNotifier, String>(
  LanguageNotifier.new,
);

class LanguageNotifier extends Notifier<String> {
  static const _key = 'language';
  @override
  String build() =>
      ref.watch(localStoreProvider).read(_key) == 'en' ? 'en' : 'ar';
  void toggle() {
    state = state == 'ar' ? 'en' : 'ar';
    unawaited(ref.read(localStoreProvider).write(_key, state));
  }
}

/// Fetches again on an event, on resume and once a minute as a safety net.
void refreshOnChanges(Ref ref, Stream<void> changes) {
  Timer? soon;
  void refresh() {
    soon?.cancel();
    // Several rows often change together.
    soon = Timer(const Duration(milliseconds: 250), ref.invalidateSelf);
  }

  final subscription = changes.listen((_) => refresh(), onError: (_) {});
  final timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
  ref.listen(resumeProvider, (_, _) => refresh());
  ref.onDispose(() {
    soon?.cancel();
    timer.cancel();
    unawaited(subscription.cancel());
  });
}
