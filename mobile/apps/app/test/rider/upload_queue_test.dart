import 'dart:io';
import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:wash_app/rider/features/capture/database.dart';
import 'package:wash_app/rider/features/capture/photo_processor.dart';
import 'package:wash_app/rider/features/capture/upload_queue.dart';

import 'support/queue_fakes.dart';

const draft = ItemDraft(itemTypeId: 'thobe');
final photo = Uint8List.fromList([1, 2, 3]);

void main() {
  late RiderDatabase db;
  late FakeBackend backend;
  late FakeFiles files;
  late DateTime clock;
  String? user;
  late UploadQueue queue;
  final synced = <String>[];

  UploadQueue open() => UploadQueue(
    db: db,
    files: files,
    backend: backend,
    userId: () => user,
    now: () => clock,
    onSynced: (id) async => synced.add(id),
  );

  /// Lets every timer that is due fire.
  Future<void> later(Duration time) async {
    clock = clock.add(time);
    await queue.run();
  }

  setUp(() {
    db = RiderDatabase(NativeDatabase.memory());
    backend = FakeBackend();
    files = FakeFiles();
    clock = DateTime(2026, 12, 29, 10);
    user = 'rider-1';
    synced.clear();
    queue = open();
  });
  tearDown(() async {
    queue.close();
    await db.close();
  });

  test('an item is sent in order and then leaves the phone', () async {
    final id = await queue.capture('o1', draft, photo: photo);
    await queue.run();
    expect(backend.calls, ['upsert', 'upload', 'register']);
    expect(backend.registered.values, [id]);
    expect(await queue.waiting(), 0);
    expect(files.files, isEmpty);
    expect(synced, ['o1']);
  });

  test('private clothing is counted without a photo', () async {
    final id = await queue.capture(
      'o1',
      const ItemDraft(itemTypeId: 'thobe', countOnly: true),
    );
    await queue.run();
    expect(backend.calls, ['upsert']);
    expect(backend.items[id]!.countOnly, isTrue);
    expect(await queue.waiting(), 0);
  });

  test('without signal everything stays, then goes when it returns', () async {
    backend.down = const AppError('network');
    await queue.capture('o1', draft, photo: photo);
    await queue.capture('o1', draft, photo: photo);
    await queue.run();
    expect(await queue.waiting(), 2);
    expect(files.files, hasLength(2));

    // It waits longer each time instead of trying constantly.
    final tries = backend.calls.length;
    await queue.run();
    expect(backend.calls, hasLength(tries), reason: 'not due yet');

    backend.down = null;
    await later(const Duration(minutes: 1));
    expect(await queue.waiting(), 0);
    expect(backend.registered, hasLength(2));
  });

  test('waits grow to at most a minute', () {
    expect(
      [for (var i = 1; i < 9; i++) UploadQueue.backoff(i).inSeconds],
      [2, 4, 8, 16, 32, 60, 60, 60],
    );
  });

  for (final step in ['upsert', 'upload', 'register']) {
    test(
      'app closed after "$step" arrived: nothing is lost or doubled',
      () async {
        backend.loseAnswerOf = step;
        final id = await queue.capture('o1', draft, photo: photo);
        await queue.run();
        expect(await queue.waiting(), 1);
        expect(files.files, hasLength(1), reason: 'kept until confirmed');

        // A new process opens the same database.
        queue.close();
        queue = open();
        await later(const Duration(minutes: 1));
        expect(await queue.waiting(), 0);
        expect(backend.items.keys, [id]);
        expect(backend.registered.values, [id]);
        expect(backend.stored, hasLength(1));
      },
    );
  }

  test('an expired session keeps the photos for the same rider only', () async {
    backend.down = const AppError('session_expired');
    await queue.capture('o1', draft, photo: photo);
    await queue.run();
    expect(await queue.waiting(), 1);

    backend
      ..down = null
      ..calls.clear();
    user = null;
    await later(const Duration(minutes: 5));
    user = 'rider-2';
    await later(const Duration(minutes: 5));
    expect(backend.calls, isEmpty, reason: 'never sent as somebody else');

    user = 'rider-1';
    await later(const Duration(minutes: 5));
    expect(await queue.waiting(), 0);
  });

  test('a full phone records nothing and says so', () async {
    files.full = true;
    await expectLater(
      queue.capture('o1', draft, photo: photo),
      throwsA(isA<AppError>().having((e) => e.code, 'code', 'storage_full')),
    );
    expect(await queue.waiting(), 0);
    expect(backend.calls, isEmpty);
  });

  test('a refused item does not block the others', () async {
    var first = true;
    backend.during = (call) async {
      if (call == 'upsert' && first) {
        first = false;
        throw const AppError('item_not_offered');
      }
    };
    await queue.capture('o1', draft, photo: photo);
    clock = clock.add(const Duration(seconds: 1));
    await queue.capture('o1', draft, photo: photo);
    await queue.run();
    final left = await queue.watch('o1').first;
    expect(left, hasLength(1));
    expect(left.single.row.lastError, 'item_not_offered');
  });

  test('an edit made while sending is sent as well', () async {
    backend.down = const AppError('network');
    final id = await queue.capture('o1', draft, photo: photo);
    await queue.run();
    backend.down = null;
    var edited = false;
    backend.during = (call) async {
      if (call == 'upload' && !edited) {
        edited = true;
        await queue.edit('o1', id, const ItemDraft(itemTypeId: 'shirt'));
      }
    };
    await later(const Duration(minutes: 1));
    expect(backend.items[id]!.type, 'shirt');
    expect(await queue.waiting(), 0);
  });

  test('a retake adds a photo and never replaces the first', () async {
    final id = await queue.capture('o1', draft, photo: photo);
    await queue.run();
    await queue.edit('o1', id, draft, photo: photo);
    await queue.run();
    expect(backend.registered.values, [id, id]);
    expect(backend.stored, hasLength(2));
    expect(await queue.waiting(), 0);
  });

  test('a lost file asks for a retake, which then replaces it', () async {
    backend.down = const AppError('network');
    final id = await queue.capture('o1', draft, photo: photo);
    await queue.run();
    files.files.clear();
    backend.down = null;
    await later(const Duration(minutes: 1));
    expect(
      (await queue.watch('o1').first).single.row.lastError,
      'photo_missing',
    );

    clock = clock.add(const Duration(seconds: 5));
    await queue.edit('o1', id, draft, photo: photo);
    await queue.run();
    expect(await queue.waiting(), 0);
    expect(backend.registered, hasLength(1));
  });

  test('removing works before and after it was sent', () async {
    backend.down = const AppError('network');
    final unsent = await queue.capture('o1', draft, photo: photo);
    await queue.remove('o1', unsent, draft);
    await queue.run();
    backend.down = null;
    await later(const Duration(minutes: 1));
    expect(await queue.waiting(), 0);
    expect(files.files, isEmpty);

    final sent = await queue.capture('o1', draft, photo: photo);
    await queue.run();
    expect(backend.items.keys, [sent]);
    await queue.remove('o1', sent, draft);
    await queue.run();
    expect(backend.items, isEmpty);
    expect(await queue.waiting(), 0);
  });

  test('files on disk survive and are private to the app', () async {
    final folder = await Directory.systemTemp.createTemp('captures');
    addTearDown(() => folder.delete(recursive: true));
    final disk = DiskPhotoFiles(Future.value(folder));
    await disk.write('p1', photo);
    expect(await DiskPhotoFiles(Future.value(folder)).read('p1'), photo);
    await disk.delete('p1');
    expect(await disk.read('p1'), isNull);
  });

  test('photos are upright, at most 1600 px and without metadata', () {
    final source = img.Image(width: 2400, height: 1200)
      ..exif.imageIfd.orientation = 6
      ..exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(24, 1);
    final result = img.decodeJpg(processPhoto(img.encodeJpg(source)))!;
    expect((result.width, result.height), (800, 1600));
    expect(result.exif.isEmpty, isTrue);
  });
}
