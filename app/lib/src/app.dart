import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kronoer/l10n/app_localizations.dart';
import 'package:kronoer/src/lock/lock_screen.dart';
import 'package:kronoer/src/reminder/writing_reminder.dart';
import 'package:kronoer/src/router.dart';
import 'package:kronoer/src/settings/settings.dart';
import 'package:kronoer/src/theme/bold_text.dart';
import 'package:kronoer/src/theme/colors.dart';
import 'package:kronoer/src/theme/system_bars.dart';
import 'package:kronoer/src/theme/theme.dart';
import 'package:kronoer/src/update/update_check.dart';
import 'package:material_ui/material_ui.dart';

/// The app root: theme, languages and system bars. Which screen shows is up
/// to [routerProvider].
class KronoerApp extends ConsumerWidget {
  const KronoerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Started with the app, which schedules the Writing reminder anew.
    ref.listen(writingReminderProvider, (_, _) {});
    // Started with the app too: Kronoer Preview's check for a new version.
    ref.listen(updateCheckProvider, (_, _) {});

    return KronoerMaterialApp(router: ref.watch(routerProvider));
  }
}

/// What every run of Kronoer shows its [router] in, the app's own and a
/// share from another app: the theme, the languages, the system bars, and
/// App lock over everything.
class KronoerMaterialApp extends ConsumerWidget {
  const KronoerMaterialApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Kronoer',
      theme: buildTheme(lightColorScheme),
      darkTheme: buildTheme(darkColorScheme),
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(languageProvider).locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsFor(Theme.of(context).colorScheme),
        child: BoldTextTheme(child: AppLockGate(child: child!)),
      ),
    );
  }
}
