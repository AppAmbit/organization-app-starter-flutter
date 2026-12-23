import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organization_app_starter/app/app_providers.dart';
import 'package:organization_app_starter/features/auth/data/auth_repository.dart';
import 'package:organization_app_starter/features/auth/models/user_model.dart';
import 'package:organization_app_starter/features/auth/providers/auth_providers.dart';
import 'package:organization_app_starter/features/notifications/data/notifications_repository.dart';
import 'package:organization_app_starter/features/notifications/models/notification_model.dart';
import 'package:organization_app_starter/features/notifications/providers/notifications_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _alice = AuthUser(id: 1, name: 'Alice', email: 'a@x.com');
const _bob = AuthUser(id: 2, name: 'Bob', email: 'b@x.com');

/// In-memory AuthRepository: no AppAmbitDb / secure storage calls.
class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({this.restored, this.validation});

  final AuthUser? restored;
  final Completer<bool>? validation;
  bool remoteValid = true;
  int clearLocalCalls = 0;

  @override
  Future<({AuthUser user, Future<bool> onInvalidated})?>
  restoreSession() async {
    if (restored == null) return null;
    return (user: restored!, onInvalidated: validation!.future);
  }

  @override
  Future<AuthUser> login(String email, String password) async =>
      email == _bob.email ? _bob : _alice;

  @override
  Future<void> logout() => NotificationsRepository().clear();

  @override
  Future<void> clearLocalSessionOnly() async {
    clearLocalCalls++;
    await NotificationsRepository().clear();
  }

  @override
  Future<bool> validateCurrentSession() async => remoteValid;
}

ProviderContainer _container(_FakeAuthRepository repo) {
  final c = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
  );
  addTearDown(c.dispose);
  // Keep auto-disposable providers alive for the duration of the test.
  c.listen(authStateProvider, (_, _) {});
  c.listen(notificationsProvider, (_, _) {});
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'late invalidation of an old session does not log out the new user',
    () async {
      final validation = Completer<bool>();
      final repo = _FakeAuthRepository(
        restored: _alice,
        validation: validation,
      );
      final c = _container(repo);

      expect(await c.read(authStateProvider.future), _alice);

      // Alice logs out and Bob logs in before Alice's remote check finishes.
      await c.read(authStateProvider.notifier).logout();
      await c.read(authStateProvider.notifier).login(_bob.email, 'pw');

      validation.complete(false);
      await pumpEventQueue();

      expect(c.read(authStateProvider).value, _bob);
      expect(c.read(authSessionEventProvider), isNull);
      expect(repo.clearLocalCalls, 0);
    },
  );

  test(
    'invalidation of the current session logs out and emits the event',
    () async {
      final validation = Completer<bool>();
      final repo = _FakeAuthRepository(
        restored: _alice,
        validation: validation,
      );
      final c = _container(repo);
      await c.read(authStateProvider.future);

      validation.complete(false);
      await pumpEventQueue();

      expect(c.read(authStateProvider).value, isNull);
      expect(
        c.read(authSessionEventProvider),
        AuthSessionEvent.remotelyInvalidated,
      );
      expect(repo.clearLocalCalls, 1);
    },
  );

  test(
    'logout resets UI state and drops the previous user\'s notifications',
    () async {
      final repo = _FakeAuthRepository();
      final c = _container(repo);
      await c.read(authStateProvider.future);
      await c.read(authStateProvider.notifier).login(_alice.email, 'pw');

      await c.read(notificationsProvider.future);
      await c
          .read(notificationsProvider.notifier)
          .add(
            const NotificationModel(
              id: 'secret',
              title: 'For Alice',
              message: '',
              receivedAt: 1,
            ),
          );
      c.read(selectedTabIndexProvider.notifier).select(3);
      c.read(bottomBarVisibleProvider.notifier).hide();
      c.read(settingsVisibleProvider.notifier).show();

      await c.read(authStateProvider.notifier).logout();
      await c.read(authStateProvider.notifier).login(_bob.email, 'pw');

      expect(await c.read(notificationsProvider.future), isEmpty);
      expect(c.read(selectedTabIndexProvider), 0);
      expect(c.read(bottomBarVisibleProvider), isTrue);
      expect(c.read(settingsVisibleProvider), isFalse);
    },
  );

  test('resume check ignores a stale result after the user changed', () async {
    final repo = _FakeAuthRepository()..remoteValid = false;
    final c = _container(repo);
    await c.read(authStateProvider.future);
    await c.read(authStateProvider.notifier).login(_alice.email, 'pw');

    final check = c.read(authStateProvider.notifier).checkSessionOnResume();
    // Switch user while the check is in flight.
    await c.read(authStateProvider.notifier).login(_bob.email, 'pw');
    await check;

    expect(c.read(authStateProvider).value, _bob);
  });
}
