import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/app_preferences.dart';
import '../utils/app_colors.dart';
import 'app_color_theme.dart';
import 'app_theme.dart';

class ThemeController extends GetxController {
  final RxBool isDarkMode = false.obs;
  final Rx<AppColorTheme> activeColorTheme = AppColorTheme.defaultTheme.obs;
  final Rx<AppColorTheme?> customColorTheme = Rx<AppColorTheme?>(null);

  @override
  void onInit() {
    super.onInit();
    // App strictly supports Light Mode only regardless of OS dark mode setting
    isDarkMode.value = false;

    // Restore saved 4-color brand palette
    loadSavedColorTheme();
  }

  /// Loads persisted 4-color preset or custom theme from AppPreferences and applies it.
  void loadSavedColorTheme() {
    final savedCustom = AppPreferences.customColorTheme;
    if (savedCustom != null) {
      customColorTheme.value = AppColorTheme.fromJson(savedCustom);
    }

    final savedId = AppPreferences.colorThemeId;
    AppColorTheme resolved = AppColorTheme.defaultTheme;

    if (savedId == AppColorTheme.customId && customColorTheme.value != null) {
      resolved = customColorTheme.value!;
    } else if (savedId != null) {
      resolved = AppColorTheme.presets.firstWhere(
        (preset) => preset.id == savedId,
        orElse: () => AppColorTheme.defaultTheme,
      );
    }

    _applyColorTheme(resolved, forceRebuild: false);
  }

  /// Selects one of the built-in 4-color presets and persists it.
  Future<void> selectPresetTheme(AppColorTheme preset) async {
    await AppPreferences.setColorThemeId(preset.id);
    _applyColorTheme(preset, forceRebuild: true);
  }

  /// Saves and applies a user-created 4-color custom theme.
  Future<void> saveCustomTheme({
    required Color primary,
    required Color litePrimary,
    required Color secondary,
    required Color liteSecondary,
  }) async {
    final custom = AppColorTheme(
      id: AppColorTheme.customId,
      name: 'Custom Theme',
      subtitle: 'Your custom 4-color palette',
      primary: primary,
      litePrimary: litePrimary,
      secondary: secondary,
      liteSecondary: liteSecondary,
    );
    customColorTheme.value = custom;
    await AppPreferences.setCustomColorTheme(custom.toJson());
    await AppPreferences.setColorThemeId(AppColorTheme.customId);
    _applyColorTheme(custom, forceRebuild: true);
  }

  void _applyColorTheme(AppColorTheme theme, {required bool forceRebuild}) {
    activeColorTheme.value = theme;
    AppColors.applyPalette(
      primary: theme.primary,
      litePrimary: theme.litePrimary,
      secondary: theme.secondary,
      liteSecondary: theme.liteSecondary,
    );

    if (forceRebuild && Get.key.currentState != null) {
      Get.changeThemeMode(ThemeMode.light);
      Get.changeTheme(AppTheme.lightTheme);
      Get.forceAppUpdate();
    }
  }

  Future<void> toggleTheme(bool value) async {
    isDarkMode.value = false;
    await AppPreferences.setDarkMode(false);
    Get.changeThemeMode(ThemeMode.light);
    Get.changeTheme(AppTheme.lightTheme);
    Get.forceAppUpdate();
  }
}
