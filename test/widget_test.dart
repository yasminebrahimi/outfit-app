import 'package:flutter_test/flutter_test.dart';
import 'package:outfit_app/api.dart';

void main() {
  test('API error codes become friendly text', () {
    expect(friendlyError('ml_endpoint_error'), contains('waking up'));
    expect(friendlyError('plan_limit_items'), contains('free limit'));
    expect(friendlyError('something_new'), contains('went wrong'));
  });
}
