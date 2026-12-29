import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'features/capture/camera_pane.dart';
import 'features/capture/database.dart';
import 'features/capture/photo_processor.dart';
import 'features/capture/upload_queue.dart';

part 'state.g.dart';

@Riverpod(keepAlive: true)
SupabaseRiderRepository supabaseRider(Ref ref) =>
    SupabaseRiderRepository(ref.watch(supabaseProvider));

@Riverpod(keepAlive: true)
RiderRepository riderRepository(Ref ref) => ref.watch(supabaseRiderProvider);

@Riverpod(keepAlive: true)
CaptureBackend captureBackend(Ref ref) => ref.watch(supabaseRiderProvider);

@Riverpod(keepAlive: true)
RiderDatabase database(Ref ref) {
  final db = RiderDatabase(driftDatabase(name: 'rider'));
  ref.onDispose(db.close);
  return db;
}

@Riverpod(keepAlive: true)
PhotoFiles photoFiles(Ref ref) => DiskPhotoFiles(
  // Application support is private and is not cleared like a cache.
  getApplicationSupportDirectory().then(
    (d) => Directory(p.join(d.path, 'captures')).create(recursive: true),
  ),
);

@Riverpod(keepAlive: true)
UploadQueue uploadQueue(Ref ref) {
  final queue = UploadQueue(
    db: ref.watch(databaseProvider),
    files: ref.watch(photoFilesProvider),
    backend: ref.watch(captureBackendProvider),
    userId: () => ref.read(authRepositoryProvider).userId,
    onSynced: (orderId) async {
      ref.invalidate(orderProvider(orderId));
      if (ref.read(orderProvider(orderId).exists)) {
        await ref.read(orderProvider(orderId).future);
      }
    },
  );
  // Start again when the app opens, comes back, or the session is renewed.
  ref.listen(resumeProvider, (_, _) => unawaited(queue.run(force: true)));
  ref.listen(
    userIdProvider,
    (_, _) => unawaited(queue.run(force: true)),
    fireImmediately: true,
  );
  ref.onDispose(queue.close);
  return queue;
}

@Riverpod(keepAlive: true)
Stream<int> waitingCount(Ref ref) =>
    ref.watch(uploadQueueProvider).watchWaiting();

@riverpod
Stream<List<LocalItem>> localItems(Ref ref, String orderId) =>
    ref.watch(uploadQueueProvider).watch(orderId);

@riverpod
Future<Uint8List?> localPhoto(Ref ref, String photoId) =>
    ref.watch(photoFilesProvider).read(photoId);

/// Whether the signed-in account is an active rider. The last answer is kept so
/// a rider without signal can still open the app; the backend checks every call.
@Riverpod(keepAlive: true)
Future<bool> isRider(Ref ref) async {
  final user = ref.watch(userIdProvider.select((u) => u.value));
  if (user == null) return false;
  final store = ref.watch(localStoreProvider);
  try {
    final role = await ref.watch(authRepositoryProvider).staffRole();
    final rider = role == StaffRole.rider;
    await store.write('rider', rider ? user : null);
    return rider;
  } on AppError catch (error) {
    if (error.isNetwork && store.read('rider') == user) return true;
    rethrow;
  }
}

@Riverpod(keepAlive: true)
Future<List<RiderJob>> jobs(Ref ref) {
  ref.watch(userIdProvider.select((u) => u.value));
  final repository = ref.watch(riderRepositoryProvider);
  refreshOnChanges(ref, repository.changes());
  return repository.jobs();
}

@riverpod
Future<OrderDetail> order(Ref ref, String id) {
  final repository = ref.watch(riderRepositoryProvider);
  refreshOnChanges(ref, repository.changes());
  return repository.order(id);
}

/// Replaced in tests, which have no camera.
typedef CameraBuilder = Widget Function(ValueChanged<TakePhoto?> onReady);
@Riverpod(keepAlive: true)
CameraBuilder camera(Ref ref) =>
    (onReady) => CameraPane(onReady: onReady);

@Riverpod(keepAlive: true)
Future<Uint8List> Function(Uint8List) photoProcessor(Ref ref) =>
    processPhotoInBackground;

/// Opens the phone or map app. False when nothing can open the link.
@Riverpod(keepAlive: true)
Future<bool> Function(Uri) opener(Ref ref) => (uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
};

/// Signing out would strand photos on the phone, so it waits for them.
Future<void> signOutSafely(
  T Function<T>(ProviderListenable<T> provider) read,
) async {
  if (await read(uploadQueueProvider).waiting() > 0) {
    unawaited(read(uploadQueueProvider).run(force: true));
    throw const AppError('uploads_waiting');
  }
  await read(pushServiceProvider).unregister();
  await read(authRepositoryProvider).signOut();
}

/// What to collect at the door. Read from the server each time it is shown, so
/// an order paid online, or before a restart, is never collected twice.
@riverpod
Future<int> amountDue(Ref ref, String orderId) {
  ref.watch(resumeProvider);
  return ref.watch(riderRepositoryProvider).amountDue(orderId);
}
