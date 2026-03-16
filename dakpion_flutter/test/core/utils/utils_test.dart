import 'package:flutter_test/flutter_test.dart';
import 'package:dakpion_chat/core/utils/validators.dart';
import 'package:dakpion_chat/core/utils/date_utils.dart';

void main() {
  group('Validators', () {
    test('email validation', () {
      expect(Validators.email(null), isNotNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid'), isNotNull);
      expect(Validators.email('test@example.com'), isNull);
      expect(Validators.email('user.name@domain.co'), isNull);
    });

    test('password validation', () {
      expect(Validators.password(null), isNotNull);
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password('validpass'), isNull);
    });

    test('required validation', () {
      expect(Validators.required(null), isNotNull);
      expect(Validators.required(''), isNotNull);
      expect(Validators.required('   '), isNotNull);
      expect(Validators.required('hello'), isNull);
    });
  });

  group('AppDateUtils', () {
    test('formatCallDuration formats correctly', () {
      expect(AppDateUtils.formatCallDuration(const Duration(seconds: 5)), '00:05');
      expect(AppDateUtils.formatCallDuration(const Duration(minutes: 3, seconds: 15)), '03:15');
      expect(AppDateUtils.formatCallDuration(const Duration(hours: 1, minutes: 5, seconds: 30)), '01:05:30');
    });

    test('formatChatListTime shows time for today', () {
      final now = DateTime.now();
      final result = AppDateUtils.formatChatListTime(now);
      // Should be a time format like "3:30 PM"
      expect(result, isNotEmpty);
    });

    test('formatMessageTime shows "now" for recent', () {
      final justNow = DateTime.now();
      expect(AppDateUtils.formatMessageTime(justNow), 'now');
    });
  });
}
