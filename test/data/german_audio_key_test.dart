import 'dart:convert';
import 'dart:io';

import 'package:decklearn/data/services/tts_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GermanAudioKey.forText matches pure-CC0 R2 pack index on disk', () {
    final indexFile = File('r2_upload/german_pack_index.json');
    final binFile = File('r2_upload/german_pack.bin');
    expect(indexFile.existsSync(), isTrue);
    expect(binFile.existsSync(), isTrue);

    final index =
        jsonDecode(indexFile.readAsStringSync()) as Map<String, dynamic>;
    final binLength = binFile.lengthSync();
    expect(index.length, 4369);

    final samples = [
      'Guten Tag',
      'Guten Tag! Wie geht es Ihnen heute?',
      'das Brot',
      'Vorsicht, der Notausgang muss immer frei bleiben!',
    ];
    for (final text in samples) {
      final key = GermanAudioKey.forText(text);
      expect(key.length, 16);
      expect(RegExp(r'^[0-9a-f]{16}$').hasMatch(key), isTrue);
      final entry = index[key] as List<dynamic>?;
      expect(entry, isNotNull, reason: 'Missing audio index entry for "$text"');
      final offset = entry![0] as int;
      final length = entry[1] as int;
      expect(length, greaterThan(500));
      expect(offset + length, lessThanOrEqualTo(binLength));
    }
    expect(
      GermanAudioKey.forText('Guten Tag'),
      GermanAudioKey.forText('  Guten Tag  '),
    );
  });

  test('GermanAudioKey.cleanForSpeech strips grammar tags and softens slashes',
      () {
    expect(
      GermanAudioKey.cleanForSpeech('der Arzt / die Ärztin'),
      'der Arzt, die Ärztin',
    );
    expect(
      GermanAudioKey.cleanForSpeech('sich freuen (Akk.) + Dat.'),
      'sich freuen',
    );
  });
}
