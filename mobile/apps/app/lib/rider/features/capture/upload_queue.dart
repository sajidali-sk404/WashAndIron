import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:core/core.dart';
import 'package:drift/drift.dart';

import 'database.dart';

/// Where photo files wait. The name is the photo id.
abstract interface class PhotoFiles {
  Future<void> write(String photoId, Uint8List bytes);

  /// Null when the file is gone.
  Future<Uint8List?> read(String photoId);
  Future<void> delete(String photoId);
}

/// What the rider chose for one item.
class ItemDraft {
  const ItemDraft({
    required this.itemTypeId,
    this.conditions = const [],
    this.note,
    this.countOnly = false,
  });
  final String itemTypeId;
  final List<ItemCondition> conditions;
  final String? note;
  final bool countOnly;
}

/// One item on this phone, with its newest unsent photo.
class LocalItem {
  const LocalItem(this.row, this.photoId);
  final CapturedItem row;
  final String? photoId;
  ItemDraft get draft => ItemDraft(
    itemTypeId: row.itemTypeId,
    conditions: ItemCondition.parseAll(row.conditions.split(',')),
    note: row.note,
    countOnly: row.countOnly,
  );
}

/// The rider's captures: saved on the phone first, sent when possible.
///
/// For each item: `upsert_item`, then for each photo upload and register. Every
/// step can be repeated safely because the ids are made here. A row and its
/// file are deleted only after the backend confirmed them.
class UploadQueue {
  UploadQueue({
    required this.db,
    required this.files,
    required this.backend,
    required this.userId,
    this.onSynced,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RiderDatabase db;
  final PhotoFiles files;
  final CaptureBackend backend;

  /// Null while signed out. Nothing is sent then.
  final String? Function() userId;

  /// Called before a finished item leaves the queue, so the screen can load it
  /// from the backend first.
  final Future<void> Function(String orderId)? onSynced;
  final DateTime Function() _now;

  Timer? _timer;
  Future<void>? _running;
  bool _again = false;
  bool _closed = false;

  // Capturing ---------------------------------------------------------------

  /// Saves an item and its photo on the phone. When this returns, they survive
  /// a closed app and a restart. When it throws, nothing was recorded.
  Future<String> capture(
    String orderId,
    ItemDraft draft, {
    Uint8List? photo,
  }) async {
    final itemId = newId();
    await _savePhoto(photo, (photoId) async {
      await db
          .into(db.capturedItems)
          .insert(
            CapturedItemsCompanion.insert(
              id: itemId,
              orderId: orderId,
              userId: _me,
              itemTypeId: draft.itemTypeId,
              conditions: Value(_encode(draft.conditions)),
              note: Value(draft.note),
              countOnly: Value(draft.countOnly),
              nextAttemptAt: _now(),
              createdAt: _now(),
            ),
          );
      if (photoId != null) await _addPhoto(photoId, itemId);
    });
    return itemId;
  }

  /// Changes an item. [current] is what the backend has, for an item that is no
  /// longer in the queue.
  Future<void> edit(
    String orderId,
    String itemId,
    ItemDraft draft, {
    Uint8List? photo,
  }) => _savePhoto(photo, (photoId) async {
    await _ensureRow(orderId, itemId, draft);
    await _update(
      itemId,
      CapturedItemsCompanion.custom(
        itemTypeId: Variable(draft.itemTypeId),
        conditions: Variable(_encode(draft.conditions)),
        note: Variable(draft.note),
        countOnly: Variable(draft.countOnly),
        version: db.capturedItems.version + const Constant(1),
        attempts: const Constant(0),
        nextAttemptAt: Variable(_now()),
      ),
    );
    if (photoId != null) await _addPhoto(photoId, itemId);
  });

  Future<void> remove(String orderId, String itemId, ItemDraft draft) async {
    await db.transaction(() async {
      await _ensureRow(orderId, itemId, draft);
      await _update(
        itemId,
        CapturedItemsCompanion(
          removed: const Value(true),
          attempts: const Value(0),
          nextAttemptAt: Value(_now()),
        ),
      );
    });
    unawaited(run());
  }

  Future<void> _savePhoto(
    Uint8List? bytes,
    Future<void> Function(String? photoId) save,
  ) async {
    final photoId = bytes == null ? null : newId();
    try {
      if (bytes != null) await files.write(photoId!, bytes);
      await db.transaction(() => save(photoId));
    } on Object catch (error) {
      if (photoId != null) {
        await files.delete(photoId).then((_) {}, onError: (_) {});
      }
      if (error is AppError) rethrow;
      throw const AppError('storage_full');
    }
    unawaited(run());
  }

  Future<void> _addPhoto(String photoId, String itemId) => db
      .into(db.capturedPhotos)
      .insert(
        CapturedPhotosCompanion.insert(
          id: photoId,
          itemId: itemId,
          capturedAt: _now(),
        ),
      );

  /// An item that was already sent comes back into the queue as synced.
  Future<void> _ensureRow(String orderId, String itemId, ItemDraft draft) => db
      .into(db.capturedItems)
      .insert(
        CapturedItemsCompanion.insert(
          id: itemId,
          orderId: orderId,
          userId: _me,
          itemTypeId: draft.itemTypeId,
          conditions: Value(_encode(draft.conditions)),
          note: Value(draft.note),
          countOnly: Value(draft.countOnly),
          syncedVersion: const Value(1),
          tried: const Value(true),
          nextAttemptAt: _now(),
          createdAt: _now(),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  Future<int> _update(String itemId, Insertable<CapturedItem> change) =>
      (db.update(
        db.capturedItems,
      )..where((t) => t.id.equals(itemId))).write(change);

  String get _me => userId() ?? (throw const AppError('session_expired'));
  static String _encode(List<ItemCondition> c) =>
      c.map((x) => x.wire).join(',');

  // Watching ----------------------------------------------------------------

  Stream<List<LocalItem>> watch(String orderId) {
    final query =
        db.select(db.capturedItems).join([
            leftOuterJoin(
              db.capturedPhotos,
              db.capturedPhotos.itemId.equalsExp(db.capturedItems.id),
            ),
          ])
          ..where(db.capturedItems.orderId.equals(orderId))
          ..orderBy([
            OrderingTerm.asc(db.capturedItems.createdAt),
            OrderingTerm.asc(db.capturedPhotos.capturedAt),
          ]);
    return query.watch().map((rows) {
      final byId = <String, LocalItem>{};
      for (final r in rows) {
        final item = r.readTable(db.capturedItems);
        byId[item.id] = LocalItem(
          item,
          r.readTableOrNull(db.capturedPhotos)?.id ?? byId[item.id]?.photoId,
        );
      }
      return byId.values.toList();
    });
  }

  /// How many items wait on this phone, for any order and any rider.
  Stream<int> watchWaiting() => db.capturedItems.count().watchSingle();
  Future<int> waiting() => db.capturedItems.count().getSingle();

  // Sending -----------------------------------------------------------------

  /// Sends whatever is due. Calls while it runs are folded into one more pass.
  Future<void> run({bool force = false}) async {
    if (_closed) return;
    if (force) {
      await db
          .update(db.capturedItems)
          .write(CapturedItemsCompanion(nextAttemptAt: Value(_now())));
    }
    _again = true;
    return _running ??= _loop().whenComplete(() => _running = null);
  }

  Future<void> _loop() async {
    while (_again && !_closed) {
      _again = false;
      await _pass();
    }
    await _schedule();
  }

  Future<void> _pass() async {
    final me = userId();
    if (me == null) return;
    final due =
        await (db.select(db.capturedItems)
              ..where(
                (t) =>
                    t.userId.equals(me) &
                    t.nextAttemptAt.isSmallerOrEqualValue(_now()),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    for (final item in due) {
      if (_closed || userId() != me) return;
      try {
        await _send(item);
      } on Object catch (error) {
        final code = errorCode(error);
        await _postpone(item.id, code);
        // The rest would fail the same way.
        if (code == 'network' || code == 'session_expired') {
          await _postponeOthers(me, item.id);
          return;
        }
      }
    }
  }

  Future<void> _send(CapturedItem item) async {
    if (item.removed) return _sendRemoval(item);

    if (item.syncedVersion < item.version) {
      await _update(item.id, const CapturedItemsCompanion(tried: Value(true)));
      await backend.upsertItem(
        itemId: item.id,
        orderId: item.orderId,
        itemTypeId: item.itemTypeId,
        conditions: ItemCondition.parseAll(item.conditions.split(',')),
        countOnly: item.countOnly,
        note: item.note,
      );
      // An edit made meanwhile has a higher version and is sent next.
      await _update(
        item.id,
        CapturedItemsCompanion(syncedVersion: Value(item.version)),
      );
    }

    final photos =
        await (db.select(db.capturedPhotos)
              ..where((t) => t.itemId.equals(item.id))
              ..orderBy([(t) => OrderingTerm.asc(t.capturedAt)]))
            .get();
    var lost = false;
    for (final (i, photo) in photos.indexed) {
      if (!photo.uploaded) {
        final bytes = await files.read(photo.id);
        if (bytes == null) {
          // The file is gone. A later retake replaces it; otherwise say so.
          if (i < photos.length - 1) {
            await _forgetPhoto(photo.id);
          } else {
            lost = true;
          }
          continue;
        }
        try {
          await backend.uploadPhoto(
            orderId: item.orderId,
            itemId: item.id,
            photoId: photo.id,
            capturedAt: photo.capturedAt,
            bytes: bytes,
          );
        } on AppError catch (error) {
          // An earlier attempt arrived but its answer did not.
          if (error.code != 'already_exists') rethrow;
        }
        await (db.update(db.capturedPhotos)
              ..where((t) => t.id.equals(photo.id)))
            .write(const CapturedPhotosCompanion(uploaded: Value(true)));
      }
      await backend.registerPhoto(photo.id, item.id);
      await _forgetPhoto(photo.id);
      await files.delete(photo.id);
    }
    if (lost) throw const AppError('photo_missing');
    await _finish(item);
  }

  Future<void> _forgetPhoto(String id) =>
      (db.delete(db.capturedPhotos)..where((t) => t.id.equals(id))).go();

  Future<void> _sendRemoval(CapturedItem item) async {
    if (item.tried) {
      try {
        await backend.removeItem(item.id);
      } on AppError catch (error) {
        // Never confirmed as saved, and the backend does not know it.
        if (error.code != 'not_allowed' || item.syncedVersion > 0) rethrow;
      }
    }
    await _finish(item);
  }

  Future<void> _finish(CapturedItem item) async {
    try {
      await onSynced?.call(item.orderId);
    } on Object {
      // The screen refreshes by itself later.
    }
    final gone = <String>[];
    await db.transaction(() async {
      final now = await (db.select(
        db.capturedItems,
      )..where((t) => t.id.equals(item.id))).getSingleOrNull();
      final photos = await (db.select(
        db.capturedPhotos,
      )..where((t) => t.itemId.equals(item.id))).get();
      if (now == null) return;
      // Changed while it was being sent: keep it for the next pass.
      final settled = item.removed
          ? now.removed
          : !now.removed && now.version == item.version && photos.isEmpty;
      if (!settled) {
        _again = true;
        return;
      }
      gone.addAll(photos.map((p) => p.id));
      await (db.delete(
        db.capturedPhotos,
      )..where((t) => t.itemId.equals(item.id))).go();
      await (db.delete(
        db.capturedItems,
      )..where((t) => t.id.equals(item.id))).go();
    });
    for (final id in gone) {
      await files.delete(id);
    }
  }

  /// 2 s, 4 s, 8 s and so on, at most a minute.
  static Duration backoff(int attempts) =>
      Duration(seconds: min(60, 1 << min(attempts, 6)));

  Future<void> _postpone(String itemId, String code) async {
    final row = await (db.select(
      db.capturedItems,
    )..where((t) => t.id.equals(itemId))).getSingleOrNull();
    if (row == null) return;
    await _update(
      itemId,
      CapturedItemsCompanion(
        attempts: Value(row.attempts + 1),
        lastError: Value(code),
        nextAttemptAt: Value(_now().add(backoff(row.attempts + 1))),
      ),
    );
  }

  Future<void> _postponeOthers(String me, String itemId) async {
    final row = await (db.select(
      db.capturedItems,
    )..where((t) => t.id.equals(itemId))).getSingleOrNull();
    if (row == null) return;
    await (db.update(db.capturedItems)..where(
          (t) =>
              t.userId.equals(me) &
              t.nextAttemptAt.isSmallerThanValue(row.nextAttemptAt),
        ))
        .write(CapturedItemsCompanion(nextAttemptAt: Value(row.nextAttemptAt)));
  }

  Future<void> _schedule() async {
    _timer?.cancel();
    final me = userId();
    if (_closed || me == null) return;
    final first = db.capturedItems.nextAttemptAt.min();
    final next =
        await (db.selectOnly(db.capturedItems)
              ..addColumns([first])
              ..where(db.capturedItems.userId.equals(me)))
            .map((r) => r.read(first))
            .getSingle();
    if (next == null || _closed) return;
    final wait = next.difference(_now());
    // Drift stores whole seconds, so wait a little longer than asked.
    _timer = Timer(
      (wait.isNegative ? Duration.zero : wait) + const Duration(seconds: 1),
      () => unawaited(run()),
    );
  }

  void close() {
    _closed = true;
    _timer?.cancel();
  }
}

/// Photo files in a private folder of the app.
class DiskPhotoFiles implements PhotoFiles {
  DiskPhotoFiles(this._folder);
  final Future<Directory> _folder;

  Future<File> _file(String id) async =>
      File('${(await _folder).path}${Platform.pathSeparator}$id.jpg');

  @override
  Future<void> write(String photoId, Uint8List bytes) async {
    final file = await _file(photoId);
    // Flushed, so a dead battery right after "saved" cannot lose it.
    await file.writeAsBytes(bytes, flush: true);
  }

  @override
  Future<Uint8List?> read(String photoId) async {
    final file = await _file(photoId);
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> delete(String photoId) async {
    final file = await _file(photoId);
    if (await file.exists()) await file.delete();
  }
}
