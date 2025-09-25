import 'package:flutter/material.dart';
import 'package:wqhub/katago/katago.dart';
import 'package:wqhub/katago/katago_analysis.dart';
import 'package:wqhub/window_class_aware_state.dart';

class KataGoStatusBar extends StatefulWidget {
  final KataGo katago;
  final bool analysisEnabled;
  const KataGoStatusBar({
    super.key,
    required this.katago,
    required this.analysisEnabled,
  });

  @override
  State<KataGoStatusBar> createState() => _KataGoStatusBarState();
}

class _KataGoStatusBarState extends WindowClassAwareState<KataGoStatusBar> {
  RootInfo currentRootInfo = const RootInfo();
  DateTime? _prevTime;
  int? _prevVisits;
  double? _currentNps;

  void onToggleAnalyze(AnalyzeMode mode) {
    if (mode == AnalyzeMode.off) {
      widget.katago.stop();
    } else {
      widget.katago.analyze();
    }
    widget.katago.setAnalyzeMode(mode);
  }

  Widget _buildAnalysisContent(
      ThemeData theme, AnalyzeState state, RootInfo rootInfo,
      {double? nps}) {
    final items = <Widget>[];
    // Winrate chip
    if (rootInfo.winrate != null) {
      items.add(_StatChip(
          icon: !isWindowClassCompact ? Icons.emoji_events : null,
          title: !isWindowClassCompact ? 'WR' : null,
          label: _formatWinrate(rootInfo.winrate!),
          tooltip: 'Average Winrate',
          minWidth: 35));
    }

    // Score lead chip
    if (rootInfo.scoreLead != null) {
      items.add(_StatChip(
          icon: !isWindowClassCompact ? Icons.show_chart : null,
          title: !isWindowClassCompact ? 'Lead' : null,
          label: _formatLead(rootInfo.scoreLead!),
          tooltip: 'Average Score Lead',
          minWidth: isWindowClassCompact ? 15 : 30));
    }
    // Visits
    if (nps != null) {
      items.add(_StatChip(
          icon: !isWindowClassCompact ? Icons.visibility : null,
          title: !isWindowClassCompact ? 'Visits' : null,
          label: '${rootInfo.visits}',
          tooltip: 'Number of total visits',
          minWidth: isWindowClassCompact ? 25 : 35));
    }
    if (nps != null) {
      items.add(_StatChip(
          icon: !isWindowClassCompact ? Icons.speed : null,
          title: !isWindowClassCompact ? 'Nps' : null,
          label: _formatNps(nps),
          tooltip: 'Instantaneous Nodes per Second',
          minWidth: isWindowClassCompact ? 40 : 45));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: Container(
              height: 4, // reserves the space
              color: Colors.grey.shade300, // background track
              child: (rootInfo.visits > 0)
                  ? LinearProgressIndicator(
                      value: rootInfo.visits > 0
                          ? (rootInfo.visits / (rootInfo.visits + 100))
                          : 0, // ensure 0 before data
                      backgroundColor: Colors.transparent,
                      minHeight: 4,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _AnalyzeToggle(
              selected: widget.katago.analyzeMode.value,
              isCompact: isWindowClassCompact,
              onChanged: state != AnalyzeState.preparing
                  ? (mode) {
                      onToggleAnalyze(mode);
                    }
                  : null,
            ),
            SizedBox(width: isWindowClassCompact ? 2 : 8),
            Expanded(
              child: Wrap(
                spacing: isWindowClassCompact ? 2 : 6,
                runSpacing: 4,
                children: items,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: isWindowClassCompact ? 4 : 8,
            vertical: isWindowClassCompact ? 4 : 6),
        child: Row(
          children: [
            // Chip depends only on engine state
            ValueListenableBuilder<EngineState>(
              valueListenable: widget.katago.engineState,
              builder: (context, engineState, _) {
                final isLoading = engineState == EngineState.connecting ||
                    engineState == EngineState.thinking;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                        padding: EdgeInsets.only(left: 2, bottom: 2),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: (isLoading)
                                    ? CircularProgressIndicator(strokeWidth: 2)
                                    : const SizedBox.shrink(),
                              ),
                              SizedBox(width: isWindowClassCompact ? 0 : 4),
                              Text(
                                "${!isWindowClassCompact ? "KataGo" : ''} "
                                "${(() {
                                  final v = widget.katago.version?.engine;
                                  if (v == null) return '';
                                  if (!isWindowClassCompact) return v;
                                  final parts = v.split('.');
                                  return parts.length >= 2
                                      ? '${parts[0]}.${parts[1]}'
                                      : v;
                                })()}",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: const Color.fromARGB(255, 84, 84, 84),
                                ),
                              )
                            ])),
                    _engineChip(theme, engineState),
                  ],
                );
              },
            ),
            SizedBox(width: isWindowClassCompact ? 2 : 8),

            widget.analysisEnabled
                ? Expanded(
                    child: ValueListenableBuilder<AnalyzeState>(
                      valueListenable: widget.katago.analyzeState,
                      builder: (context, analyzeState, _) {
                        if (analyzeState == AnalyzeState.analyzing) {
                          return StreamBuilder<KataGoAnalysis>(
                            stream: widget.katago.analysisStream,
                            builder: (context, snap) {
                              if (snap.data != null) {
                                final root = snap.data!.rootInfo;
                                if (root.visits != 0) {
                                  final now = DateTime.now();
                                  if (_prevVisits != null &&
                                      _prevTime != null) {
                                    final dt = now
                                            .difference(_prevTime!)
                                            .inMilliseconds /
                                        1000.0;
                                    if (dt > 0) {
                                      _currentNps =
                                          (root.visits - _prevVisits!) / dt;
                                    }
                                  }

                                  _prevVisits = root.visits;
                                  _prevTime = now;
                                  currentRootInfo = root;
                                }
                              }
                              return _buildAnalysisContent(
                                theme,
                                analyzeState,
                                currentRootInfo,
                                nps: _currentNps,
                              );
                            },
                          );
                        } else {
                          return _buildAnalysisContent(
                            theme,
                            analyzeState,
                            currentRootInfo,
                            nps: _currentNps,
                          );
                        }
                      },
                    ),
                  )
                : SizedBox.shrink(),
          ],
        ),
      ),
    );
  }

  Widget _engineChip(ThemeData theme, EngineState state) {
    IconData icon;
    String label;
    Color? color;

    switch (state) {
      case EngineState.disconnected:
      case EngineState.connecting:
        icon = Icons.usb_off;
        label = 'Disconnected';
        color = theme.colorScheme.outline;
        break;
      case EngineState.ready:
      case EngineState.thinking:
        icon = Icons.check_circle;
        label = !isWindowClassCompact ? 'Connected' : 'C.';
        color = theme.colorScheme.primary;
        break;
      case EngineState.error:
        icon = Icons.error_outline;
        label = 'Error';
        color = theme.colorScheme.error;
        break;
    }
    return _StatChip(
        icon: icon,
        label: label,
        color: color,
        tooltip:
            '$KataGo ${widget.katago.version?.engine ?? ''} ${widget.katago.version?.network ?? ''}');
  }

  static String _formatNps(double? nps) {
    if (nps == null || nps.isNaN || nps <= 0) return '— n/s';
    if (nps >= 1e9) return '${(nps / 1e9).toStringAsFixed(1)}G n/s';
    if (nps >= 1e6) return '${(nps / 1e6).toStringAsFixed(1)}M n/s';
    if (nps >= 1e3) return '${(nps / 1e3).toStringAsFixed(1)}k n/s';
    return '${nps.toStringAsFixed(0)} n/s';
  }

  static String _formatWinrate(double wr) {
    final pct = (wr * 100).clamp(0, 100);
    return '${pct.toStringAsFixed(1)}%';
  }

  static String _formatLead(double lead) {
    final sign = lead >= 0 ? '+' : '−';
    return '$sign${lead.abs().toStringAsFixed(1)}';
  }
}

/// Small rounded chip used across the bar
class _StatChip extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String? title;
  final String? tooltip;
  final Color? color;
  final double? minWidth;

  const _StatChip({
    this.icon,
    required this.label,
    this.title,
    this.minWidth,
    this.tooltip,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelWidget = minWidth != null
        ? ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: minWidth!, // minimum width
            ),
            child: SizedBox(
              child: Text(
                label,
                style: theme.textTheme.labelSmall,
                textAlign: icon != null ? TextAlign.right : TextAlign.center,
              ),
            ),
          )
        : Text(label, style: theme.textTheme.labelSmall);

    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.5 * 255),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (color ?? theme.colorScheme.outlineVariant)
              .withValues(alpha: 0.6 * 255),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon != null
              ? Icon(icon,
                  size: 16, color: color ?? theme.colorScheme.onSurface)
              : const SizedBox.shrink(),
          icon != null ? const SizedBox(width: 6) : const SizedBox.shrink(),
          title != null
              ? Text("$title:", style: theme.textTheme.labelSmall)
              : const SizedBox.shrink(),
          labelWidget
        ],
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: content);
    }
    return content;
  }
}

class _AnalyzeToggle extends StatelessWidget {
  final AnalyzeMode selected;
  final void Function(AnalyzeMode)? onChanged;
  final bool isCompact;

  const _AnalyzeToggle({
    required this.selected,
    required this.onChanged,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: "Analyze (Statistics / Policy)",
      child: ToggleButtons(
        constraints: const BoxConstraints(minHeight: 32, minWidth: 24),
        isSelected: [
          selected == AnalyzeMode.stats,
          selected == AnalyzeMode.policy,
        ],
        onPressed: onChanged != null
            ? (index) {
                if (index == 0) {
                  if (selected == AnalyzeMode.stats) {
                    onChanged!(AnalyzeMode.off);
                  } else {
                    onChanged!(AnalyzeMode.stats);
                  }
                } else if (index == 1) {
                  if (selected == AnalyzeMode.policy) {
                    onChanged!(AnalyzeMode.off);
                  } else {
                    onChanged!(AnalyzeMode.policy);
                  }
                }
              }
            : null,
        children: [
          Padding(
            padding: EdgeInsets.all(4),
            child: Text(
              isCompact ? "S" : "Stats",
              style: TextStyle(fontSize: 12),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(4),
            child: Text(
              isCompact ? "P" : "Policy",
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
