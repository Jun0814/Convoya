import 'package:convoy_app/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('email must look like an email', () {
    expect(Validators.email(''), 'Enter your email.');
    expect(Validators.email('june'), 'Enter a valid email.');
    expect(Validators.email('june@example.com'), isNull);
  });

  test('password must be at least 6 characters', () {
    expect(Validators.password(''), 'Enter a password.');
    expect(Validators.password('123'), 'Use at least 6 characters.');
    expect(Validators.password('123456'), isNull);
  });

  test('confirm password must match', () {
    expect(
      Validators.confirmPassword('123456', 'abcdef'),
      'Passwords do not match.',
    );
    expect(Validators.confirmPassword('123456', '123456'), isNull);
  });
}
