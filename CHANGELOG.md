## 2.1.2

- Maps with keys that are not a `String` (numbers, booleans, `null` or objects with `toJson`) no longer throw a type error.

## 2.1.1

Fixes for documents that couldn't be read back, or were read back with different values:

- Map keys are now quoted when they can't be written as plain strings (`#general`, `*.dart`, `a: b`, an empty key...).
  - Note: `String` keys that look like a number, boolean or null are now quoted: `{'1': 'a'}` is written as `"1": "a"`.
- Unquoted strings: now also quotes strings starting with a quote, `!` or a backtick, document markers (`---` and `...`),
  and strings that are read as other types (`1e5`, `0x1F`, `0o17`, `+1`, `.inf`, `.nan`, `True`, `NULL`...).
- Multiline strings:
  - Preserve all the line breaks at the end of the text (using `|+`).
  - Texts that start with a space or a tab, or that have only line breaks, are now written in double quotes.
  - A multiline text that is the whole document is now indented, allowing lines like `---`.
- Strings with `\r`, control characters, or other characters that need to be escaped are now written in double quotes,
  regardless of the `QuoteStyle`.
- `double.nan` and `double.infinity` are now written as `.nan` and `.inf`.

- lints: ^6.1.0
- test: ^1.34.0
- dependency_validator: ^5.1.1
- coverage: ^1.16.2
- yaml: ^3.1.4

## 2.1.0

- Refactored string quoting: enhanced the handling of unquoted strings.
- Resolved an issue where empty strings were not supported when using unquoted strings.
- Introduced `YamlWriter.config()` as a new constructor, along with the `YamlWriterConfig` class.

## 2.0.1

- Remove unnecessary trailing spaces from keys with values declared on a new line.

- test: ^1.25.8
- coverage: ^1.10.0

## 2.0.0

- Internals are reworked: now package is relying on a tree-like structure to improve maintainability and scalability.
- Fixed `indentSize` validation (only values >=1 are allowed).
- Resolved https://github.com/gmpassos/yaml_writer/issues/6:
```yaml
# BEFORE:
field:
  - 
    - 5
    - 2
  - 
    a: 3
    b: 6

# AFTER:
field:
  - - 5
    - 2
  - a: 3
    b: 6
```
- Update min Dart SDK version constraint from `2.12.0` to `3.0.0`
- Update `lints: ^2.0.1` to `lints: ^3.0.0`

BREAKING CHANGES:
- `YAMLWriter` renamed to `YamlWriter` ([Effective Dart reference](https://dart.dev/effective-dart/style#do-capitalize-acronyms-and-abbreviations-longer-than-two-letters-like-words)).
- Deprecated `identSize` property is removed. Use `indentSize` instead.
- `toEncodable` property is removed. Use constructor parameter instead (`YamlWriter#toEncodable`).


## 1.0.3

- `YAMLWriter`:
  - Added `allowUnquotedStrings`.
  - Rename `identSize` to `indentSize`.
  - Deprecate `identSize` field.
- lints: ^2.0.1
- test: ^1.22.0
- dependency_validator: ^3.2.2
- coverage: ^1.6.1

## 1.0.2

- Fixed serialization of an empty `List` to `[]`
- Updated GitHub CI.
- lints: ^2.0.0
- test: ^1.17.12
- dependency_validator: ^3.2.0
- coverage: ^1.1.0

## 1.0.1

- Improve `pubspec.yaml` description.
- Improve README.

## 1.0.0

- Initial version.
