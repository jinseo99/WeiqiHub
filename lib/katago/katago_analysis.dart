import 'package:wqhub/wq/wq.dart' as wq;

class KataGoAnalysis {
  final List<Info> infoList;
  final RootInfo rootInfo;
  KataGoAnalysis._(this.rootInfo, this.infoList);

  factory KataGoAnalysis.fromInfoLines(String line, wq.Color turn) {
    final rootIndex = line.indexOf('rootInfo');
    if (rootIndex == -1) {
      return KataGoAnalysis._(RootInfo(), <Info>[]);
    }
    final rootInfoLine = line.substring(rootIndex);
    final rootInfo = RootInfo.parseRootInfoLine(rootInfoLine, turn);

    line = line.substring(0, rootIndex).trim();

    final infoList = <Info>[];
    final infoChunks = line.split(' info ').where((c) => c.trim().isNotEmpty);
    for (var chunk in infoChunks) {
      final infoLine = chunk.startsWith('move') ? chunk : 'move $chunk';
      final analysis = Info.parseInfoLine(infoLine);
      infoList.add(analysis);
    }

    return KataGoAnalysis._(rootInfo, infoList);
  }
}

class Info {
  final String? move;
  final int visits;
  final int edgeVisits;
  final double? utility;
  final double? utilityLcb;
  final double? winrate;
  final double? scoreMean;
  final double? scoreStdev;
  final double? scoreLead;
  final double? scoreSelfplay;
  final double? prior;
  final double? lcb;
  final double? weight;
  final int? order;
  final List<String> pv;

  const Info({
    this.move,
    this.visits = 0,
    this.edgeVisits = 0,
    this.utility,
    this.utilityLcb,
    this.winrate,
    this.scoreMean,
    this.scoreStdev,
    this.scoreLead,
    this.scoreSelfplay,
    this.prior,
    this.lcb,
    this.weight,
    this.order,
    this.pv = const [],
  });

  Info copyWith({
    String? move,
    int? visits,
    int? edgeVisits,
    double? utility,
    double? utilityLcb,
    double? winrate,
    double? scoreMean,
    double? scoreStdev,
    double? scoreLead,
    double? scoreSelfplay,
    double? prior,
    double? lcb,
    double? weight,
    int? order,
    List<String>? pv,
  }) =>
      Info(
        move: move ?? this.move,
        visits: visits ?? this.visits,
        edgeVisits: edgeVisits ?? this.edgeVisits,
        utility: utility ?? this.utility,
        utilityLcb: utilityLcb ?? this.utilityLcb,
        winrate: winrate ?? this.winrate,
        scoreMean: scoreMean ?? this.scoreMean,
        scoreStdev: scoreStdev ?? this.scoreStdev,
        scoreLead: scoreLead ?? this.scoreLead,
        scoreSelfplay: scoreSelfplay ?? this.scoreSelfplay,
        prior: prior ?? this.prior,
        lcb: lcb ?? this.lcb,
        weight: weight ?? this.weight,
        order: order ?? this.order,
        pv: pv ?? this.pv,
      );

  /// Parses a single move's info tokens into an Info object
  static Info parseInfoLine(String line) {
    final tokens = line.split(' ');
    String? move;
    int visits = 0;
    int edgeVisits = 0;
    double? utility;
    double? utilityLcb;
    double? winrate;
    double? scoreMean;
    double? scoreStdev;
    double? scoreLead;
    double? scoreSelfplay;
    double? prior;
    double? lcb;
    double? weight;
    int? order;
    List<String> pv = [];

    for (int i = 0; i < tokens.length; i++) {
      switch (tokens[i]) {
        case 'move':
          move = tokens[++i];
          break;
        case 'visits':
          visits = int.tryParse(tokens[++i]) ?? visits;
          break;
        case 'edgeVisits':
          edgeVisits = int.tryParse(tokens[++i]) ?? edgeVisits;
          break;
        case 'utility':
          utility = double.tryParse(tokens[++i]);
          break;
        case 'utilityLcb':
          utilityLcb = double.tryParse(tokens[++i]);
          break;
        case 'winrate':
          winrate = double.tryParse(tokens[++i]);
          break;
        case 'scoreMean':
          scoreMean = double.tryParse(tokens[++i]);
          break;
        case 'scoreStdev':
          scoreStdev = double.tryParse(tokens[++i]);
          break;
        case 'scoreLead':
          scoreLead = double.tryParse(tokens[++i]);
          break;
        case 'scoreSelfplay':
          scoreSelfplay = double.tryParse(tokens[++i]);
          break;
        case 'prior':
          prior = double.tryParse(tokens[++i]);
          break;
        case 'lcb':
          lcb = double.tryParse(tokens[++i]);
          break;
        case 'weight':
          weight = double.tryParse(tokens[++i]);
          break;
        case 'order':
          order = int.tryParse(tokens[++i]);
          break;
        case 'pv':
          pv = tokens.skip(i + 1).toList();
          i = tokens.length; // consume rest
          break;
      }
    }

    return Info(
      move: move,
      visits: visits,
      edgeVisits: edgeVisits,
      utility: utility,
      utilityLcb: utilityLcb,
      winrate: winrate,
      scoreMean: scoreMean,
      scoreStdev: scoreStdev,
      scoreLead: scoreLead,
      scoreSelfplay: scoreSelfplay,
      prior: prior,
      lcb: lcb,
      weight: weight,
      order: order,
      pv: pv,
    );
  }
}

class RootInfo {
  final int visits;
  final double? utility;
  final double? utilityLcb;
  final double? winrate;
  final double? blackWinrate;
  final double? scoreMean;
  final double? scoreStdev;
  final double? scoreLead;
  final double? scoreSelfplay;
  final double? lcb;
  final double? weight;

  const RootInfo({
    this.visits = 0,
    this.utility,
    this.utilityLcb,
    this.winrate,
    this.blackWinrate,
    this.scoreMean,
    this.scoreStdev,
    this.scoreLead,
    this.scoreSelfplay,
    this.lcb,
    this.weight,
  });

  RootInfo copyWith({
    int? visits,
    double? utility,
    double? utilityLcb,
    double? winrate,
    double? blackWinrate,
    double? scoreMean,
    double? scoreStdev,
    double? scoreLead,
    double? scoreSelfplay,
    double? lcb,
    double? weight,
  }) =>
      RootInfo(
        visits: visits ?? this.visits,
        utility: utility ?? this.utility,
        utilityLcb: utilityLcb ?? this.utilityLcb,
        winrate: winrate ?? this.winrate,
        blackWinrate: blackWinrate ?? this.blackWinrate,
        scoreMean: scoreMean ?? this.scoreMean,
        scoreStdev: scoreStdev ?? this.scoreStdev,
        scoreLead: scoreLead ?? this.scoreLead,
        scoreSelfplay: scoreSelfplay ?? this.scoreSelfplay,
        lcb: lcb ?? this.lcb,
        weight: weight ?? this.weight,
      );

  /// Parses the `rootInfo ...` line into a RootInfo object
  static RootInfo parseRootInfoLine(String line, wq.Color turn) {
    final tokens = line.split(' ');
    int visits = 0;
    double? utility;
    double? utilityLcb;
    double? winrate;
    double? blackWinrate;
    double? scoreMean;
    double? scoreStdev;
    double? scoreLead;
    double? scoreSelfplay;
    double? lcb;
    double? weight;

    for (int i = 0; i < tokens.length; i++) {
      switch (tokens[i]) {
        case 'visits':
          visits = int.tryParse(tokens[++i]) ?? visits;
          break;
        case 'utility':
          utility = double.tryParse(tokens[++i]);
          break;
        case 'utilityLcb':
          utilityLcb = double.tryParse(tokens[++i]);
          break;
        case 'winrate':
          winrate = double.tryParse(tokens[++i]);
          blackWinrate = (turn == wq.Color.black) ? winrate : 1.0 - winrate!;
          break;
        case 'scoreMean':
          scoreMean = double.tryParse(tokens[++i]);
          break;
        case 'scoreStdev':
          scoreStdev = double.tryParse(tokens[++i]);
          break;
        case 'scoreLead':
          scoreLead = double.tryParse(tokens[++i]);
          break;
        case 'scoreSelfplay':
          scoreSelfplay = double.tryParse(tokens[++i]);
          break;
        case 'lcb':
          lcb = double.tryParse(tokens[++i]);
          break;
        case 'weight':
          weight = double.tryParse(tokens[++i]);
          break;
      }
    }

    return RootInfo(
      visits: visits,
      utility: utility,
      utilityLcb: utilityLcb,
      winrate: winrate,
      blackWinrate: blackWinrate,
      scoreMean: scoreMean,
      scoreStdev: scoreStdev,
      scoreLead: scoreLead,
      scoreSelfplay: scoreSelfplay,
      lcb: lcb,
      weight: weight,
    );
  }
}
