// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(deskOrders)
final deskOrdersProvider = DeskOrdersFamily._();

final class DeskOrdersProvider
    extends
        $FunctionalProvider<
          AsyncValue<({bool more, List<DeskOrder> orders})>,
          ({bool more, List<DeskOrder> orders}),
          FutureOr<({bool more, List<DeskOrder> orders})>
        >
    with
        $FutureModifier<({bool more, List<DeskOrder> orders})>,
        $FutureProvider<({bool more, List<DeskOrder> orders})> {
  DeskOrdersProvider._({
    required DeskOrdersFamily super.from,
    required OrderFilter super.argument,
  }) : super(
         retry: null,
         name: r'deskOrdersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$deskOrdersHash();

  @override
  String toString() {
    return r'deskOrdersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<({bool more, List<DeskOrder> orders})> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({bool more, List<DeskOrder> orders})> create(Ref ref) {
    final argument = this.argument as OrderFilter;
    return deskOrders(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DeskOrdersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$deskOrdersHash() => r'1bae1d73d567f6698d53945ba939c7e5ddf606cd';

final class DeskOrdersFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<({bool more, List<DeskOrder> orders})>,
          OrderFilter
        > {
  DeskOrdersFamily._()
    : super(
        retry: null,
        name: r'deskOrdersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  DeskOrdersProvider call(OrderFilter filter) =>
      DeskOrdersProvider._(argument: filter, from: this);

  @override
  String toString() => r'deskOrdersProvider';
}

@ProviderFor(board)
final boardProvider = BoardProvider._();

final class BoardProvider
    extends
        $FunctionalProvider<
          AsyncValue<({List<DeskOrder> orders, List<Rider> riders})>,
          ({List<DeskOrder> orders, List<Rider> riders}),
          FutureOr<({List<DeskOrder> orders, List<Rider> riders})>
        >
    with
        $FutureModifier<({List<DeskOrder> orders, List<Rider> riders})>,
        $FutureProvider<({List<DeskOrder> orders, List<Rider> riders})> {
  BoardProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'boardProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$boardHash();

  @$internal
  @override
  $FutureProviderElement<({List<DeskOrder> orders, List<Rider> riders})>
  $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<({List<DeskOrder> orders, List<Rider> riders})> create(Ref ref) {
    return board(ref);
  }
}

String _$boardHash() => r'e237dd5a70f28f9a51f50c946f62e1b85b26fd4f';

@ProviderFor(deskOrder)
final deskOrderProvider = DeskOrderFamily._();

final class DeskOrderProvider
    extends
        $FunctionalProvider<
          AsyncValue<DeskDetail>,
          DeskDetail,
          FutureOr<DeskDetail>
        >
    with $FutureModifier<DeskDetail>, $FutureProvider<DeskDetail> {
  DeskOrderProvider._({
    required DeskOrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'deskOrderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$deskOrderHash();

  @override
  String toString() {
    return r'deskOrderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<DeskDetail> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DeskDetail> create(Ref ref) {
    final argument = this.argument as String;
    return deskOrder(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DeskOrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$deskOrderHash() => r'9aba6508bbfe7bb759ae9b928782fe9f929034e8';

final class DeskOrderFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<DeskDetail>, String> {
  DeskOrderFamily._()
    : super(
        retry: null,
        name: r'deskOrderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  DeskOrderProvider call(String id) =>
      DeskOrderProvider._(argument: id, from: this);

  @override
  String toString() => r'deskOrderProvider';
}

@ProviderFor(customers)
final customersProvider = CustomersFamily._();

final class CustomersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CustomerSummary>>,
          List<CustomerSummary>,
          FutureOr<List<CustomerSummary>>
        >
    with
        $FutureModifier<List<CustomerSummary>>,
        $FutureProvider<List<CustomerSummary>> {
  CustomersProvider._({
    required CustomersFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'customersProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$customersHash();

  @override
  String toString() {
    return r'customersProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<CustomerSummary>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CustomerSummary>> create(Ref ref) {
    final argument = this.argument as String;
    return customers(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CustomersProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$customersHash() => r'e4792346854ce3f5a911af7129592b59440cf0a6';

final class CustomersFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<CustomerSummary>>, String> {
  CustomersFamily._()
    : super(
        retry: null,
        name: r'customersProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CustomersProvider call(String search) =>
      CustomersProvider._(argument: search, from: this);

  @override
  String toString() => r'customersProvider';
}

@ProviderFor(reports)
final reportsProvider = ReportsFamily._();

final class ReportsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BranchReport>>,
          List<BranchReport>,
          FutureOr<List<BranchReport>>
        >
    with
        $FutureModifier<List<BranchReport>>,
        $FutureProvider<List<BranchReport>> {
  ReportsProvider._({
    required ReportsFamily super.from,
    required (String, String) super.argument,
  }) : super(
         retry: null,
         name: r'reportsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reportsHash();

  @override
  String toString() {
    return r'reportsProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<BranchReport>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BranchReport>> create(Ref ref) {
    final argument = this.argument as (String, String);
    return reports(ref, argument.$1, argument.$2);
  }

  @override
  bool operator ==(Object other) {
    return other is ReportsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reportsHash() => r'1fc68f741b54550127e5989812571f23ed19fd98';

final class ReportsFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<BranchReport>>,
          (String, String)
        > {
  ReportsFamily._()
    : super(
        retry: null,
        name: r'reportsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ReportsProvider call(String from, String to) =>
      ReportsProvider._(argument: (from, to), from: this);

  @override
  String toString() => r'reportsProvider';
}

@ProviderFor(floorQueue)
final floorQueueProvider = FloorQueueProvider._();

final class FloorQueueProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FloorEntry>>,
          List<FloorEntry>,
          FutureOr<List<FloorEntry>>
        >
    with $FutureModifier<List<FloorEntry>>, $FutureProvider<List<FloorEntry>> {
  FloorQueueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'floorQueueProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$floorQueueHash();

  @$internal
  @override
  $FutureProviderElement<List<FloorEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FloorEntry>> create(Ref ref) {
    return floorQueue(ref);
  }
}

String _$floorQueueHash() => r'a10d6f0632f96ccbba68f46af67b5b94ff2b45d6';

@ProviderFor(floorOrder)
final floorOrderProvider = FloorOrderFamily._();

final class FloorOrderProvider
    extends
        $FunctionalProvider<
          AsyncValue<FloorOrder>,
          FloorOrder,
          FutureOr<FloorOrder>
        >
    with $FutureModifier<FloorOrder>, $FutureProvider<FloorOrder> {
  FloorOrderProvider._({
    required FloorOrderFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'floorOrderProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$floorOrderHash();

  @override
  String toString() {
    return r'floorOrderProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FloorOrder> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<FloorOrder> create(Ref ref) {
    final argument = this.argument as String;
    return floorOrder(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FloorOrderProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$floorOrderHash() => r'3b28f2fa12874fe845d3256718ee10d1992ac6a3';

final class FloorOrderFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FloorOrder>, String> {
  FloorOrderFamily._()
    : super(
        retry: null,
        name: r'floorOrderProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FloorOrderProvider call(String id) =>
      FloorOrderProvider._(argument: id, from: this);

  @override
  String toString() => r'floorOrderProvider';
}

@ProviderFor(priceSettings)
final priceSettingsProvider = PriceSettingsProvider._();

final class PriceSettingsProvider
    extends
        $FunctionalProvider<
          AsyncValue<PriceSettings>,
          PriceSettings,
          FutureOr<PriceSettings>
        >
    with $FutureModifier<PriceSettings>, $FutureProvider<PriceSettings> {
  PriceSettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'priceSettingsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$priceSettingsHash();

  @$internal
  @override
  $FutureProviderElement<PriceSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PriceSettings> create(Ref ref) {
    return priceSettings(ref);
  }
}

String _$priceSettingsHash() => r'7ae5f9fd80b8ea6f8de18986f32e89b532f6f9f8';

@ProviderFor(places)
final placesProvider = PlacesProvider._();

final class PlacesProvider
    extends
        $FunctionalProvider<
          AsyncValue<PlacesSettings>,
          PlacesSettings,
          FutureOr<PlacesSettings>
        >
    with $FutureModifier<PlacesSettings>, $FutureProvider<PlacesSettings> {
  PlacesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'placesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$placesHash();

  @$internal
  @override
  $FutureProviderElement<PlacesSettings> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PlacesSettings> create(Ref ref) {
    return places(ref);
  }
}

String _$placesHash() => r'db0e80edec5809fe0e0468dfd1b87251e89fae1b';

@ProviderFor(team)
final teamProvider = TeamProvider._();

final class TeamProvider
    extends $FunctionalProvider<AsyncValue<Team>, Team, FutureOr<Team>>
    with $FutureModifier<Team>, $FutureProvider<Team> {
  TeamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'teamProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$teamHash();

  @$internal
  @override
  $FutureProviderElement<Team> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Team> create(Ref ref) {
    return team(ref);
  }
}

String _$teamHash() => r'6536441b83ab77a7b3c3c0b4029942f09f10c1d2';

/// A picture from the phone's gallery, for the catalogue only. Pickup photos
/// come from the camera and nowhere else. Null when nothing was chosen.

@ProviderFor(cataloguePicture)
final cataloguePictureProvider = CataloguePictureProvider._();

/// A picture from the phone's gallery, for the catalogue only. Pickup photos
/// come from the camera and nowhere else. Null when nothing was chosen.

final class CataloguePictureProvider
    extends
        $FunctionalProvider<
          Future<Uint8List?> Function(),
          Future<Uint8List?> Function(),
          Future<Uint8List?> Function()
        >
    with $Provider<Future<Uint8List?> Function()> {
  /// A picture from the phone's gallery, for the catalogue only. Pickup photos
  /// come from the camera and nowhere else. Null when nothing was chosen.
  CataloguePictureProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cataloguePictureProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cataloguePictureHash();

  @$internal
  @override
  $ProviderElement<Future<Uint8List?> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<Uint8List?> Function() create(Ref ref) {
    return cataloguePicture(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<Uint8List?> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<Uint8List?> Function()>(
        value,
      ),
    );
  }
}

String _$cataloguePictureHash() => r'5b165039829e389c4c91cf923b4b1089316a5d9b';

/// Every change staff can make. The backend checks each one again.

@ProviderFor(StaffActions)
final staffActionsProvider = StaffActionsProvider._();

/// Every change staff can make. The backend checks each one again.
final class StaffActionsProvider extends $NotifierProvider<StaffActions, void> {
  /// Every change staff can make. The backend checks each one again.
  StaffActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'staffActionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$staffActionsHash();

  @$internal
  @override
  StaffActions create() => StaffActions();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$staffActionsHash() => r'947e2dffdaad70807cdad999227186a436f6e845';

/// Every change staff can make. The backend checks each one again.

abstract class _$StaffActions extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
