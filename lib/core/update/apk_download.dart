import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'github_releases.dart';
import 'update_models.dart';

const _connectTimeout = Duration(seconds: 15);
const _idleTimeout = Duration(seconds: 30);
const _maxRedirects = 5;
const _userAgent = 'BoothForYou';

/// Unduh APK rilis ke folder kerja: `update.part`, `update.apk`, `meta.json`
/// (tag + digest + ukuran + url) supaya unduhan bisa dilanjutkan.
class ApkDownloader {
  ApkDownloader({required this.client, required this.dir});

  final http.Client client;
  final Directory dir;

  File get _partFile => File('${dir.path}/update.part');
  File get _apkFile => File('${dir.path}/update.apk');
  File get _metaFile => File('${dir.path}/meta.json');

  Future<File> download(
    AppRelease release, {
    required void Function(int received, int total) onProgress,
  }) async {
    await dir.create(recursive: true);
    await _syncMeta(release);
    if (await _apkIsValid(release)) return _apkFile;

    for (var attempt = 0; attempt < 2; attempt++) {
      final start = await _partFile.exists() ? await _partFile.length() : 0;
      if (start > release.apkSize) {
        await _deleteArtifacts();
        throw const UpdateException(UpdateError.invalidApk, 'part > apk');
      }
      await _writeMeta(release);
      if (start < release.apkSize) {
        await _fetch(release, start, onProgress);
      }
      onProgress(release.apkSize, release.apkSize);

      if (await _partFile.length() != release.apkSize) {
        await _deleteArtifacts();
        throw const UpdateException(UpdateError.checksum, 'size mismatch');
      }
      if (await _fileSha256(_partFile) == release.sha256) {
        if (await _apkFile.exists()) await _apkFile.delete();
        return _partFile.rename(_apkFile.path);
      }
      if (await _partFile.exists()) await _partFile.delete();
      if (attempt == 1) {
        await _deleteArtifacts();
        throw const UpdateException(UpdateError.checksum, 'digest mismatch');
      }
    }
    throw const UpdateException(UpdateError.checksum, 'unreachable');
  }

  /// Hapus sisa unduhan yang bukan untuk [release] (tag/digest/ukuran beda).
  Future<void> _syncMeta(AppRelease release) async {
    if (!await _metaFile.exists()) return;
    Map<String, Object?>? meta;
    try {
      final decoded = jsonDecode(await _metaFile.readAsString());
      if (decoded is Map<String, Object?>) meta = decoded;
    } on FormatException {
      meta = null;
    } on FileSystemException {
      meta = null;
    }
    final same = meta != null &&
        meta['tag'] == release.tag &&
        meta['sha256'] == release.sha256 &&
        meta['size'] == release.apkSize &&
        meta['url'] == release.apkUrl.toString();
    if (!same) await _deleteArtifacts();
  }

  Future<void> _writeMeta(AppRelease release) => _metaFile.writeAsString(
        jsonEncode({
          'tag': release.tag,
          'sha256': release.sha256,
          'size': release.apkSize,
          'url': release.apkUrl.toString(),
        }),
        flush: true,
      );

  Future<bool> _apkIsValid(AppRelease release) async {
    if (!await _apkFile.exists()) return false;
    if (await _apkFile.length() != release.apkSize) return false;
    return await _fileSha256(_apkFile) == release.sha256;
  }

  Future<void> _deleteArtifacts() async {
    for (final file in [_partFile, _apkFile, _metaFile]) {
      try {
        if (await file.exists()) await file.delete();
      } on FileSystemException {
        // Best effort: file sisa tidak boleh menggagalkan alur.
      }
    }
  }

  /// GET [release.apkUrl] dengan redirect manual (setiap host dicek), mulai
  /// dari byte [start]. 206 melanjutkan `.part`, 200 menulis ulang dari nol.
  Future<void> _fetch(
    AppRelease release,
    int start,
    void Function(int received, int total) onProgress,
  ) async {
    var uri = release.apkUrl;
    http.StreamedResponse response = await _send(uri, start);
    var hops = 0;
    while (response.isRedirect) {
      final location = response.headers['location'];
      if (location == null || hops >= _maxRedirects) {
        throw const UpdateException(UpdateError.server, 'redirect');
      }
      hops++;
      uri = uri.resolve(location);
      response = await _send(uri, start);
    }

    final status = response.statusCode;
    final append = status == 206;
    if (!append && status != 200) {
      throw UpdateException(UpdateError.server, 'HTTP $status');
    }

    final hasher = sha256.startChunkedConversion(_DigestSink());
    if (append && start > 0) {
      await for (final chunk in _partFile.openRead()) {
        hasher.add(chunk);
      }
    }
    final sink =
        _partFile.openWrite(mode: append ? FileMode.append : FileMode.write);
    var received = append ? start : 0;
    onProgress(received, release.apkSize);
    try {
      await for (final chunk in response.stream.timeout(_idleTimeout)) {
        hasher.add(chunk);
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, release.apkSize);
      }
      await sink.flush();
    } on TimeoutException {
      throw const UpdateException(UpdateError.network, 'idle timeout');
    } on SocketException catch (e) {
      throw UpdateException(UpdateError.network, '$e');
    } on http.ClientException catch (e) {
      throw UpdateException(UpdateError.network, '$e');
    } on IOException catch (e) {
      throw UpdateException(UpdateError.network, '$e');
    } finally {
      await sink.close();
    }
  }

  Future<http.StreamedResponse> _send(Uri uri, int start) async {
    if (!isAllowedApkHost(uri)) {
      throw UpdateException(UpdateError.invalidApk, 'host ${uri.host}');
    }
    final request = http.Request('GET', uri)..followRedirects = false;
    request.headers['User-Agent'] = _userAgent;
    if (start > 0) request.headers['Range'] = 'bytes=$start-';
    try {
      return await client.send(request).timeout(_connectTimeout);
    } on TimeoutException {
      throw const UpdateException(UpdateError.network, 'connect timeout');
    } on SocketException catch (e) {
      throw UpdateException(UpdateError.network, '$e');
    } on http.ClientException catch (e) {
      throw UpdateException(UpdateError.network, '$e');
    } on IOException catch (e) {
      throw UpdateException(UpdateError.network, '$e');
    }
  }

  Future<String> _fileSha256(File file) async {
    final digestSink = _DigestSink();
    final hasher = sha256.startChunkedConversion(digestSink);
    await for (final chunk in file.openRead()) {
      hasher.add(chunk);
    }
    hasher.close();
    return digestSink.value?.toString() ?? '';
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
