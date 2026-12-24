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
  List<String> toYaml(YamlContext context) => ['$number'];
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
    List<String> yamlLines = [];
    if (text.isEmpty) {
      // if the text is empty, wrap with quotes.
      final quote = context.config.quoteStyle.char;
      yamlLines.add("$quote$quote");
    } else if (text.contains('\n')) {
      // if the text is multiline, use the vertical bar
      bool endsWithLineBreak = text.endsWith('\n');

      List<String> lines;
      if (endsWithLineBreak) {
        yamlLines.add('|');
        lines = text.substring(0, text.length - 1).split('\n');
      } else {
        yamlLines.add('|-');
        lines = text.split('\n');
      }

      for (int index = 0; index < lines.length; index++) {
        yamlLines.add(lines[index]);
      }
    } else {
      if (!context.config.forceQuotedString && isValidUnquotedString(text)) {
        // if forceQuotedString is false and the string is valid unquoted,
        // don't use any quote
        yamlLines.add(text);
      } else {
        yamlLines.add(_quote(text, context.config.quoteStyle));
      }
    }

    return yamlLines;
  }

  /// Returns [key] as a mapping key: plain if it is read back as the same
  /// string, otherwise quoted.
  static String keyToYaml(String key, YamlContext context) {
    if (key.isNotEmpty && isValidUnquotedString(key)) {
      return key;
    }

    if (key.contains(_lineBreakRegex)) {
      // A key has to stay on one line, and only double quotes allow escapes.
      return _quote(key, QuoteStyle.doubleQuote)
          .replaceAll('\n', r'\n')
          .replaceAll('\r', r'\r');
    }

    return _quote(key, context.config.quoteStyle);
  }

  static String _quote(String text, QuoteStyle style) => switch (style) {
        QuoteStyle.singleQuote => "'${text.replaceAll("'", "''")}'",
        QuoteStyle.doubleQuote =>
          '"${text.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"',
      };

  static final _lineBreakRegex = RegExp(r'[\n\r]');

  static final _invalidCharsRegex = RegExp(
    r'^(true|True|TRUE|false|False|FALSE|null|Null|NULL|~|\?|:|-)$|'
    r'''^\s+|\s+$|\n|\r|^[{}\[\]>,&*#|@%!`"']|'''
    r'^[-+]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][-+]?\d+)?$|'
    r'^0(?:o[0-7]+|x[\da-fA-F]+)$|'
    r'^[-+]?\.(?:inf|Inf|INF)$|^\.(?:nan|NaN|NAN)$|'
    r'^(?:[-?]|---|\.\.\.)(?:\s|$)|:\s*$|:\s+\S|\s+#',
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
  /// 3. Containing \n, \t, \r is invalid.
  ///
  /// ### Percentage
  /// 1. Starting with percentage is invalid.
  ///
  /// ### Builtin Literal
  /// 1. Only a single tide is invalid.
  /// 2. `true`, `false`, and `null` are invalid, also as `True` or `TRUE`.
  ///
  static bool isValidUnquotedString(String s) =>
      !_invalidCharsRegex.hasMatch(s);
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
  final Map<String, Node> subnodesMap;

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
      final key = StringNode.keyToYaml(entry.key, context);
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
}
