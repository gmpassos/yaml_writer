import 'dart:convert';
import 'dart:math';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_writer/yaml_writer.dart';

/// All the combinations of configurations that affect how strings are written.
final _allWriters = [
  for (final quoteStyle in QuoteStyle.values)
    for (final forceQuotedString in [true, false])
      for (final indentSize in [1, 2, 4])
        YamlWriter.config(
          config: YamlWriterConfig(
            quoteStyle: quoteStyle,
            forceQuotedString: forceQuotedString,
            indentSize: indentSize,
          ),
        ),
];

/// Checks that [text] is read back unchanged in each position of a document
/// where a string can be: the whole document, a value, a list item and a key.
void _checkRoundTrip(YamlWriter writer, String text) {
  final documents = [
    text,
    {
      'value': text,
      'list': [
        text,
        [text],
        {text: text},
      ],
      'map': {
        text: {text: 1}
      },
      'end': true,
    },
  ];

  for (final document in documents) {
    final written = writer.write(document);

    final config = writer.config;
    final reason = 'text: ${jsonEncode(text)} ; '
        'quoteStyle: ${config.quoteStyle.name} ; '
        'forceQuotedString: ${config.forceQuotedString} ; '
        'indentSize: ${config.indentSize} ; '
        'written: ${jsonEncode(written)}';

    final Object? parsed;
    try {
      parsed = loadYaml(written);
    } on YamlException catch (e) {
      fail('Invalid YAML> $reason\n$e');
    }

    expect(parsed, equals(document), reason: reason);
  }
}

String _parseYamlString(String text) {
  final result = loadYaml(text);
  return result as String;
}

void _check(YamlWriter writer, String text) {
  final written = writer.write(text);
  final parsedWritten = _parseYamlString(written);
  // print("-------------------");
  // print("Expected: $text");
  // print("Written: $written");
  // print("Parsed: $parsedWritten");
  expect(
    parsedWritten,
    equals(text),
  );
}

void main() {
  group('Escape characters', () {
    test("Check keys", () {
      final map = {
        for (final key in [
          'plain key', 'a:b', 'https://dart.dev', '/users/{id}', //
          '', ' a ', '#general', 'ratio #1', '*.dart', '@types', 'a: b',
          '- a', '--- a', '[a]', '"a"', "'a'", '!a', r'\', 'a\nb', 'a\r\nb',
          '1', '1e5', 'true', 'null',
        ])
          key: {key: key.length}
      };

      for (final quoteStyle in QuoteStyle.values) {
        final writer =
            YamlWriter.config(config: YamlWriterConfig(quoteStyle: quoteStyle));
        expect(loadYaml(writer.write(map)), equals(map));
      }
    });

    test("Check round trip", () {
      const texts = [
        // Line breaks at the end:
        'a\n', 'a\n\n', 'a\n\n\n', 'a\nb\n\n', '\n', '\n\n',
        // Spaces and tabs around line breaks:
        ' a\nb', '\na', '\n a\nb', '\n  \na', '  \n', 'a\n ', 'a\n  \nb',
        'a\n b', '\ta\nb', 'a\n\t\nb',
        // Other line breaks:
        'a\rb', 'a\r\nb', 'a\r\nb\r\n', 'a\x85b', 'a\u2028b', 'a\u2029b',
        // Lines with a special meaning outside of a block:
        '---\na', '...\na', 'a\n---\nb', 'a\n...', '#a\nb', '%a\nb',
        // Characters that are not allowed in a document:
        'a\x00b', 'a\x08b', 'a\x1Bb', 'a\x7Fb', '\uFEFFa', 'a\uFFFEb',
        'a\nb\x00', "it's\x00", r'\ and "' '\x00',
        // Read as other types:
        '1e5', '+1', '1.', '0x1F', '0o17', '0o 7', '0o+7', '.inf', '-.INF',
        '.nan', 'True', 'NULL', '~',
        // Printable characters that don't need an escape:
        'a\tb', '\u{1F600}', '你好', 'a\u00A0b',
      ];

      for (final writer in _allWriters) {
        for (final text in texts) {
          _checkRoundTrip(writer, text);
        }
      }
    });

    test("Check round trip of random strings", () {
      // Characters with a special meaning in YAML, or in numbers and literals.
      const chars = ' \n\t\r#:-?*&!|>\'"%@`{}[],~.0123789eExoab+\\=<'
          '\x00\x1B\x7F\x85\u2028\uFEFF\u00E9\u00A0你';

      // Fixed seed, to be able to reproduce a failure.
      final random = Random(42);

      for (var i = 0; i < 5000; i++) {
        final text = [
          for (var length = 1 + random.nextInt(8); length > 0; length--)
            chars[random.nextInt(chars.length)]
        ].join();

        _checkRoundTrip(_allWriters[i % _allWriters.length], text);
      }
    });

    test("Check long sequences of spaces and line breaks", () {
      // Takes some milliseconds, but many seconds if the time is quadratic.
      final stopwatch = Stopwatch()..start();

      for (final sequence in [' ' * 30000, '\r\n' * 15000, '\n' * 30000]) {
        final text = 'a${sequence}b';
        YamlWriter.config().write({text: text});
      }

      expect(stopwatch.elapsed, lessThan(Duration(seconds: 5)));
    });

    test("Check escape", () {
      void checkEscape(YamlWriter writer) {
        _check(writer, r'I have slash \ here');
        _check(writer, r'I have slash and double quote \" here');
        _check(
            writer, r"""I have both single quote ' and double quote " here""");
        _check(writer, "I have a table \t here");
      }

      checkEscape(YamlWriter.config(
        config: YamlWriterConfig(
          quoteStyle: QuoteStyle.doubleQuote,
          forceQuotedString: true,
        ),
      ));

      checkEscape(YamlWriter.config(
        config: YamlWriterConfig(
          quoteStyle: QuoteStyle.singleQuote,
          forceQuotedString: true,
        ),
      ));

      checkEscape(YamlWriter.config(
        config: YamlWriterConfig(
          quoteStyle: QuoteStyle.singleQuote,
          forceQuotedString: false,
        ),
      ));

      checkEscape(YamlWriter.config(
        config: YamlWriterConfig(
          quoteStyle: QuoteStyle.doubleQuote,
          forceQuotedString: false,
        ),
      ));
    });
  });
}
