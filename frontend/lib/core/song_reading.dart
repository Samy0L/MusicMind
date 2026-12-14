import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'chart_transform.dart';
import 'theory.dart';

/// Reading preferences are independent of authored chart revisions.
class SongReading {
  const SongReading({required this.openedAt, this.tonic});
  final DateTime openedAt;
  final String? tonic;

  Map<String, dynamic> toJson() => {
    'openedAt': openedAt.toUtc().toIso8601String(),
    if (tonic != null) 'tonic': tonic,
  };

  factory SongReading.fromJson(Map<String, dynamic> json) {
    final tonic = json['tonic'] as String?;
    if (tonic != null) SpelledNote.parse(tonic);
    return SongReading(
      openedAt: DateTime.parse(json['openedAt'] as String).toUtc(),
      tonic: tonic,
    );
  }
}

class SongReadingStore {
  SongReadingStore(this.preferences);
  final SharedPreferences preferences;
  static const key = 'musicmind.songReading.v1';
  static const maxEntries = 1000;

  Map<String, SongReading> read() {
    final raw = preferences.getString(key);
    if (raw == null) return {};
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['schema'] != 1) throw const FormatException();
      final entries = json['songs'] as Map<String, dynamic>;
      if (entries.length > maxEntries) throw const FormatException();
      return {
        for (final entry in entries.entries)
          entry.key: SongReading.fromJson(entry.value as Map<String, dynamic>),
      };
    } catch (_) {
      throw const FormatException(
        'Song reading preferences could not be read. Existing data was kept.',
      );
    }
  }

  Future<void> write(Map<String, SongReading> songs) async {
    if (songs.length > maxEntries) {
      throw const FormatException('Song reading preference limit reached.');
    }
    final raw = jsonEncode({
      'schema': 1,
      'songs': {
        for (final entry in songs.entries) entry.key: entry.value.toJson(),
      },
    });
    try {
      if (!await preferences.setString(key, raw)) {
        throw StateError('Could not save song reading preferences.');
      }
    } catch (_) {
      // Legacy SharedPreferences updates its cache before the platform write.
      // Restore the persisted snapshot after a rejected/failed write.
      try {
        await preferences.reload();
      } catch (_) {
        // Preserve the original write error; never retry a destructive write.
      }
      rethrow;
    }
  }
}

/// Render the source once, retaining layout, mode and instrument conventions.
ChartOptions songReadingOptions(ChartOptions saved, String? tonic) =>
    saved.copyWith(
      target: tonic ?? saved.targetConcert.tonic.toString(),
      semitones: 0,
      notation: ChartNotation.symbols,
    );
