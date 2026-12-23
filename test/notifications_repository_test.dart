import 'package:flutter_test/flutter_test.dart';
import 'package:organization_app_starter/features/notifications/data/notifications_repository.dart';
import 'package:organization_app_starter/features/notifications/models/notification_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

NotificationModel _n(String id, {int at = 0, bool read = false}) =>
    NotificationModel(
      id: id,
      title: id,
      message: '',
      receivedAt: at,
      read: read,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('concurrent upserts are all persisted (no lost update)', () async {
    final a = NotificationsRepository();
    final b = NotificationsRepository();
    await Future.wait([
      for (var i = 0; i < 20; i++) (i.isEven ? a : b).upsert(_n('n$i', at: i)),
      a.markRead('n0'),
    ]);
    final items = await a.load();
    expect(items.length, 20);
    expect(items.first.id, 'n19', reason: 'newest first');
  });

  test('re-delivery keeps original receivedAt and read flag', () async {
    final repo = NotificationsRepository();
    await repo.upsert(_n('x', at: 100));
    await repo.markRead('x');
    final items = await repo.upsert(_n('x', at: 999));
    expect(items.single.receivedAt, 100);
    expect(items.single.read, isTrue);
  });

  test('a failing operation does not block the queue', () async {
    final repo = NotificationsRepository();
    SharedPreferences.setMockInitialValues({
      'flutter.notifications.items.v1': <String>['not json'],
    });
    // Corrupt entries are skipped, not thrown.
    expect(await repo.load(), isEmpty);
    await repo.upsert(_n('ok'));
    expect((await repo.load()).single.id, 'ok');
  });

  test('clear empties the list', () async {
    final repo = NotificationsRepository();
    await repo.upsertAll([_n('a'), _n('b')]);
    await repo.clear();
    expect(await repo.load(), isEmpty);
  });
}
