import 'package:flutter/material.dart';
import 'package:wqhub/settings/appearance_settings_page.dart';
import 'package:wqhub/settings/behavior_settings_page.dart';

class BoardMenu extends StatelessWidget {
  final Function() reloadPage;
  final int boardSize;
  final int handicap;
  final double komi;
  final bool gameSettings;
  final bool compact;
  final Widget? variationSwitch;

  final Function({int? newBoardSize, int? newHandicap, double? newKomi})
      onOptionClicked;
  const BoardMenu(
      {super.key,
      required this.reloadPage,
      required this.boardSize,
      required this.handicap,
      required this.komi,
      required this.gameSettings,
      required this.onOptionClicked,
      required this.compact,
      this.variationSwitch});

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: <Widget>[
        MenuItemButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AppearanceSettingsPage()),
            );
            reloadPage();
          },
          leadingIcon: const Icon(Icons.color_lens),
          child: const Text('Appearance'),
        ),
        MenuItemButton(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BehaviourSettingsPage()),
            );
            reloadPage();
          },
          leadingIcon: const Icon(Icons.tune),
          child: const Text('Behavior'),
        ),
        Divider(),
        if (variationSwitch != null) variationSwitch!,
        // Board size submenu
        if (gameSettings)
          SubmenuButton(
            menuChildren: <Widget>[
              for (final size in {9, 13, 19})
                MenuItemButton(
                  onPressed: () {
                    if (boardSize != size) {
                      onOptionClicked(newBoardSize: size);
                    }
                  },
                  leadingIcon: Icon(
                    boardSize == size
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                  ),
                  child: Text('$size×$size'),
                )
            ],
            child: const Text('Board size'),
          ),

        // Handicap submenu
        if (gameSettings)
          SubmenuButton(
            menuChildren: <Widget>[
              for (int h = 0; h <= _maxHandicapForBoardSize(boardSize); h++)
                MenuItemButton(
                  onPressed: () {
                    if (handicap != h) {
                      onOptionClicked(newHandicap: h);
                    }
                  },
                  leadingIcon: Icon(
                    handicap == h
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                  ),
                  child: Text('$h'),
                )
            ],
            child: const Text('Handicap'),
          ),

        if (gameSettings)
          SubmenuButton(
            menuChildren: <Widget>[
              for (final k in [0.0, 0.5, 4.5, 5.5, 6.5, 7.5])
                MenuItemButton(
                  onPressed: () {
                    if (komi != k) {
                      onOptionClicked(newKomi: k);
                    }
                  },
                  leadingIcon: Icon(
                    komi == k ? Icons.check_box : Icons.check_box_outline_blank,
                  ),
                  child: Text('$k'),
                )
            ],
            child: const Text('Komi'),
          ),
      ],
      builder: (context, controller, child) {
        return IconButton(
          onPressed: () {
            controller.isOpen ? controller.close() : controller.open();
          },
          icon: Icon(compact ? Icons.more_vert : Icons.menu),
        );
      },
    );
  }

  int _maxHandicapForBoardSize(int size) => switch (size) {
        9 => 5,
        13 => 9,
        19 => 9,
        _ => 0,
      };
}
