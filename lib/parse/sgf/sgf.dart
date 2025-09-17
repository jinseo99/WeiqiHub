import 'package:petitparser/petitparser.dart';
import 'package:petitparser/debug.dart';

typedef SgfNode = Map<String, List<String>>;

class SgfTree {
  final List<SgfNode> nodes;
  final List<SgfTree> children;

  SgfTree({required this.nodes, required this.children});

  String toSgfString({int indent = 0, int moveNum = 1, String? varLabel}) {
    final buffer = StringBuffer();
    final pad = '  ' * indent; // 2 spaces per level
    final childPad = '  ' * (indent + 1);

    buffer.writeln('$pad(');

    // Label variation if this is not the root
    if (varLabel != null) {
      buffer.writeln('$childPad[$varLabel]');
    }

    for (final node in nodes) {
      final bwEntries = node.entries.where((e) => e.key == 'B' || e.key == 'W');
      if (bwEntries.isNotEmpty) {
        buffer.write(childPad);
        buffer.write('Move $moveNum: ');
        for (final entry in bwEntries) {
          final key = entry.key;
          for (final v in entry.value) {
            buffer.write('$key[$v]');
          }
        }
        buffer.writeln();
        moveNum++;
      }
    }

    if (children.isNotEmpty) {
      final reordered = [
        ...children.skip(1),
        children.first,
      ];

      for (var i = 0; i < reordered.length; i++) {
        buffer.write(reordered[i].toSgfString(
          indent: indent + 1,
          moveNum: moveNum,
          varLabel: i == reordered.length - 1 ? "Main Line" : "Var ${i + 1}",
        ));
      }
    }
    buffer.writeln('$pad)');
    return buffer.toString();
  }
}

class Sgf {
  final List<SgfTree> trees;
  static final _parser = _SgfDefinition().build();
  Sgf._({required this.trees});

  factory Sgf.parse(String sgf) => (_parser).parse(sgf).value;

  @override
  String toString() => toSgfString();

  String toSgfString() {
    final buffer = StringBuffer();
    for (final tree in trees) {
      buffer.write(tree.toSgfString());
    }
    return buffer.toString();
  }
}

// See https://www.red-bean.com/sgf/sgf4.html
class _SgfDefinition extends GrammarDefinition {
  @override
  Parser<Sgf> start() => ref0(collection)
      .skip(before: ref0(space), after: ref0(space))
      .map((trees) => Sgf._(trees: trees));

  Parser<List<SgfTree>> collection() =>
      ref0(gameTree).plusSeparated(ref0(space)).map((l) => l.elements);

  Parser<SgfTree> gameTree() =>
      (ref0(nodeSeq) & ref0(gameTree).starSeparated(ref0(space)))
          .skip(before: space() & char('('), after: char(')') & space())
          .map((l) => SgfTree(
                nodes: l[0],
                children: l[1].elements,
              ));

  Parser<List<SgfNode>> nodeSeq() =>
      ref0(node).plusSeparated(ref0(space)).map((r) => r.elements);

  Parser<SgfNode> node() =>
      (char(';') & ref0(prop).starSeparated(ref0(space))).map((l) {
        return {for (final (k, vs) in l[1].elements) k: vs};
      });

  Parser<(String, List<String>)> prop() =>
      (ref0(propIdent) & ref0(space) & ref0(propValues))
          .map((l) => (l[0], l[2]));

  Parser<String> propIdent() => (uppercase() & uppercase().star()).flatten();

  Parser<List<String>> propValues() =>
      ref0(propValue).plusSeparated(ref0(space)).map((sl) => sl.elements);

  Parser<String> propValue() => (any().starLazy(char(']')).flatten())
      .skip(before: char('['), after: char(']'));

  Parser<void> space() => (whitespace() | newline()).star();
}
