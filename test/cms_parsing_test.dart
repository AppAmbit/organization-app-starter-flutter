import 'package:flutter_test/flutter_test.dart';
import 'package:organization_app_starter/features/home/models/_cms_map_utils.dart';
import 'package:organization_app_starter/features/home/models/content_detail.dart';

void main() {
  group('parseCmsColor', () {
    test(
      '#RRGGBB is opaque',
      () => expect(parseCmsColor('#FF0000'), 0xFFFF0000),
    );
    test('#RGB expands', () => expect(parseCmsColor('#fff'), 0xFFFFFFFF));
    test(
      '#RRGGBBAA uses CSS order (alpha last)',
      () => expect(parseCmsColor('#FF000080'), 0x80FF0000),
    );
    test('invalid values return null', () {
      expect(parseCmsColor(null), isNull);
      expect(parseCmsColor('red'), isNull);
      expect(parseCmsColor('#GGGGGG'), isNull);
      expect(parseCmsColor('#12345'), isNull);
    });
  });

  test('httpUrlOrNull rejects raw filenames', () {
    expect(httpUrlOrNull('photo.jpg'), isNull);
    expect(httpUrlOrNull(' https://x.com/a.png '), 'https://x.com/a.png');
  });

  test('cmsFallbackId is stable across fetches when id is missing', () {
    final map = {'title': 'Hi', 'image_url': 'https://x/y.png'};
    expect(cmsFallbackId(map), cmsFallbackId(Map.of(map)));
    expect(cmsFallbackId({'id': 7}), '7');
    expect(cmsFallbackId({'id': '', 'lookup_key': 'k'}), 'k');
  });
}
