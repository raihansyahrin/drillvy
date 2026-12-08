import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> _translationKeys(Map<String, dynamic> arb) {
  return arb.keys.where((key) => !key.startsWith('@')).toSet();
}

Set<String> _placeholderNames(Map<String, dynamic> arb, String key) {
  final metadata = arb['@$key'];
  if (metadata is! Map<String, dynamic>) {
    return const <String>{};
  }
  final placeholders = metadata['placeholders'];
  if (placeholders is! Map<String, dynamic>) {
    return const <String>{};
  }
  return placeholders.keys.toSet();
}

void main() {
  test('id and en arb files define the same keys and placeholders', () {
    final enFile = File('lib/l10n/app_en.arb');
    final idFile = File('lib/l10n/app_id.arb');

    expect(enFile.existsSync(), isTrue);
    expect(idFile.existsSync(), isTrue);

    final enMap =
        jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;
    final idMap =
        jsonDecode(idFile.readAsStringSync()) as Map<String, dynamic>;

    final enKeys = _translationKeys(enMap);
    final idKeys = _translationKeys(idMap);

    expect(enKeys, isNotEmpty);
    expect(idKeys, equals(enKeys));

    for (final key in enKeys) {
      expect(
        _placeholderNames(idMap, key),
        equals(_placeholderNames(enMap, key)),
        reason: 'Placeholders for "$key" must match between en and id',
      );
    }
  });
}
