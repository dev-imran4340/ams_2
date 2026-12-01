import 'package:geolocator/geolocator.dart';

import '../../../api/app_preferences.dart';
import '../../../api/exception_handler.dart';
import '../../../services/location_service.dart';
import '../../../services/push_notification_service.dart';
import '../model/settings_model.dart';

/// Repository for reading & persisting workplace & OS-synced app preferences.
class SettingsRepo {
  static const String _tag = 'SettingsRepo / SettingsScreen';
  final LocationService _locationService = LocationService();

  /// Checks whether OS GPS service is on and runtime location permission is granted
  /// without triggering a system permission popup.
  Future<bool> hasOsLocationAccess() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// Reads stored preferences from [AppPreferences] and syncs with OS location state.
  Future<WorkplaceSettingsModel> loadPreferences() async {
    try {
      final osLocationGranted = await hasOsLocationAccess();
      final appLocationPref = AppPreferences.isLocationEnabled;

      return WorkplaceSettingsModel(
        notificationsEnabled: AppPreferences.isNotificationsEnabled,
        locationEnabled: appLocationPref && osLocationGranted,
      );
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        e,
        tag: '$_tag -> loadPreferences() [${stackTrace.toString().split('\n').first}]',
        showToast: false,
      );
    }
    return const WorkplaceSettingsModel();
  }

  /// Enables/disables notifications dynamically across local prefs & PushNotificationService.
  Future<bool> setNotificationsEnabled(bool enabled) async {
    try {
      await PushNotificationService.instance.setNotificationsEnabled(enabled);
      return true;
    } catch (e, stackTrace) {
      ExceptionHandler.handle(
        e,
        tag: '$_tag -> setNotificationsEnabled() [${stackTrace.toString().split('\n').first}]',
      );
      return false;
    }
  }

  /// Persists the app-level location toggle preference.
  Future<void> setLocationEnabledPref(bool enabled) async {
    await AppPreferences.setLocationEnabled(enabled);
  }

  /// Checks/requests OS location service & runtime permission.
  Future<LocationResultStatus> requestOsLocationStatus() {
    return _locationService.checkStatus();
  }

  Future<bool> openLocationSettings() => _locationService.openLocationSettings();

  Future<bool> openAppSettings() => _locationService.openAppSettings();
}
