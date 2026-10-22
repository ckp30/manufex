import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:manufex/core/error/exceptions.dart';

/// Posts a completed receipt. An empty endpoint accepts the payload locally
/// so Supabase can still be the remote write.
abstract class WarehouseReceiptApi {
  /// True when [postReceipt] sends the body to a remote endpoint.
  bool get deliversRemotely;

  Future<void> postReceipt(Map<String, dynamic> receipt);
}

class HttpWarehouseReceiptApi implements WarehouseReceiptApi {
  HttpWarehouseReceiptApi({String? endpoint, HttpClient? client})
    : _endpoint =
          endpoint ?? const String.fromEnvironment('WAREHOUSE_RECEIPT_URL'),
      _client = client;

  final String _endpoint;
  final HttpClient? _client;

  /// The browser has no `dart:io` client. Receipts stay in local storage there.
  @override
  bool get deliversRemotely => !kIsWeb && _endpoint.isNotEmpty;

  @override
  Future<void> postReceipt(Map<String, dynamic> receipt) async {
    if (!deliversRemotely) return;
    final client = _client ?? HttpClient();
    final request = await client.postUrl(Uri.parse(_endpoint));
    request.headers.contentType = ContentType.json;
    request.write(jsonEncode(receipt));
    final response = await request.close();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await response.drain<void>();
      throw CacheException(
        'Receipt API rejected the box (${response.statusCode}).',
      );
    }
    await response.drain<void>();
  }
}
