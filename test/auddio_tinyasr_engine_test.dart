import 'package:auddio_tinyasr_engine/auddio_tinyasr_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseTinyAsrWordsJson', () {
    test('parses word timestamps and join flags', () {
      const raw =
          '[{"text":"Hello,","start":0.52,"end":0.9},{"text":"\\n","start":0.9,"end":0.9,"join":true},{"text":"world.","start":1.0,"end":1.45}]';
      final words = parseTinyAsrWordsJson(raw);

      expect(words, hasLength(3));
      expect(words[0].text, 'Hello,');
      expect(words[0].startMs, 520);
      expect(words[0].endMs, 900);
      expect(words[0].join, isFalse);

      expect(words[1].text, '\n');
      expect(words[1].join, isTrue);

      expect(words[2].text, 'world.');
      expect(words[2].startMs, 1000);
      expect(words[2].endMs, 1450);
    });

    test('clamps endMs to startMs when inverted', () {
      final words = parseTinyAsrWordsJson(
        '[{"text":"Oops","start":2.0,"end":1.5}]',
      );
      expect(words.single.startMs, 2000);
      expect(words.single.endMs, 2000);
    });

    test('returns empty list for non-list JSON', () {
      expect(parseTinyAsrWordsJson('{}'), isEmpty);
    });
  });
}
