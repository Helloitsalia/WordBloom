import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordbloom/features/premium/debug_membership_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const key = 'wordbloom_debug_pro_membership';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults to Free without stored membership', () async {
    expect(await DebugMembershipStore.load(), isFalse);
  });

  test('saves and reloads simulated Pro membership', () async {
    await DebugMembershipStore.save(true);

    expect(await DebugMembershipStore.load(), isTrue);
  });

  test('downgrade replaces stored Pro membership', () async {
    await DebugMembershipStore.save(true);
    await DebugMembershipStore.save(false);

    expect(await DebugMembershipStore.load(), isFalse);
  });

  test('invalid stored membership falls back to Free', () async {
    SharedPreferences.setMockInitialValues({key: 'invalid'});

    expect(await DebugMembershipStore.load(), isFalse);
  });

  test('rotation preference does not grant Pro access', () async {
    SharedPreferences.setMockInitialValues({
      'wordbloom_word_rotation_hours': 3,
    });

    expect(await DebugMembershipStore.load(), isFalse);
  });

  test('reload reads externally changed membership', () async {
    await DebugMembershipStore.save(true);

    SharedPreferences.setMockInitialValues({key: false});

    expect(await DebugMembershipStore.load(), isFalse);
  });
}
