/// Data model representing local workplace & app preferences.
class WorkplaceSettingsModel {
  final bool notificationsEnabled;
  final bool locationEnabled;

  const WorkplaceSettingsModel({
    this.notificationsEnabled = true,
    this.locationEnabled = true,
  });

  WorkplaceSettingsModel copyWith({
    bool? notificationsEnabled,
    bool? locationEnabled,
  }) {
    return WorkplaceSettingsModel(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      locationEnabled: locationEnabled ?? this.locationEnabled,
    );
  }
}

/// Static FAQ entry for the Help & Support screen.
class HelpFaqItem {
  final String question;
  final String answer;

  const HelpFaqItem({required this.question, required this.answer});
}
