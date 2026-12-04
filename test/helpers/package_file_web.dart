import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// `flutter test --platform chrome` serves `test/` at the root of its server
/// and `lib/` at `/packages/monet_ui/`.
Future<ByteData> readPackageBytes(String path) async {
  final url = path.startsWith('lib/')
      ? '/packages/monet_ui/${path.substring('lib/'.length)}'
      : '/${path.substring('test/'.length)}';
  final response = await web.window.fetch(url.toJS).toDart;
  if (!response.ok) {
    throw StateError('GET $url for $path: HTTP ${response.status}');
  }
  final buffer = await response.arrayBuffer().toDart;
  return ByteData.view(buffer.toDart);
}
