import 'package:flutter/material.dart';

/// Immutable data model representing a single onboarding slide.
class OnboardingPageModel {
  final String title;
  final String body;
  final String imagePath;
  final IconData accentIcon;

  const OnboardingPageModel({
    required this.title,
    required this.body,
    required this.imagePath,
    required this.accentIcon,
  });
}
