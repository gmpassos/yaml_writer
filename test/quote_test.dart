import 'package:test/test.dart';
import 'package:yaml_writer/src/node.dart';

void main() {
  group('Unquoted', () {
    test("simple text", () {
      expect(StringNode.isValidUnquotedString("foo"), isTrue);
      expect(StringNode.isValidUnquotedString("FOO"), isTrue);
      expect(StringNode.isValidUnquotedString("foo-bar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo bar"), isTrue);
    });

    test("numbers", () {
      // numbers are invalid because yaml would consider them as numbers other than strings
      expect(StringNode.isValidUnquotedString("1"), isFalse);
      expect(StringNode.isValidUnquotedString("1.5"), isFalse);
      expect(StringNode.isValidUnquotedString("-1"), isFalse);
      expect(StringNode.isValidUnquotedString("-1.5"), isFalse);
      expect(StringNode.isValidUnquotedString("+1"), isFalse);
      expect(StringNode.isValidUnquotedString("12e4567"), isFalse);
      expect(StringNode.isValidUnquotedString("0x1F"), isFalse);
      expect(StringNode.isValidUnquotedString("0o17"), isFalse);
      expect(StringNode.isValidUnquotedString("-.inf"), isFalse);
      expect(StringNode.isValidUnquotedString(".nan"), isFalse);
      expect(StringNode.isValidUnquotedString("1.2.3"), isTrue);
      expect(StringNode.isValidUnquotedString("12e"), isTrue);
    });

    test("i18n", () {
      // Good for translated strings
      expect(StringNode.isValidUnquotedString("Hello"), isTrue);
      expect(StringNode.isValidUnquotedString("你好"), isTrue);
      expect(StringNode.isValidUnquotedString("こんにちは"), isTrue);
      expect(StringNode.isValidUnquotedString("Bonjour"), isTrue);
    });

    test("at sign", () {
      expect(StringNode.isValidUnquotedString("@foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo@bar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo @ bar"), isTrue);
    });

    test("quotes, exclamation mark and backtick", () {
      for (final char in ['"', "'", '!', '`']) {
        expect(StringNode.isValidUnquotedString("${char}foo"), isFalse);
        expect(StringNode.isValidUnquotedString("foo$char"), isTrue);
      }
    });

    test("question mark", () {
      expect(StringNode.isValidUnquotedString("?foo"), isTrue);
    });

    test("dash", () {
      expect(StringNode.isValidUnquotedString("-foo"), isTrue);
      expect(StringNode.isValidUnquotedString("-"), isFalse);
      expect(StringNode.isValidUnquotedString("- "), isFalse);
      expect(StringNode.isValidUnquotedString("foo-"), isTrue);
      expect(StringNode.isValidUnquotedString("foo-bar"), isTrue);
    });

    test("brackets", () {
      expect(StringNode.isValidUnquotedString("[foo"), isFalse);
      expect(StringNode.isValidUnquotedString("["), isFalse);
      expect(StringNode.isValidUnquotedString("[ foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo["), isTrue);
      expect(StringNode.isValidUnquotedString("foo ["), isTrue);

      expect(StringNode.isValidUnquotedString("{foo"), isFalse);
      expect(StringNode.isValidUnquotedString("{"), isFalse);
      expect(StringNode.isValidUnquotedString("{ foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo{"), isTrue);
      expect(StringNode.isValidUnquotedString("foo {"), isTrue);

      expect(StringNode.isValidUnquotedString(">foo"), isFalse);
      expect(StringNode.isValidUnquotedString(">"), isFalse);
      expect(StringNode.isValidUnquotedString("> foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo>"), isTrue);
      expect(StringNode.isValidUnquotedString("foo >"), isTrue);

      expect(StringNode.isValidUnquotedString(">-foo"), isFalse);
      expect(StringNode.isValidUnquotedString(">-"), isFalse);
      expect(StringNode.isValidUnquotedString(">- foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo>-"), isTrue);
      expect(StringNode.isValidUnquotedString("foo >-"), isTrue);
    });

    test("whitespace", () {
      expect(StringNode.isValidUnquotedString(" "), isFalse);
      expect(StringNode.isValidUnquotedString(" foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo "), isFalse);
      expect(StringNode.isValidUnquotedString("foo\nbar"), isFalse);
      expect(StringNode.isValidUnquotedString("foo\n"), isFalse);
      expect(StringNode.isValidUnquotedString("foo\rbar"), isFalse);
      expect(StringNode.isValidUnquotedString("foo\r"), isFalse);
      expect(StringNode.isValidUnquotedString("foo\tbar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo\t"), isFalse);
    });

    test("characters that need to be escaped", () {
      for (final char in [
        '\x00', '\x08', '\x1B', '\x7F', '\x85', '\u2028', '\u2029', //
        '\uFEFF', '\uFFFE', '\uFFFF',
      ]) {
        expect(StringNode.isValidUnquotedString("foo${char}bar"), isFalse,
            reason: 'code unit: ${char.codeUnitAt(0)}');
      }
      expect(StringNode.isValidUnquotedString("foo\u{1F600}bar"), isTrue);
    });

    test("document markers", () {
      for (final marker in ['---', '...']) {
        expect(StringNode.isValidUnquotedString(marker), isFalse);
        expect(StringNode.isValidUnquotedString("$marker foo"), isFalse);
        expect(StringNode.isValidUnquotedString("${marker}foo"), isTrue);
      }
    });

    test("octals with spaces or sign", () {
      // `package:yaml` reads all of them as numbers.
      expect(StringNode.isValidUnquotedString("0o 7"), isFalse);
      expect(StringNode.isValidUnquotedString("0o+7"), isFalse);
      expect(StringNode.isValidUnquotedString("0o\t-7"), isFalse);
      expect(StringNode.isValidUnquotedString("0o8"), isTrue);
    });

    test("star", () {
      expect(StringNode.isValidUnquotedString("*foo"), isFalse);
      expect(StringNode.isValidUnquotedString("*"), isFalse);
      expect(StringNode.isValidUnquotedString("foo*"), isTrue);
      expect(StringNode.isValidUnquotedString("foo*bar"), isTrue);
    });

    test("ampersand", () {
      expect(StringNode.isValidUnquotedString("&foo"), isFalse);
      expect(StringNode.isValidUnquotedString("&"), isFalse);
      expect(StringNode.isValidUnquotedString("foo&"), isTrue);
      expect(StringNode.isValidUnquotedString("foo&bar"), isTrue);
    });

    test("comma", () {
      expect(StringNode.isValidUnquotedString(",foo"), isFalse);
      expect(StringNode.isValidUnquotedString(","), isFalse);
      expect(StringNode.isValidUnquotedString("foo,"), isTrue);
      expect(StringNode.isValidUnquotedString("foo,bar"), isTrue);
    });

    test("colon", () {
      expect(StringNode.isValidUnquotedString(":foo"), isTrue);
      expect(StringNode.isValidUnquotedString(":"), isFalse);
      expect(StringNode.isValidUnquotedString(": "), isFalse);
      expect(StringNode.isValidUnquotedString("foo:"), isFalse);
      expect(StringNode.isValidUnquotedString("foo:bar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo: "), isFalse);
      expect(StringNode.isValidUnquotedString("foo: bar"), isFalse);
    });

    test("pipe", () {
      expect(StringNode.isValidUnquotedString("|foo"), isFalse);
      expect(StringNode.isValidUnquotedString("|"), isFalse);
      expect(StringNode.isValidUnquotedString("| foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo|"), isTrue);
      expect(StringNode.isValidUnquotedString("foo |"), isTrue);

      expect(StringNode.isValidUnquotedString("|-foo"), isFalse);
      expect(StringNode.isValidUnquotedString("|-"), isFalse);
      expect(StringNode.isValidUnquotedString("|- foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo|-"), isTrue);
      expect(StringNode.isValidUnquotedString("foo |-"), isTrue);
    });

    test("hash", () {
      expect(StringNode.isValidUnquotedString("#"), isFalse);
      expect(StringNode.isValidUnquotedString("#foo"), isFalse);
      expect(StringNode.isValidUnquotedString("# foo"), isFalse);
      expect(StringNode.isValidUnquotedString("foo#"), isTrue);
      expect(StringNode.isValidUnquotedString("foo #"), isFalse);
      expect(StringNode.isValidUnquotedString("foo #bar"), isFalse);
      expect(StringNode.isValidUnquotedString("foo # bar"), isFalse);
      expect(StringNode.isValidUnquotedString("foo# bar"), isTrue);
    });

    test("percentage", () {
      expect(StringNode.isValidUnquotedString("%foo"), isFalse);
      expect(StringNode.isValidUnquotedString("%"), isFalse);
      expect(StringNode.isValidUnquotedString("foo%"), isTrue);
      expect(StringNode.isValidUnquotedString("foo%bar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo% bar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo % bar"), isTrue);
      expect(StringNode.isValidUnquotedString("foo %bar"), isTrue);
    });

    test("builtin literal", () {
      expect(StringNode.isValidUnquotedString("null"), isFalse);
      expect(StringNode.isValidUnquotedString("true"), isFalse);
      expect(StringNode.isValidUnquotedString("false"), isFalse);
      expect(StringNode.isValidUnquotedString("~"), isFalse);
      expect(StringNode.isValidUnquotedString("True"), isFalse);
      expect(StringNode.isValidUnquotedString("NULL"), isFalse);
    });
  });
}
