import 'dart:convert';
import 'dart:io';

import '../models.dart';

/// Réplica de ManifestClient.kt.
class ManifestClient {
  Future<DownloadManifest> fetch(String manifestUrl) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.getUrl(Uri.parse(manifestUrl));
      request.headers.set('Accept', 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 20));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode > 299) {
        throw Exception('Manifest HTTP ${response.statusCode}');
      }
      return _parseManifest(body);
    } finally {
      client.close(force: true);
    }
  }

  DownloadManifest _parseManifest(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    return DownloadManifest(
      version: (json['version'] as num).toInt(),
      url: json['url'] as String,
      compressedBytes: (json['compressed_bytes'] as num).toInt(),
      uncompressedBytes: (json['uncompressed_bytes'] as num).toInt(),
      sha256: (json['sha256'] as String).trim().toLowerCase(),
    );
  }
}
