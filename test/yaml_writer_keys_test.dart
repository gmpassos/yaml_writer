import 'package:test/test.dart';
import 'package:yaml/yaml.dart';
import 'package:yaml_writer/yaml_writer.dart';

class _Id {
  String toJson() => 'a: b';
}

void main() {
  test('Keys that are not strings are read back with the same type', () {
    final map = {
      1: 'int',
      2.5: 'double',
      true: 'bool',
      null: 'null',
      '1': 'str'
    };

    expect(loadYaml(YamlWriter().write(map)), equals(map));
  });

  test('Keys use toEncodable', () {
    expect(loadYaml(YamlWriter().write({_Id(): 1})), equals({'a: b': 1}));
  });

  test('A list or a map is not a key', () {
    expect(
      () => YamlWriter().write({
        [1]: 2,
      }),
      throwsArgumentError,
    );
  });
}
