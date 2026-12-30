// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'role.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Who is signed in and their staff role (null for a customer). Asked again on
/// resume, so a role the owner removes stops showing. The last answer is kept so
/// a rider without signal can still open the app; the backend checks every call.

@ProviderFor(account)
final accountProvider = AccountProvider._();

/// Who is signed in and their staff role (null for a customer). Asked again on
/// resume, so a role the owner removes stops showing. The last answer is kept so
/// a rider without signal can still open the app; the backend checks every call.

final class AccountProvider
    extends
        $FunctionalProvider<
          AsyncValue<({StaffRole? role, String user})?>,
          ({StaffRole? role, String user})?,
          FutureOr<({StaffRole? role, String user})?>
        >
    with
        $FutureModifier<({StaffRole? role, String user})?>,
        $FutureProvider<({StaffRole? role, String user})?> {
  /// Who is signed in and their staff role (null for a customer). Asked again on
  /// resume, so a role the owner removes stops showing. The last answer is kept so
  /// a rider without signal can still open the app; the backend checks every call.
  AccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountHash();

  @$internal
  @override
  $FutureProviderElement<({StaffRole? role, String user})?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({StaffRole? role, String user})?> create(Ref ref) {
    return account(ref);
  }
}

String _$accountHash() => r'eba865b6144da7a96dfed99a4c40be21bd4148e6';
