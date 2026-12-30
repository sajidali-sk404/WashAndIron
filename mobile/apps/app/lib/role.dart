import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'role.g.dart';

/// Who is signed in and their staff role (null for a customer). Asked again on
/// resume, so a role the owner removes stops showing. The last answer is kept so
/// a rider without signal can still open the app; the backend checks every call.
@Riverpod(keepAlive: true)
Future<({String user, StaffRole? role})?> account(Ref ref) async {
  final user = ref.watch(userIdProvider.select((u) => u.value));
  ref.watch(resumeProvider);
  if (user == null) return null;
  final store = ref.watch(localStoreProvider);
  try {
    final role = await ref.watch(authRepositoryProvider).staffRole();
    await store.write('role', '$user|${role?.wire ?? ''}');
    return (user: user, role: role);
  } on AppError catch (error) {
    final saved = store.read('role')?.split('|');
    if (error.isNetwork && saved != null && saved.first == user) {
      final role = saved.last.isEmpty ? null : StaffRole.parse(saved.last);
      return (user: user, role: role);
    }
    rethrow;
  }
}
