import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wqhub/main_page.dart';
import 'package:wqhub/routes.dart';
import 'package:wqhub/settings/shared_preferences_inherited_widget.dart';
import 'package:wqhub/settings/theme_notifier.dart';

class WeiqiHubApp extends StatefulWidget {
  const WeiqiHubApp({super.key});

  @override
  State<WeiqiHubApp> createState() => _WeiqiHubAppState();
}

class _WeiqiHubAppState extends State<WeiqiHubApp> {
  @override
  Widget build(BuildContext context) {
    final lightTheme = ThemeData(
      colorSchemeSeed: Colors.blueAccent,
      brightness: Brightness.light,
    );
    final darkTheme = ThemeData(
      colorSchemeSeed: Colors.blueAccent,
      brightness: Brightness.dark,
    );
    return ChangeNotifierProvider(
      create: (_) => ThemeNotifier(),
      child: Consumer<ThemeNotifier>(
        builder: (context, themeNotifier, _) {
          return MaterialApp(
            title: 'WeiqiHub',
            theme: lightTheme,
            darkTheme: darkTheme,
            themeMode: context.settings.themeMode,
            home: MainPage(
              destination: MainPageDestination.home,
            ),
            routes: routes,
            onGenerateRoute: onGenerateRoute,
            navigatorObservers: [routeObserver],
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }
}
