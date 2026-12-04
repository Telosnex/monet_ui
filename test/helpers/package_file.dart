/// Reads a file of this package in the VM and in the browser.
///
/// [path] is relative to the package root and must start with `test/` or
/// `lib/`: `flutter test --platform chrome` serves only those directories.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package_file_io.dart'
    if (dart.library.js_interop) 'package_file_web.dart'
    as platform;

/// The bytes of the package file at [path].
Future<ByteData> readPackageBytes(String path) {
  if (!path.startsWith('test/') && !path.startsWith('lib/')) {
    throw ArgumentError.value(
      path,
      'path',
      'The browser can read only test/ and lib/',
    );
  }
  return platform.readPackageBytes(path);
}

/// The text of the UTF-8 package file at [path].
Future<String> readPackageString(String path) async {
  final bytes = await readPackageBytes(path);
  return utf8.decode(
    bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
  );
}
