import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/core/network/service_origin.dart';

void main() {
  test('accepts HTTPS service origins', () {
    expect(
      isSupportedServiceOrigin(Uri.parse('https://api.example.test')),
      isTrue,
    );
  });

  test(
    'accepts only opted-in loopback proxy HTTP for local Android builds',
    () {
      expect(
        isSupportedServiceOrigin(
          Uri.parse('http://127.0.0.1:4200'),
          allowLocalDevelopmentHttp: true,
        ),
        isTrue,
      );
      expect(
        isSupportedServiceOrigin(
          Uri.parse('http://localhost:4200'),
          allowLocalDevelopmentHttp: true,
        ),
        isTrue,
      );
      for (final origin in [
        'http://127.0.0.1:4200',
        'http://127.0.0.1:8081',
        'http://10.0.2.2:4200',
        'http://api.example.test:4200',
        'http://127.0.0.1:4200/api',
      ]) {
        expect(
          isSupportedServiceOrigin(Uri.parse(origin)),
          isFalse,
          reason: origin,
        );
        if (origin != 'http://127.0.0.1:4200') {
          expect(
            isSupportedServiceOrigin(
              Uri.parse(origin),
              allowLocalDevelopmentHttp: true,
            ),
            isFalse,
            reason: origin,
          );
        }
      }
    },
  );
}
