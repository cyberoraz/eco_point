import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/di.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'app/router.dart';
import 'data/repositories/collector_profile_repository.dart';
import 'presentation/collector/collector_cubit.dart';
import 'presentation/collect/weighing_cubit.dart';
import 'presentation/history/history_cubit.dart';
import 'presentation/home/home_cubit.dart';
import 'presentation/reports/reports_cubit.dart';
import 'presentation/settings/settings_cubit.dart';
import 'presentation/scanner/student_scanner_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await configureDependencies();
  await initializeDateFormatting('tr_TR');
  await initAppLanguage();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFF0F9FF),
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  runApp(const EcoCollectApp());
}

class EcoCollectApp extends StatelessWidget {
  const EcoCollectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false,
          create: (_) =>
              CollectorCubit(sl<CollectorProfileRepository>())..load(),
        ),
        BlocProvider(create: (_) => HomeCubit()),
        BlocProvider(create: (_) => StudentScannerBloc()),
        BlocProvider(create: (_) => HistoryCubit()),
        BlocProvider(create: (_) => ReportsCubit()),
        BlocProvider(create: (_) => SettingsCubit()),
        BlocProvider(create: (_) => WeighingCubit()),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, settings) => ValueListenableBuilder<AppLanguage>(
          valueListenable: appLanguage,
          builder: (context, language, _) => MaterialApp.router(
            key: ValueKey(language),
            title: 'EcoCollect',
            debugShowCheckedModeBanner: false,
            theme: buildEcoCollectTheme(),
            darkTheme: buildEcoCollectDarkTheme(),
            themeMode: settings.themeMode,
            routerConfig: router,
            builder: (context, child) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value:
                    (isDark
                            ? SystemUiOverlayStyle.light
                            : SystemUiOverlayStyle.dark)
                        .copyWith(
                          statusBarColor: Colors.transparent,
                          systemNavigationBarColor: isDark
                              ? const Color(0xFF07192A)
                              : const Color(0xFFF0F9FF),
                          systemNavigationBarIconBrightness: isDark
                              ? Brightness.light
                              : Brightness.dark,
                        ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          ),
        ),
      ),
    );
  }
}
