import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/core/links/link_launcher.dart';

void main() {
  test('refuses anything that is not https without asking the platform',
      () async {
    const launcher = UrlLinkLauncher();

    expect(await launcher.open('http://example.com/'), isFalse);
    expect(await launcher.open('javascript:alert(1)'), isFalse);
    expect(await launcher.open('not a url'), isFalse);
  });
}
