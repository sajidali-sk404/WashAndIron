// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(supabaseRider)
final supabaseRiderProvider = SupabaseRiderProvider._();

final class SupabaseRiderProvider
    extends
        $FunctionalProvider<
          SupabaseRiderRepository,
          SupabaseRiderRepository,
          SupabaseRiderRepository
        >
    with $Provider<SupabaseRiderRepository> {
  SupabaseRiderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supabaseRiderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supabaseRiderHash();

  @$internal
  @override
  $ProviderElement<SupabaseRiderRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SupabaseRiderRepository create(Ref ref) {
    return supabaseRider(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SupabaseRiderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SupabaseRiderRepository>(value),
    );
  }
}

String _$supabaseRiderHash() => r'51f8f6b6bc67b55eabc0cf36ac0a955690631893';

@ProviderFor(riderRepository)
final riderRepositoryProvider = RiderRepositoryProvider._();

final class RiderRepositoryProvider
    extends
        $FunctionalProvider<RiderRepository, RiderRepository, RiderRepository>
    with $Provider<RiderRepository> {
  RiderRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'riderRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$riderRepositoryHash();

  @$internal
  @override
  $ProviderElement<RiderRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RiderRepository create(Ref ref) {
    return riderRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RiderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RiderRepository>(value),
    );
  }
}

String _$riderRepositoryHash() => r'839d919ab346c83245017a378510d190dd1c6018';

@ProviderFor(captureBackend)
final captureBackendProvider = CaptureBackendProvider._();

final class CaptureBackendProvider
    extends $FunctionalProvider<CaptureBackend, CaptureBackend, CaptureBackend>
    with $Provider<CaptureBackend> {
  CaptureBackendProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captureBackendProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureBackendHash();

  @$internal
  @override
  $ProviderElement<CaptureBackend> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CaptureBackend create(Ref ref) {
    return captureBackend(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CaptureBackend value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CaptureBackend>(value),
    );
  }
}

String _$captureBackendHash() => r'9a6772e9ed19d787f22d5621ad10ad50c81f8220';

@ProviderFor(database)
final databaseProvider = DatabaseProvider._();

final class DatabaseProvider
    extends $FunctionalProvider<RiderDatabase, RiderDatabase, RiderDatabase>
    with $Provider<RiderDatabase> {
  DatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'databaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$databaseHash();

  @$internal
  @override
  $ProviderElement<RiderDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RiderDatabase create(Ref ref) {
    return database(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RiderDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RiderDatabase>(value),
    );
  }
}

String _$databaseHash() => r'24ddfd5aa28504c922326196077e99c267285984';

@ProviderFor(photoFiles)
final photoFilesProvider = PhotoFilesProvider._();

final class PhotoFilesProvider
    extends $FunctionalProvider<PhotoFiles, PhotoFiles, PhotoFiles>
    with $Provider<PhotoFiles> {
  PhotoFilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoFilesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoFilesHash();

  @$internal
  @override
  $ProviderElement<PhotoFiles> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhotoFiles create(Ref ref) {
    return photoFiles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoFiles value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoFiles>(value),
    );
  }
}

String _$photoFilesHash() => r'95daba0ac1d19a38c849d1dcef446b7721925493';

@ProviderFor(uploadQueue)
final uploadQueueProvider = UploadQueueProvider._();

final class UploadQueueProvider
    extends $FunctionalProvider<UploadQueue, UploadQueue, UploadQueue>
    with $Provider<UploadQueue> {
  UploadQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'uploadQueueProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$uploadQueueHash();

  @$internal
  @override
  $ProviderElement<UploadQueue> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  UploadQueue create(Ref ref) {
    return uploadQueue(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UploadQueue value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UploadQueue>(value),
    );
  }
}

String _$uploadQueueHash() => r'7df12603d3ca4e89fe7b456da22cefbb2a5816e4';

@ProviderFor(waitingCount)
final waitingCountProvider = WaitingCountProvider._();

final class WaitingCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  WaitingCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waitingCountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waitingCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return waitingCount(ref);
  }
}

String _$waitingCountHash() => r'67c53c1d881ed025a42041d814cb96f653d1974e';

@ProviderFor(localItems)
final localItemsProvider = LocalItemsFamily._();

final class LocalItemsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LocalItem>>,
          List<LocalItem>,
          Stream<List<LocalItem>>
        >
    with $FutureModifier<List<LocalItem>>, $StreamProvider<List<LocalItem>> {
  LocalItemsProvider._({
    required LocalItemsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'localItemsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$localItemsHash();

  @override
  String toString() {
    return r'localItemsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<LocalItem>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<LocalItem>> create(Ref ref) {
    final argument = this.argument as String;
    return localItems(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LocalItemsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$localItemsHash() => r'45597834801c74ff6a2b1812284ff6b3f9b00b44';

final class LocalItemsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<LocalItem>>, String> {
  LocalItemsFamily._()
    : super(
        retry: null,
        name: r'localItemsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LocalItemsProvider call(String orderId) =>
      LocalItemsProvider._(argument: orderId, from: this);

  @override
  String toString() => r'localItemsProvider';
}

@ProviderFor(localPhoto)
final localPhotoProvider = LocalPhotoFamily._();

final class LocalPhotoProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  LocalPhotoProvider._({
    required LocalPhotoFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'localPhotoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$localPhotoHash();

  @override
  String toString() {
    return r'localPhotoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as String;
    return localPhoto(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LocalPhotoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$localPhotoHash() => r'46526b069557ccd6cf63a3cabdcf3bcc4571aa8e';

final class LocalPhotoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, String> {
  LocalPhotoFamily._()
    : super(
        retry: null,
        name: r'localPhotoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LocalPhotoProvider call(String photoId) =>
      LocalPhotoProvider._(argument: photoId, from: this);

  @override
  String toString() => r'localPhotoProvider';
}

/// Whether the signed-in account is an active rider. The last answer is kept so
/// a rider without signal can still open the app; the backend checks every call.

@ProviderFor(isRider)
final isRiderProvider = IsRiderProvider._();

/// Whether the signed-in account is an active rider. The last answer is kept so
/// a rider without signal can still open the app; the backend checks every call.

final class IsRiderProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether the signed-in account is an active rider. The last answer is kept so
  /// a rider without signal can still open the app; the backend checks every call.
  IsRiderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isRiderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isRiderHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return isRider(ref);
  }
}

String _$isRiderHash() => r'a7f31b5af383e4e0283b710037cb040362036484';

@ProviderFor(jobs)
final jobsProvider = JobsProvider._();

final class JobsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RiderJob>>,
          List<RiderJob>,
          FutureOr<List<RiderJob>>
        >
    with $FutureModifier<List<RiderJob>>, $FutureProvider<List<RiderJob>> {
  JobsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'jobsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$jobsHash();

  @$internal
  @override
  $FutureProviderElement<List<RiderJob>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RiderJob>> create(Ref ref) {
    return jobs(ref);
  }
}

String _$jobsHash() => r'8b67467fc12bb518cb732f8b36c411ff7c9ac4cc';

@ProviderFor(order)
final orderProvider = OrderFamily._();

final class OrderProvider
    extends
        $FunctionalProvider<
          AsyncValue<OrderDetail>,
          OrderDetail,
          FutureOr<OrderDetail>
        >
    with $FutureModifier<OrderDetail>, $FutureProvider<OrderDetail> {
  OrderProvider._({
    required OrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'orderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$orderHash();

  @override
  String toString() {
    return r'orderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<OrderDetail> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OrderDetail> create(Ref ref) {
    final argument = this.argument as String;
    return order(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$orderHash() => r'59439302f6222bdd3bab1657a22e71a9e6648394';

final class OrderFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<OrderDetail>, String> {
  OrderFamily._()
    : super(
        retry: null,
        name: r'orderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  OrderProvider call(String id) => OrderProvider._(argument: id, from: this);

  @override
  String toString() => r'orderProvider';
}

@ProviderFor(camera)
final cameraProvider = CameraProvider._();

final class CameraProvider
    extends $FunctionalProvider<CameraBuilder, CameraBuilder, CameraBuilder>
    with $Provider<CameraBuilder> {
  CameraProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraHash();

  @$internal
  @override
  $ProviderElement<CameraBuilder> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CameraBuilder create(Ref ref) {
    return camera(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraBuilder>(value),
    );
  }
}

String _$cameraHash() => r'4a4f49974fef01125afb13097d1d79afcf2c1257';

@ProviderFor(photoProcessor)
final photoProcessorProvider = PhotoProcessorProvider._();

final class PhotoProcessorProvider
    extends
        $FunctionalProvider<
          Future<Uint8List> Function(Uint8List),
          Future<Uint8List> Function(Uint8List),
          Future<Uint8List> Function(Uint8List)
        >
    with $Provider<Future<Uint8List> Function(Uint8List)> {
  PhotoProcessorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'photoProcessorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$photoProcessorHash();

  @$internal
  @override
  $ProviderElement<Future<Uint8List> Function(Uint8List)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<Uint8List> Function(Uint8List) create(Ref ref) {
    return photoProcessor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<Uint8List> Function(Uint8List) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Future<Uint8List> Function(Uint8List)>(value),
    );
  }
}

String _$photoProcessorHash() => r'f528370ca7e08993d091c332ac00fa152d828517';

/// Opens the phone or map app. False when nothing can open the link.

@ProviderFor(opener)
final openerProvider = OpenerProvider._();

/// Opens the phone or map app. False when nothing can open the link.

final class OpenerProvider
    extends
        $FunctionalProvider<
          Future<bool> Function(Uri),
          Future<bool> Function(Uri),
          Future<bool> Function(Uri)
        >
    with $Provider<Future<bool> Function(Uri)> {
  /// Opens the phone or map app. False when nothing can open the link.
  OpenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openerHash();

  @$internal
  @override
  $ProviderElement<Future<bool> Function(Uri)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<bool> Function(Uri) create(Ref ref) {
    return opener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<bool> Function(Uri) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<bool> Function(Uri)>(value),
    );
  }
}

String _$openerHash() => r'864c87722e6368e78256903154e7df150187c3bf';

/// What to collect at the door. Read from the server each time it is shown, so
/// an order paid online, or before a restart, is never collected twice.

@ProviderFor(amountDue)
final amountDueProvider = AmountDueFamily._();

/// What to collect at the door. Read from the server each time it is shown, so
/// an order paid online, or before a restart, is never collected twice.

final class AmountDueProvider
    extends $FunctionalProvider<AsyncValue<int>, int, FutureOr<int>>
    with $FutureModifier<int>, $FutureProvider<int> {
  /// What to collect at the door. Read from the server each time it is shown, so
  /// an order paid online, or before a restart, is never collected twice.
  AmountDueProvider._({
    required AmountDueFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'amountDueProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$amountDueHash();

  @override
  String toString() {
    return r'amountDueProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<int> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int> create(Ref ref) {
    final argument = this.argument as String;
    return amountDue(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AmountDueProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$amountDueHash() => r'905e5b12fed7b986f5c0dc065d4b7d1902c3f329';

/// What to collect at the door. Read from the server each time it is shown, so
/// an order paid online, or before a restart, is never collected twice.

final class AmountDueFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int>, String> {
  AmountDueFamily._()
    : super(
        retry: null,
        name: r'amountDueProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// What to collect at the door. Read from the server each time it is shown, so
  /// an order paid online, or before a restart, is never collected twice.

  AmountDueProvider call(String orderId) =>
      AmountDueProvider._(argument: orderId, from: this);

  @override
  String toString() => r'amountDueProvider';
}
