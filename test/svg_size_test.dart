import 'package:flutter_test/flutter_test.dart';
import 'package:pixkit/src/pix_renderer.dart';

void main() {
  test('copies the known side when width is missing', () {
    expect(
      fixSvgSize('<?xml?><svg xmlns="x" height="800"><g/></svg>'),
      '<?xml?><svg width="800" height="800" xmlns="x"><g/></svg>',
    );
  });

  test('uses browser defaults when both sides are missing', () {
    expect(
      fixSvgSize('<svg><g/></svg>'),
      '<svg width="300" height="150"><g/></svg>',
    );
  });

  test('replaces percentage sizes', () {
    expect(
      fixSvgSize('<svg width="100%" height="40px"/>'),
      '<svg width="40" height="40"/>',
    );
  });

  test('leaves sized or viewBox SVGs alone', () {
    const a = '<svg viewBox="0 0 10 10"/>';
    const b = '<svg width="10" height="20"/>';
    expect(fixSvgSize(a), a);
    expect(fixSvgSize(b), b);
  });
}
