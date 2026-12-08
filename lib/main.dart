import 'dart:async';
import 'dart:ui';
import 'package:ams_2/firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'app/api/app_preferences.dart';
import 'app/core/theme/app_theme.dart';
import 'app/core/theme/theme_controller.dart';
import 'app/core/utils/auto_scroll_navigator_observer.dart';
import 'app/core/utils/device_info_helper.dart';
import 'app/services/push_notification_service.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';

Future<void> main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Enable edge-to-edge so Android renders transparent bottom navigation like iOS
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Set system UI overlay defaults to prevent black/white flashes during screen transitions
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // Strict Production Safety: Completely suppress all console logs and telemetry in Release mode
  // if (kReleaseMode) {
  //   debugPrint = (String? message, {int? wrapWidth}) {};
  // }
  // Get.config(
  //   enableLog: kDebugMode,
  //   logWriterCallback: (String text, {bool isError = false}) {
  //     if (kDebugMode) {
  //       debugPrint(text);
  //     }
  //   },
  // );

  // Initialize GetStorage persistence (required synchronously to resolve initial route)
  await AppPreferences.init();
  Get.put(ThemeController(), permanent: true);

  // Intercept and gracefully silence known platform plugin race conditions
  // (e.g. camera_avfoundation buffer drain race condition during stopImageStream on iOS)
  PlatformDispatcher.instance.onError = (error, stack) {
    final errorStr = error.toString();
    final stackStr = stack.toString();
    if (errorStr.contains('Null check operator used on a null value') &&
        (stackStr.contains('AVFoundationCamera') || stackStr.contains('camera_avfoundation'))) {
      return true;
    }
    return false;
  };

  final initialRoute = _resolveInitialRoute();

  runApp(MyApp(initialRoute: initialRoute));

  // Run heavy / network-dependent initializations in background so app boots instantly
  unawaited(_runDeferredStartupTasks());
}

/// Resolves the initial route synchronously from cached AppPreferences.
String _resolveInitialRoute() {
  try {
    if (AppPreferences.isKioskProvisioned) {
      return Routes.KIOSK_MAIN;
    }

    final String? token = AppPreferences.token;
    final bool isLoggedIn = AppPreferences.isLoggedIn;

    if (token != null && token.trim().isNotEmpty && isLoggedIn) {
      return AppPreferences.isCompanyMode
          ? Routes.COMPANY_DASHBOARD
          : Routes.INDEX;
    }

    if (!AppPreferences.hasSeenOnboarding) {
      return Routes.ONBOARDING;
    }

    return Routes.LOGIN;
  } catch (_) {
    return Routes.LOGIN;
  }
}

/// Runs Firebase, Push Notifications, and Device Info setup asynchronously after first frame.
Future<void> _runDeferredStartupTasks() async {
  try {
    await Future.wait([
      DeviceInfoHelper.initDeviceInfo(),
      () async {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        await PushNotificationService.instance.initialize();
        await PushNotificationService.instance.registerDevicePushToken();
      }(),
    ]);
  } catch (_) {
    // Non-fatal background startup errors are safely ignored
  }
}

class MyApp extends StatefulWidget {
  final String initialRoute;

  const MyApp({super.key, required this.initialRoute});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    // final themeController = Get.find<ThemeController>();

    return ScreenUtilInit(
      designSize: const Size(375, 812), // Standard mobile reference frame
      minTextAdapt: true,
      splitScreenMode: true,
 fontSizeResolver: (fontSize, instance) {
            final screenWidth = instance.screenWidth;
            // Mobile (< 650px): exact default behavior of flutter_screenutil (scaleText)
            if (screenWidth < 650.0) {
              return (fontSize * instance.scaleText).toDouble();
            }
            // Tablet (650px - 1024px): slightly compact font scale for tablet mobile view
            else if (screenWidth < 1024.0) {
              return (fontSize * 0.92).toDouble();
            }
            // Desktop / Web (>= 1024px): standard desktop typography (1.0x)
            else {
              return fontSize.toDouble();
            }
          },
      builder: (context, child) {
        // Wrap entire app in a dismiss keyboard detector so tapping anywhere outside unfocuses
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: GetMaterialApp(
            title: 'AMS 2',
            debugShowCheckedModeBanner: false,
            enableLog: kDebugMode,
            // logWriterCallback: (String text, {bool isError = false}) {
            //   if (kDebugMode) {
            //     debugPrint(text);
            //   }
            // },
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.lightTheme,
            themeMode: ThemeMode.light,
            defaultTransition: Transition.cupertino,
            initialRoute: widget.initialRoute,
            getPages: AppPages.routes,
            navigatorObservers: [
              AutoScrollNavigatorObserver(),
            ],
          ),
        );
      },
    );
  }
}
