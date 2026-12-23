import 'package:appambit_sdk_push_notifications/appambit_sdk_push_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organization_app_starter/features/notifications/models/notification_model.dart';

String _id(String title, String body, {String? route, String? contentId}) {
  final data = <String, String>{'route': ?route, 'content_id': ?contentId};
  return NotificationModel.fromPush(
    PushNotificationData(title: title, body: body, data: data),
  ).id;
}

void main() {
  // Expected values were produced by running the exact Swift algorithm from
  // ios/OrganizationAppServerNse/NotificationService.swift (`String.utf8`).
  group('contentFallbackId matches the iOS NSE', () {
    test('ASCII', () {
      expect(_id('Hello', 'World'), 'auto_2d66c615');
    });

    test('accents and ñ', () {
      expect(
        _id(
          'Promoción',
          '¡Nueva campaña de ñandú!',
          route: 'content_detail',
          contentId: 'abc-123',
        ),
        'auto_1f137f93',
      );
    });

    test('emoji', () {
      expect(
        _id('🔥 Oferta', 'Ahorra 50% 🎉', contentId: 'x'),
        'auto_81b9f7a7',
      );
    });
  });

  test('notification_id from the backend wins over the fallback', () {
    final model = NotificationModel.fromPush(
      const PushNotificationData(
        title: 'T',
        body: 'B',
        data: {'notification_id': ' n-1 '},
      ),
    );
    expect(model.id, 'n-1');
  });
}
