import 'package:flutter/foundation.dart';

import 'package:organization_app_starter/shared/services/local_storage_service.dart';
import 'package:organization_app_starter/features/notifications/models/notification_model.dart';

/// Persists the in-app notification list via [LocalStorageService].
///
/// Records stored as JSON string array under [_key], newest-first, capped at
/// [_maxItems]. All writes upsert by [NotificationModel.id] — idempotent across
/// foreground listener, Android background isolate, and iOS NSE delivery paths.
///
/// Every operation re-reads storage (the Android background isolate writes to
/// it too) and runs through the static [_queue], so concurrent writes can't
/// overwrite each other.
class NotificationsRepository {
  static const String _key = 'notifications.items.v1';
  static const int _maxItems = 100;

  static Future<void> _queue = Future.value();

  static Future<T> _serialized<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<List<NotificationModel>> _read() async {
    await LocalStorageService.reload();
    return _parse(await LocalStorageService.getStringList(_key));
  }

  Future<List<NotificationModel>> load() => _serialized(_read);

  /// Inserts or updates [item] by id, then persists. Returns the new list.
  Future<List<NotificationModel>> upsert(NotificationModel item) =>
      upsertAll([item]);

  /// Upserts many items in one pass (used when draining the iOS App Group queue).
  Future<List<NotificationModel>> upsertAll(List<NotificationModel> incoming) =>
      _serialized(() async {
        final items = await _read();
        for (final item in incoming) {
          final idx = items.indexWhere((e) => e.id == item.id);
          if (idx >= 0) {
            // Keep the original receivedAt so re-delivery doesn't reorder it.
            items[idx] = item.copyWith(
              read: item.read || items[idx].read,
              receivedAt: items[idx].receivedAt,
            );
          } else {
            items.add(item);
          }
        }
        return _persist(items);
      });

  Future<List<NotificationModel>> markRead(String id) =>
      _serialized(() async {
        final items = await _read();
        final idx = items.indexWhere((e) => e.id == id);
        if (idx >= 0) items[idx] = items[idx].copyWith(read: true);
        return _persist(items);
      });

  Future<List<NotificationModel>> markAllRead() => _serialized(() async {
        final items =
            (await _read()).map((e) => e.copyWith(read: true)).toList();
        return _persist(items);
      });

  Future<void> clear() => _serialized(() async {
        await LocalStorageService.setStringList(_key, []);
      });

  List<NotificationModel> _parse(List<String>? raw) {
    final items = <NotificationModel>[];
    for (final s in raw ?? const []) {
      try {
        items.add(NotificationModel.fromJson(s));
      } catch (e) {
        debugPrint('[NotificationsRepository] Skipping corrupt entry: $e');
      }
    }
    return items;
  }

  Future<List<NotificationModel>> _persist(List<NotificationModel> items) async {
    items.sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    final capped =
        items.length > _maxItems ? items.sublist(0, _maxItems) : items;
    await LocalStorageService.setStringList(
        _key, capped.map((e) => e.toJson()).toList());
    return capped;
  }
}
