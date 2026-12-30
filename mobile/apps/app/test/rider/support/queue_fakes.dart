import 'dart:io';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:wash_app/rider/features/capture/upload_queue.dart';

/// Behaves like the backend: ids are remembered, repeats are harmless.
class FakeBackend implements CaptureBackend {
  final items = <String, ({String type, bool countOnly, int writes})>{};
  final stored = <String>{};
  final registered = <String, String>{};
  final calls = <String>[];

  /// Set to refuse every call, for example without signal.
  AppError? down;

  /// The call named here reaches the backend but its answer is lost, once.
  String? loseAnswerOf;
  Future<void> Function(String call)? during;

  Future<void> _call(String name, void Function() work) async {
    calls.add(name);
    if (down != null) throw down!;
    await during?.call(name);
    work();
    if (loseAnswerOf == name) {
      loseAnswerOf = null;
      throw const AppError('network');
    }
  }

  @override
  Future<void> upsertItem({
    required String itemId,
    required String orderId,
    required String itemTypeId,
    required List<ItemCondition> conditions,
    required bool countOnly,
    String? note,
  }) => _call('upsert', () {
    items[itemId] = (
      type: itemTypeId,
      countOnly: countOnly,
      writes: (items[itemId]?.writes ?? 0) + 1,
    );
  });

  @override
  Future<void> uploadPhoto({
    required String orderId,
    required String itemId,
    required String photoId,
    required DateTime capturedAt,
    required Uint8List bytes,
  }) => _call('upload', () {
    if (!items.containsKey(itemId)) throw const AppError('not_allowed');
    if (!stored.add(photoId)) throw const AppError('already_exists');
  });

  @override
  Future<void> registerPhoto(String photoId, String itemId) =>
      _call('register', () {
        if (!stored.contains(photoId)) throw const AppError('photo_missing');
        registered[photoId] = itemId;
      });

  @override
  Future<void> removeItem(String itemId) => _call('remove', () {
    if (items.remove(itemId) == null) throw const AppError('not_allowed');
  });
}

class FakeFiles implements PhotoFiles {
  final files = <String, Uint8List>{};
  bool full = false;
  @override
  Future<void> write(String photoId, Uint8List bytes) async {
    if (full) throw const FileSystemException('No space left on device');
    files[photoId] = bytes;
  }

  @override
  Future<Uint8List?> read(String photoId) async => files[photoId];
  @override
  Future<void> delete(String photoId) async => files.remove(photoId);
}
