import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum AudioPackStatus {
  notDownloaded,
  downloading,
  installed,
  error,
}

/// Metadata for each downloadable offline Piper Neural German voice pack.
class AudioPackSpec {
  const AudioPackSpec({
    required this.id,
    required this.title,
    required this.remoteBinName,
    required this.remoteIndexName,
    required this.localBinName,
    required this.localIndexName,
    required this.approxSizeMb,
  });

  final String id;
  final String title;
  final String remoteBinName;
  final String remoteIndexName;
  final String localBinName;
  final String localIndexName;
  final int approxSizeMb;

  static const List<AudioPackSpec> allPacks = [
    AudioPackSpec(
      id: 'a1_a2',
      title: 'A1 & A2 Voice Pack',
      remoteBinName: 'german_pack.bin',
      remoteIndexName: 'german_pack_index.json',
      localBinName: 'german_pack_v3_cc0.bin',
      localIndexName: 'german_pack_index_v3_cc0.json',
      approxSizeMb: 42,
    ),
    AudioPackSpec(
      id: 'b1',
      title: 'B1 Voice Pack',
      remoteBinName: 'german_b1_pack.bin',
      remoteIndexName: 'german_b1_pack_index.json',
      localBinName: 'german_b1_pack_v2_cc0.bin',
      localIndexName: 'german_b1_pack_index_v2_cc0.json',
      approxSizeMb: 15,
    ),
    AudioPackSpec(
      id: 'b2',
      title: 'B2 Voice Pack',
      remoteBinName: 'german_b2_pack.bin',
      remoteIndexName: 'german_b2_pack_index.json',
      localBinName: 'german_b2_pack_v2_cc0.bin',
      localIndexName: 'german_b2_pack_index_v2_cc0.json',
      approxSizeMb: 16,
    ),
    AudioPackSpec(
      id: 'c1',
      title: 'C1 Voice Pack',
      remoteBinName: 'german_c1_pack.bin',
      remoteIndexName: 'german_c1_pack_index.json',
      localBinName: 'german_c1_pack_v2_cc0.bin',
      localIndexName: 'german_c1_pack_index_v2_cc0.json',
      approxSizeMb: 13,
    ),
    AudioPackSpec(
      id: 'c2',
      title: 'C2 Voice Pack',
      remoteBinName: 'german_c2_pack.bin',
      remoteIndexName: 'german_c2_pack_index.json',
      localBinName: 'german_c2_pack_v2_cc0.bin',
      localIndexName: 'german_c2_pack_index_v2_cc0.json',
      approxSizeMb: 12,
    ),
  ];

  static AudioPackSpec? byId(String id) {
    for (final spec in allPacks) {
      if (spec.id == id) return spec;
    }
    return null;
  }
}

class AudioPackState {
  const AudioPackState({
    required this.status,
    this.progress = 0.0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.installedSizeBytes = 0,
    this.errorMessage,
  });

  static const notDownloaded =
      AudioPackState(status: AudioPackStatus.notDownloaded);

  final AudioPackStatus status;
  final double progress;
  final int receivedBytes;
  final int totalBytes;
  final int installedSizeBytes;
  final String? errorMessage;

  String formattedSize(int fallbackMb) {
    final bytes = status == AudioPackStatus.installed
        ? installedSizeBytes
        : totalBytes;
    if (bytes <= 0) return '~$fallbackMb MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

abstract class AudioPackManager {
  ValueListenable<Map<String, AudioPackState>> get states;
  Future<void> refreshAll();
  Future<void> downloadPack(String packId);
  void cancelDownload(String packId);
  Future<void> deletePack(String packId);
  void dispose();
}

/// Streams per-level offline Piper Neural German voice packs from Cloudflare R2
/// straight to app support storage via Dart's built-in [HttpClient]
/// (zero extra SDKs, near-zero RAM during download).
class R2AudioPackManager implements AudioPackManager {
  R2AudioPackManager({
    this.baseUrl =
        'https://pub-6a10b3f0eb1e4b6fbdc7f29e81e81893.r2.dev/decklearn',
    this.onPackChanged,
  }) {
    unawaited(refreshAll());
  }

  final String baseUrl;
  final Future<void> Function()? onPackChanged;

  final ValueNotifier<Map<String, AudioPackState>> _states = ValueNotifier({
    for (final spec in AudioPackSpec.allPacks)
      spec.id: AudioPackState.notDownloaded,
  });
  final Map<String, HttpClient> _activeClients = {};
  final Set<String> _cancelledIds = {};

  @override
  ValueListenable<Map<String, AudioPackState>> get states => _states;

  void _setPackState(String packId, AudioPackState next) {
    final copy = Map<String, AudioPackState>.of(_states.value);
    copy[packId] = next;
    _states.value = copy;
  }

  Future<(File, File)> _localFiles(AudioPackSpec spec) async {
    final dir = await getApplicationSupportDirectory();
    return (
      File(p.join(dir.path, spec.localBinName)),
      File(p.join(dir.path, spec.localIndexName)),
    );
  }

  @override
  Future<void> refreshAll() async {
    final copy = Map<String, AudioPackState>.of(_states.value);
    for (final spec in AudioPackSpec.allPacks) {
      if (copy[spec.id]?.status == AudioPackStatus.downloading) continue;
      try {
        final (packFile, indexFile) = await _localFiles(spec);
        if (packFile.existsSync() &&
            indexFile.existsSync() &&
            packFile.lengthSync() > 100 * 1024) {
          copy[spec.id] = AudioPackState(
            status: AudioPackStatus.installed,
            progress: 1.0,
            installedSizeBytes: packFile.lengthSync(),
          );
        } else {
          copy[spec.id] = AudioPackState.notDownloaded;
        }
      } catch (_) {
        copy[spec.id] = AudioPackState.notDownloaded;
      }
    }
    _states.value = copy;
  }

  @override
  Future<void> downloadPack(String packId) async {
    final spec = AudioPackSpec.byId(packId);
    if (spec == null) return;
    if (_states.value[packId]?.status == AudioPackStatus.downloading) return;

    _cancelledIds.remove(packId);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    _activeClients[packId] = client;

    _setPackState(
      packId,
      const AudioPackState(status: AudioPackStatus.downloading, progress: 0.0),
    );

    File? tmpIdx;
    File? tmpBin;
    try {
      final (packFile, indexFile) = await _localFiles(spec);
      tmpIdx = File('${indexFile.path}.tmp');
      tmpBin = File('${packFile.path}.tmp');

      await _downloadToFile(
        packId: packId,
        client: client,
        url: Uri.parse('$baseUrl/${spec.remoteIndexName}'),
        target: tmpIdx,
        reportProgress: false,
      );
      if (_cancelledIds.contains(packId)) {
        await _safeDelete(tmpIdx);
        _setPackState(packId, AudioPackState.notDownloaded);
        return;
      }

      final totalWritten = await _downloadToFile(
        packId: packId,
        client: client,
        url: Uri.parse('$baseUrl/${spec.remoteBinName}'),
        target: tmpBin,
        reportProgress: true,
      );
      if (_cancelledIds.contains(packId)) {
        await _safeDelete(tmpIdx);
        await _safeDelete(tmpBin);
        _setPackState(packId, AudioPackState.notDownloaded);
        return;
      }

      if (indexFile.existsSync()) await indexFile.delete();
      if (packFile.existsSync()) await packFile.delete();
      await tmpIdx.rename(indexFile.path);
      await tmpBin.rename(packFile.path);

      _setPackState(
        packId,
        AudioPackState(
          status: AudioPackStatus.installed,
          progress: 1.0,
          installedSizeBytes: totalWritten,
        ),
      );
      await onPackChanged?.call();
    } catch (_) {
      await _safeDelete(tmpIdx);
      await _safeDelete(tmpBin);
      if (_cancelledIds.contains(packId)) {
        _setPackState(packId, AudioPackState.notDownloaded);
      } else {
        _setPackState(
          packId,
          const AudioPackState(
            status: AudioPackStatus.error,
            errorMessage: 'Download failed. Check connection or try again.',
          ),
        );
      }
    } finally {
      client.close(force: true);
      if (identical(_activeClients[packId], client)) {
        _activeClients.remove(packId);
      }
    }
  }

  Future<int> _downloadToFile({
    required String packId,
    required HttpClient client,
    required Uri url,
    required File target,
    required bool reportProgress,
  }) async {
    final request = await client.getUrl(url);
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }

    final total = response.contentLength > 0 ? response.contentLength : 0;
    final sink = target.openWrite();
    var received = 0;
    var lastNotified = 0;

    try {
      await for (final chunk in response) {
        if (_cancelledIds.contains(packId)) break;
        sink.add(chunk);
        received += chunk.length;
        if (reportProgress &&
            (received - lastNotified >= 131072 || received == total)) {
          lastNotified = received;
          _setPackState(
            packId,
            AudioPackState(
              status: AudioPackStatus.downloading,
              progress: total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0,
              receivedBytes: received,
              totalBytes: total,
            ),
          );
        }
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
    return received;
  }

  @override
  void cancelDownload(String packId) {
    _cancelledIds.add(packId);
    _activeClients.remove(packId)?.close(force: true);
  }

  @override
  Future<void> deletePack(String packId) async {
    final spec = AudioPackSpec.byId(packId);
    if (spec == null) return;
    cancelDownload(packId);
    try {
      final (packFile, indexFile) = await _localFiles(spec);
      await _safeDelete(packFile);
      await _safeDelete(indexFile);
    } catch (_) {}
    _setPackState(packId, AudioPackState.notDownloaded);
    await onPackChanged?.call();
  }

  Future<void> _safeDelete(File? file) async {
    if (file == null) return;
    try {
      if (file.existsSync()) await file.delete();
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final id in List<String>.of(_activeClients.keys)) {
      cancelDownload(id);
    }
    _states.dispose();
  }
}

/// No-op implementation for tests.
class NoopAudioPackManager implements AudioPackManager {
  NoopAudioPackManager();

  final ValueNotifier<Map<String, AudioPackState>> _states = ValueNotifier({
    for (final spec in AudioPackSpec.allPacks)
      spec.id: AudioPackState.notDownloaded,
  });

  @override
  ValueListenable<Map<String, AudioPackState>> get states => _states;

  @override
  Future<void> refreshAll() async {}

  @override
  Future<void> downloadPack(String packId) async {}

  @override
  void cancelDownload(String packId) {}

  @override
  Future<void> deletePack(String packId) async {}

  @override
  void dispose() => _states.dispose();
}
