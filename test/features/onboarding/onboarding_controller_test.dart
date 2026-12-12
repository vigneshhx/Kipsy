import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kipsy/core/database/app_database.dart';
import 'package:kipsy/core/database/vault_repository.dart';
import 'package:kipsy/features/onboarding/onboarding_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late VaultRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = VaultRepository(database);
  });

  tearDown(() => database.close());

  test('persists onboarding and screenshot access state', () async {
    final controller = await OnboardingController.create(
      vaultRepository: repository,
    );

    expect(controller.hasCompletedOnboarding, isFalse);
    expect(controller.screenshotAccessGranted, isFalse);

    await controller.setHasCompletedOnboarding(true);
    await controller.setScreenshotAccessGranted(true);

    final restoredController = await OnboardingController.create(
      vaultRepository: repository,
    );
    expect(restoredController.hasCompletedOnboarding, isTrue);
    expect(restoredController.screenshotAccessGranted, isTrue);
  });

  test('inserts a sample item into the local vault', () async {
    final controller = await OnboardingController.create(
      vaultRepository: repository,
    );

    final itemId = await controller.insertSampleLocalItem();
    final item = await repository.watchItemById(itemId).first;

    expect(item?.item.title, 'Offline inbox sample');
    expect(item?.item.content, contains('saved locally'));
    expect(item?.item.type, 'text');
    expect(item?.item.localPath, isEmpty);
  });
}
