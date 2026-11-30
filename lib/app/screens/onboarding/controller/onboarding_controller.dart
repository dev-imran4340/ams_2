import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../model/onboarding_page_model.dart';
import '../repo/onboarding_repo.dart';

/// GetX Controller managing onboarding slide transitions, auto-play, and completion.
class OnboardingController extends GetxController {
  final OnboardingRepo repo;

  OnboardingController({required this.repo});

  final PageController pageController = PageController();
  final RxInt currentIndex = 0.obs;
  final RxBool isLoading = false.obs;

  late final List<OnboardingPageModel> pages;
  Timer? _autoPlayTimer;

  bool get isLastPage => currentIndex.value == pages.length - 1;

  @override
  void onInit() {
    super.onInit();
    pages = repo.getOnboardingSlides();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (isClosed || !pageController.hasClients) {
        timer.cancel();
        return;
      }
      if (currentIndex.value >= pages.length - 1) {
        timer.cancel();
        return;
      }
      final nextIndex = currentIndex.value + 1;
      pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  /// Stops auto-play when the user manually swipes or taps controls.
  void cancelAutoPlay() {
    _autoPlayTimer?.cancel();
    _autoPlayTimer = null;
  }

  void onPageChanged(int index) {
    currentIndex.value = index;
    if (index >= pages.length - 1) {
      cancelAutoPlay();
    }
  }

  Future<void> goToPage(int index) async {
    if (index < 0 || index >= pages.length || !pageController.hasClients) return;
    cancelAutoPlay();
    await pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> nextPage() async {
    if (isLoading.value || isLastPage || !pageController.hasClients) return;
    cancelAutoPlay();
    await pageController.animateToPage(
      currentIndex.value + 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  /// Persists first-time onboarding completion and navigates to Login.
  Future<void> completeOnboarding() async {
    if (isLoading.value) return;
    cancelAutoPlay();
    try {
      isLoading.value = true;
      await repo.markOnboardingSeen();
      Get.offAllNamed(Routes.LOGIN);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _autoPlayTimer?.cancel();
    pageController.dispose();
    super.onClose();
  }
}
