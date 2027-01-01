import 'dart:math';

import 'config.dart';

class YamlContext {
  final YamlWriterConfig config;

  const YamlContext({
    required this.config,
  });
}

sealed class Node {
  bool get requiresNewLine => false;

  List<String> toYaml(YamlContext context);
}

class NullNode extends Node {
  @override
  List<String> toYaml(YamlContext context) => ['null'];
}

class NumNode extends Node {
  final num number;

  NumNode(this.number);

  @override
  List<String> toYaml(YamlContext context) {
    // Dart's `NaN` and `Infinity` would be read back as strings.
    if (number.isNaN) return ['.nan'];
    if (number.isInfinite) return [number.isNegative ? '-.inf' : '.inf'];

    return ['$number'];
  }
}

class BoolNode extends Node {
  final bool boolean;

  BoolNode(this.boolean);

  @override
  List<String> toYaml(YamlContext context) => ['$boolean'];
}

class StringNode extends Node {
  final String text;

  StringNode(this.text);

  @override
  List<String> toYaml(YamlContext context) {
    if (_isValidBlockText(text)) {
      // The indicator after the vertical bar tells the reader what to do with
      // the line breaks at the end: `-` drops them, none keeps a single one,
      // and `+` keeps all of them.
      final header = text.endsWith('\n\n')
          ? '|+'
          : text.endsWith('\n')
              ? '|'
              : '|-';

      // The last line break is already written by the end of the last line.
      final content =
          text.endsWith('\n') ? text.substring(0, text.length - 1) : text;

      return [header, ...content.split('\n')];
    }

    if (!context.config.forceQuotedString &&
        text.isNotEmpty &&
        isValidUnquotedString(text)) {
      // if forceQuotedString is false and the string is valid unquoted,
      // don't use any quote
      return [text];
    }

    return [_quote(text, context.config.quoteStyle)];
  }

  /// Returns [key] as a mapping key: plain if it is read back as the same
  /// string, otherwise quoted.
  static String keyToYaml(String key, YamlContext context) {
    if (key.isNotEmpty && isValidUnquotedString(key)) {
      return key;
    }

    return _quote(key, context.config.quoteStyle);
  }

  /// Whether [text] is a multiline text that is read back unchanged when it is
  /// written as a block (`|`). Used by [toYaml], which quotes the other ones.
  static bool _isValidBlockText(String text) =>
      text.contains('\n') &&
      !text.contains(_ambiguousBlockIndentRegex) &&
      // Line breaks are the only escaped characters that a block can hold.
      !text.replaceAll('\n', '').contains(_escapedCharsRegex);

  /// Matches a text whose first non-empty line starts with a space or a tab, or
  /// that has only line breaks.
  ///
  /// The indentation of a block is detected from its first non-empty line, so
  /// there the reader can't tell indentation from content. A tab is accepted by
  /// `package:yaml`, but is an error for `libyaml` (used by Ruby and Python).
  static final _ambiguousBlockIndentRegex = RegExp(r'^\n*(?:[ \t]|$)');

  /// Returns [text] in quotes, always in a single line. Used for keys, and for
  /// the values that can't be written as plain strings or blocks.
  ///
  /// Uses the preferred [style], unless [text] has characters that need to be
  /// escaped: only double quotes allow escapes.
  static String _quote(String text, QuoteStyle style) {
    if (style == QuoteStyle.singleQuote && !text.contains(_escapedCharsRegex)) {
      return "'${text.replaceAll("'", "''")}'";
    }

    final escaped = text
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAllMapped(_escapedCharsRegex, (m) => _escapeChar(m[0]!));

    return '"$escaped"';
  }

  /// Returns the double quotes escape of a [char] matched by
  /// [_escapedCharsRegex]. Used by [_quote].
  static String _escapeChar(String char) => switch (char) {
        '\n' => r'\n',
        '\r' => r'\r',
        _ => '\\u${char.codeUnitAt(0).toRadixString(16).padLeft(4, '0')}',
      };

  /// Characters that are not read back if written as they are:
  /// - Line breaks, that are normalized or folded into a space. This includes
  ///   `\x85`, `\u2028` and `\u2029`, that are line breaks in YAML 1.1.
  /// - Characters that are not allowed in a document: control characters
  ///   (except tab), the byte order mark, `\uFFFE` and `\uFFFF`.
  static final _escapedCharsRegex = RegExp(
    r'[\x00-\x08\x0A-\x1F\x7F-\x9F\u2028\u2029\uFEFF\uFFFE\uFFFF]',
  );

  /// Matches the strings that are not read back as the same string if written
  /// without quotes. See the rules at [isValidUnquotedString].
  ///
  /// The octal rule also allows spaces and a sign after `0o`, because
  /// `package:yaml` reads strings like `0o 7` and `0o+7` as numbers.
  ///
  /// The rules that are not at the start of the string match a single `\s`, and
  /// not `\s+`: it accepts the same strings, but `\s+$` and `\s+#` take a
  /// quadratic time on a long sequence of spaces.
  static final _invalidCharsRegex = RegExp(
    r'^(true|True|TRUE|false|False|FALSE|null|Null|NULL|~|\?|:|-)$|'
    r'''^\s|\s$|^[{}\[\]>,&*#|@%!`"']|'''
    r'^[-+]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][-+]?\d+)?$|'
    r'^0(?:o\s*[-+]?[0-7]+|x[\da-fA-F]+)$|'
    r'^[-+]?\.(?:inf|Inf|INF)$|^\.(?:nan|NaN|NAN)$|'
    r'^(?:[-?]|---|\.\.\.)(?:\s|$)|:$|:\s|\s#',
  );

  /// ## Quoting Rules
  /// ### Numbers
  /// 1. Integer and decimals (including negative) are invalid.
  /// 2. Exponents, hexadecimals, octals, infinity and NaN are invalid.
  ///
  /// ### Quotes
  /// 1. Starting with a single or double quote is invalid.
  ///
  /// ### Exclamation mark and backtick
  /// 1. Starting with exclamation mark or backtick is invalid.
  ///
  /// ### at sign
  /// 1. Starting with at sign is invalid.
  ///
  /// ### Question mark
  /// 1. Only a single question mark is invalid.
  /// 2. Starting with question mark+whitespace is invalid.
  ///
  /// ### Dash
  /// 1. Only a single dash is invalid.
  /// 2. Starting with dash+whitespace is invalid.
  /// 3. A document marker (`---` or `...`), alone or before whitespace, is invalid.
  ///
  /// ### Colon
  /// 1. Only a single colon is invalid.
  /// 2. Colon+whitespace is invalid.
  /// 3. Colon+1+whitespace+non-whitespace is invalid.
  ///
  /// ### Brackets
  /// 1. Starting with square brackets is invalid.
  /// 2. Starting with curly brackets is invalid.
  /// 3. Starting with angle bracket closing part is invalid.
  /// 4. Starting with angle bracket closing part+dash (>-) is invalid.
  ///
  /// ### Comma
  /// 1. Starting with comma is invalid.
  ///
  /// ### Ampersand
  /// 1. Starting with ampersand is invalid.
  ///
  /// ### Star
  /// 1. Starting with star is invalid.
  ///
  /// ### Pipe
  /// 1. Starting with pipe is invalid.
  /// 2. Starting with pipe+dash (|-) is invalid.
  ///
  /// ### Hash
  /// 1. Starting with hash is invalid.
  /// 2. Ending with whitespace+hash is invalid.
  ///
  /// ### Whitespace
  /// 1. Starting with one or more whitespace is invalid.
  /// 2. Ending with one or more whitespace is invalid.
  /// 3. Containing \n or \r is invalid.
  ///
  /// ### Control characters
  /// 1. Containing a character that needs to be escaped is invalid.
  ///
  /// ### Percentage
  /// 1. Starting with percentage is invalid.
  ///
  /// ### Builtin Literal
  /// 1. Only a single tide is invalid.
  /// 2. `true`, `false`, and `null` are invalid, also as `True` or `TRUE`.
  ///
  static bool isValidUnquotedString(String s) =>
      !_invalidCharsRegex.hasMatch(s) && !_escapedCharsRegex.hasMatch(s);
}

class ListNode extends Node {
  final List<Node> subnodes;

  ListNode(this.subnodes);

  @override
  bool get requiresNewLine => subnodes.isNotEmpty;

  @override
  List<String> toYaml(YamlContext context) {
    if (subnodes.isEmpty) {
      return ['[]'];
    }

    final List<String> lines = [];

    for (final node in subnodes) {
      final nodeYaml = node.toYaml(context);

      final firstIndent = "-${' ' * max(1, context.config.indentSize - 1)}";
      final subsequentIndent = ' ' * firstIndent.length;

      lines.add("$firstIndent${nodeYaml.first}");
      for (int i = 1; i < nodeYaml.length; i++) {
        lines.add("$subsequentIndent${nodeYaml[i]}");
      }
    }

    return lines;
  }
}

class MapNode extends Node {
  final Map<Node, Node> subnodesMap;

  MapNode(this.subnodesMap);

  @override
  bool get requiresNewLine => subnodesMap.isNotEmpty;

  @override
  List<String> toYaml(YamlContext context) {
    if (subnodesMap.isEmpty) {
      return ['{}'];
    }

    final List<String> lines = [];

    for (final entry in subnodesMap.entries) {
      final key = _keyToYaml(entry.key, context);
      final node = entry.value;

      final nodeYaml = node.toYaml(context);

      final indent = ' ' * context.config.indentSize;

      if (node.requiresNewLine) {
        lines.add("$key:");
        for (final line in nodeYaml) {
          lines.add("$indent$line");
        }
      } else {
        lines.add("$key: ${nodeYaml.first}");
        for (int i = 1; i < nodeYaml.length; i++) {
          lines.add("$indent${nodeYaml[i]}");
        }
      }
    }

    return lines;
  }

  /// Returns the text of a mapping key. Numbers, booleans and `null` are written
  /// plain, so they are read back with the same type.
  static String _keyToYaml(Node key, YamlContext context) {
    if (key is StringNode) {
      return StringNode.keyToYaml(key.text, context);
    }

    if (key.requiresNewLine) {
      throw ArgumentError('A list or a map can\'t be used as a key.');
    }

    return key.toYaml(context).single;
  }
}
