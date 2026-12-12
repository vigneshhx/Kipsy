import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/vault_repository.dart';

class OnboardingController {
  OnboardingController._({
    required this._preferences,
    required this._vaultRepository,
  });

  static const _hasCompletedOnboardingKey = 'hasCompletedOnboarding';
  static const _screenshotAccessGrantedKey = 'screenshotAccessGranted';

  final SharedPreferences _preferences;
  final VaultRepository _vaultRepository;

  bool get hasCompletedOnboarding =>
      _preferences.getBool(_hasCompletedOnboardingKey) ?? false;

  bool get screenshotAccessGranted =>
      _preferences.getBool(_screenshotAccessGrantedKey) ?? false;

  static Future<OnboardingController> create({
    required VaultRepository vaultRepository,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    return OnboardingController._(
      preferences: preferences,
      vaultRepository: vaultRepository,
    );
  }

  Future<void> setHasCompletedOnboarding(bool value) async {
    final saved = await _preferences.setBool(_hasCompletedOnboardingKey, value);
    if (!saved) {
      throw StateError('Unable to save onboarding completion state');
    }
  }

  Future<void> setScreenshotAccessGranted(bool value) async {
    final saved = await _preferences.setBool(
      _screenshotAccessGrantedKey,
      value,
    );
    if (!saved) {
      throw StateError('Unable to save screenshot access state');
    }
  }

  Future<int> insertSampleLocalItem() => _vaultRepository.insertItem(
    title: 'Offline inbox sample',
    content: 'This sample item is saved locally and available offline.',
    url: '',
    type: 'text',
    localPath: '',
  );
}
