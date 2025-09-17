enum Color {
  black,
  white;

  Color get opposite =>
      switch (this) { Color.black => Color.white, Color.white => Color.black };

  int get id => switch (this) { Color.black => 0, Color.white => 1 };

  String display() =>
      switch (this) { Color.black => 'Black', Color.white => 'White' };
  @override
  String toString() => switch (this) { Color.black => 'B', Color.white => 'W' };
}

typedef Point = (int r, int c);
typedef PointList = List<Point>;

Point parseSgfPoint(String s) {
  if (s == 'tt' || s == '') return (-1, -1);
  final offset = 'a'.codeUnitAt(0);
  return (
    s.codeUnitAt(1) - offset,
    s.codeUnitAt(0) - offset,
  );
}

Point? parseGtpPoint(String s, int boardSize) {
  final output = s.toLowerCase();
  if (output == "pass") return (-1, -1);
  if (output == "resign") return null;

  final colLetter = s[0].toUpperCase();
  final rowNum = int.parse(s.substring(1));

  // Handle skipping I in GTP coords
  var col = colLetter.codeUnitAt(0) - 'A'.codeUnitAt(0);
  if (colLetter.codeUnitAt(0) >= 'I'.codeUnitAt(0)) col--;

  final row = boardSize - rowNum;
  return (row, col);
}

extension SgfConversion on Point? {
  String toSgf() => switch (this) {
        null => '',
        (-1, -1) => '',
        _ => String.fromCharCodes(
            ['a'.codeUnitAt(0) + this!.$2, 'a'.codeUnitAt(0) + this!.$1]),
      };
}

extension GtpConversion on Point {
  String toGtp(int boardSize) {
    // Pass
    if (this == (-1, -1)) return "pass";

    final (r, c) = this;

    // Columns: A..T skipping I
    const letters = "ABCDEFGHJKLMNOPQRSTUVWXYZ";
    final col = letters[c];

    // Rows: boardSize - r (top = boardSize, bottom = 1)
    final row = boardSize - r;

    return "$col$row";
  }
}

typedef Move = ({Color col, Point? p});
typedef Ownership = (Color color, double probability);
