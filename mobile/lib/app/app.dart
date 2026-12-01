import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../presentation/home/home_screen.dart';
import 'app_controller.dart';
import 'l10n/app_languages.dart';
import 'theme/app_theme.dart';

class AneesiApp extends StatelessWidget {
  final AppController controller;

  const AneesiApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final lang = AppLanguages.byCode(controller.languageCode);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: controller.l10n.appTitle,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          locale: Locale(lang.materialLocaleFallback),
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
            Locale('fr'),
            Locale('ur'),
            Locale('id'),
            Locale('ms'),
            Locale('tr'),
            Locale('bn'),
            Locale('es'),
            Locale('de'),
            Locale('ru'),
            Locale('zh'),
            Locale('fa'),
            Locale('hi'),
            Locale('sw'),
            Locale('uz'),
            Locale('az'),
            Locale('bs'),
            Locale('sq'),
            Locale('pt'),
            Locale('it'),
            Locale('ja'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return Directionality(
              textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeScreen(controller: controller),
        );
      },
    );
  }
}
