import 'package:flutter/material.dart';
import 'package:wqhub/wq/game_tree.dart';

class MoveNumberBox extends StatefulWidget {
  final GameTree gameTree;
  final Function(int) onGoPrevMove;
  final Function(int) onGoNextMove;

  const MoveNumberBox({
    super.key,
    required this.gameTree,
    required this.onGoNextMove,
    required this.onGoPrevMove,
  });

  @override
  State<MoveNumberBox> createState() => _MoveNumberBoxState();
}

class _MoveNumberBoxState extends State<MoveNumberBox> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
        text: widget.gameTree.curNode.moveNumber.toString());
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final lastMove = widget.gameTree.lastMoveNumber;
    int? move = int.tryParse(_controller.text);
    if (move != null) {
      move = move.clamp(0, lastMove);
      onMoveJump(move);
    }
    _removeOverlay();
  }

  void onMoveJump(int move) {
    int curMove = widget.gameTree.curNode.moveNumber;
    if (move > curMove) {
      widget.onGoNextMove(move - curMove);
    } else if (move < curMove) {
      widget.onGoPrevMove(curMove - move);
    }
    // do nothing if move == curMove
  }

  void _showOverlay(BuildContext context) {
    _removeOverlay();
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);

    _controller.text = widget.gameTree.curNode.moveNumber.toString();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );

    _overlayEntry = OverlayEntry(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _removeOverlay,
        child: Stack(
          children: [
            Positioned(
              left: offset.dx - 50,
              top: offset.dy,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 50,
                      child: TextField(
                        controller: _controller,
                        autofocus: true,
                        focusNode: _focusNode,
                        textAlign: TextAlign.end,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(fontSize: 14),
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '/ ${widget.gameTree.lastMoveNumber}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        minimumSize: Size(0, 36),
                      ),
                      onPressed: _submit,
                      child: const Text('Go'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);
    Future.delayed(Duration(milliseconds: 10), () {
      if (mounted) _focusNode.requestFocus();
    });
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => _showOverlay(context),
        child: Container(
            width: 32,
            height: 32,
            color: Colors.transparent, // Makes the whole area tappable

            child: Center(
              child: Text(
                '${widget.gameTree.curNode.moveNumber}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            )));
  }
}
