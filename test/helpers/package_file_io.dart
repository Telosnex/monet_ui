import 'dart:io';
import 'dart:typed_data';

/// Tests run with the package root as the current directory.
Future<ByteData> readPackageBytes(String path) async =>
    ByteData.sublistView(await File(path).readAsBytes());
