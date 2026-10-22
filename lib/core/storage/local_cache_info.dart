import 'dart:io';

import 'package:manufex/core/constants/app_constants.dart';
import 'package:path_provider/path_provider.dart';

String formatByteSize(int bytes) {
  if (bytes < 1024) {
    return '$bytes B';
  }
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Size of the on-device Hive directory used for operational records.
Future<int> measureLocalCacheBytes() async {
  final documents = await getApplicationDocumentsDirectory();
  final cache = Directory('${documents.path}/${AppConstants.hiveSubDir}');
  if (!cache.existsSync()) {
    return 0;
  }
  var total = 0;
  await for (final entity in cache.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      total += await entity.length();
    }
  }
  return total;
}
