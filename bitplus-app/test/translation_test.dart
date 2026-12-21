import 'dart:io';

import 'package:bitplus/utils/translation/languages.dart';
import 'package:bitplus/utils/translation/translation_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final translations = TranslationFile().keys;

  test('every language has a translation map', () {
    for (final language in AppLanguages.all) {
      expect(translations, contains(language.locale.toString()));
    }
  });

  test('Somali and Arabic cover every text', () {
    final somali = translations['so_SO']!.keys.toSet();
    final arabic = translations['ar_SA']!.keys.toSet();
    expect(translations['en_US']!.keys.toSet().difference(somali), isEmpty);
    expect(somali.difference(arabic), isEmpty);
    expect(arabic.difference(somali), isEmpty);
  });

  test('every text used on a screen is translated', () {
    final used = RegExp(r'''("[^"$\n]+"|'[^'$\n]+')\s*\.tr(?:Params)?\b''');
    final missing = <String>{};
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final match in used.allMatches(file.readAsStringSync())) {
        final key = match[1]!.substring(1, match[1]!.length - 1);
        if (!translations['so_SO']!.containsKey(key)) missing.add(key);
      }
    }
    expect(missing, isEmpty);
  });
}
