import 'dart:async';

import 'package:bmi_calculator/core/constants/app_contants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'core/routes/app_pages.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_theme.dart';
import 'data/services/localization_service.dart';
import 'data/services/storage_service.dart';
import 'data/services/analytics_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The splash allows the first frame once its images are ready, so the
  // launch screen hands straight over to it without a blank flash.
  WidgetsBinding.instance.deferFirstFrame();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.systemOverlayStyle);
  await _waitUntilAppActive();
  await showCMP();

  final storageService = await StorageService().init();
  Get.put<StorageService>(storageService, permanent: true);

  await LocalizationService.init();
  LocalizationService.applyIntlLocale(storageService.getLanguage());
  final currentLocale = LocalizationService.getLocaleFromLanguage(
    storageService.getLanguage(),
  );

  runApp(BMIApp(initialLocale: currentLocale));
}

Future<void> _waitUntilAppActive() async {
  if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
    return;
  }
  final active = Completer<void>();
  final listener = AppLifecycleListener(
    onStateChange: (state) {
      if (state == AppLifecycleState.resumed && !active.isCompleted) {
        active.complete();
      }
    },
  );
  await active.future.timeout(const Duration(seconds: 3), onTimeout: () {});
  listener.dispose();
}

bool _isTabletScreen(Size screen) =>
    !screen.isEmpty && screen.shortestSide >= 600;

double _contentWidthFor(Size screen) =>
    _isTabletScreen(screen) ? screen.shortestSide : screen.width;

class BMIApp extends StatelessWidget {
  final Locale initialLocale;

  const BMIApp({super.key, required this.initialLocale});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return GetMaterialApp(
          title: 'app_name'.tr,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          themeMode: ThemeMode.light,
          translations: LocalizationService(),
          locale: initialLocale,
          fallbackLocale: LocalizationService.fallbackLocale,
          supportedLocales: LocalizationService.supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          initialRoute: AppPages.initial,
          getPages: AppPages.routes,
          navigatorObservers: [appRouteObserver, AnalyticsRouteObserver()],
          defaultTransition: Transition.cupertino,
          builder: (context, child) {
            Widget content = ScrollConfiguration(
              behavior: const AppScrollBehavior(),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                },
                child: child,
              ),
            );

            final mq = MediaQuery.of(context);
            // The app's text keeps the sizes it was designed with, whatever
            // font size or display size the device is set to.
            final scaled = mq.copyWith(textScaler: TextScaler.noScaling);
            content = MediaQuery(data: scaled, child: content);
            if (_isTabletScreen(mq.size)) {
              final double contentWidth = _contentWidthFor(mq.size);
              content = MediaQuery(
                data: scaled.copyWith(size: Size(contentWidth, mq.size.height)),
                child: content,
              );
              content = ColoredBox(
                color: AppPalette.background,
                child: Center(
                  child: SizedBox(width: contentWidth, child: content),
                ),
              );
            }
            return content;
          },
        );
      },
    );
  }
}
