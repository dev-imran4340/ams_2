import 'package:ams_2/app/api/app_preferences.dart';
import 'package:ams_2/app/core/theme/app_color_theme.dart';
import 'package:ams_2/app/core/theme/theme_controller.dart';
import 'package:ams_2/app/core/utils/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      return '.';
    });

    await AppPreferences.init();
  });

  tearDown(() {
    Get.reset();
  });

  group('4-Color Dynamic Brand Theme Tests', () {
    test('Preset themes contain 4 presets with 4 brand colors each', () {
      expect(AppColorTheme.presets.length, 4);
      expect(AppColorTheme.defaultTheme.id, 'crimson');
      expect(
        AppColorTheme.presets.any((p) => p.id == 'navy_teal'),
        isTrue,
      );
    });

    test('ThemeController switches preset and updates AppColors', () async {
      final controller = ThemeController()..onInit();
      final navyPreset = AppColorTheme.presets.firstWhere(
        (p) => p.id == 'navy_teal',
      );

      await controller.selectPresetTheme(navyPreset);

      expect(AppColors.primary, navyPreset.primary);
      expect(AppColors.litePrimary, navyPreset.litePrimary);
      expect(AppColors.secondary, navyPreset.secondary);
      expect(AppColors.liteSecondary, navyPreset.liteSecondary);
      expect(AppPreferences.colorThemeId, 'navy_teal');
    });

    test('ThemeController saves and restores custom 4-color theme', () async {
      final controller = ThemeController()..onInit();
      const customPrimary = Color(0xFF123456);
      const customLitePrimary = Color(0xFFAABBCC);
      const customSecondary = Color(0xFF654321);
      const customLiteSecondary = Color(0xFFDDEEFF);

      await controller.saveCustomTheme(
        primary: customPrimary,
        litePrimary: customLitePrimary,
        secondary: customSecondary,
        liteSecondary: customLiteSecondary,
      );

      expect(AppColors.primary, customPrimary);
      expect(AppColors.litePrimary, customLitePrimary);
      expect(AppColors.secondary, customSecondary);
      expect(AppColors.liteSecondary, customLiteSecondary);
      expect(AppPreferences.colorThemeId, AppColorTheme.customId);

      // Re-instantiate and verify restoration from AppPreferences
      final restored = ThemeController()..onInit();
      expect(restored.activeColorTheme.value.id, AppColorTheme.customId);
      expect(restored.activeColorTheme.value.primary, customPrimary);
      expect(restored.activeColorTheme.value.secondary, customSecondary);
    });
  });
}
