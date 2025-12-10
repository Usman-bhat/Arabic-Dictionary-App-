import 'dictionary_source.dart';

/// Model class representing a dictionary entry
class DictionaryEntry {
  final String id;
  final String word;
  final String? meaning;
  final String? explanation;
  final String? root;
  final String? searchWord;
  final DictionarySource source;

  DictionaryEntry({
    required this.id,
    required this.word,
    this.meaning,
    this.explanation,
    this.root,
    this.searchWord,
    required this.source,
  });

  /// Create from database row for Almaany-style tables
  factory DictionaryEntry.fromAlmaanyRow(
    Map<String, dynamic> row,
    DictionarySource source,
  ) {
    return DictionaryEntry(
      id: row['id']?.toString() ?? '',
      word: row['word'] ?? '',
      meaning: row['meaning'],
      explanation: row['explination'], // Note: typo in original DB
      root: row['root'],
      searchWord: row['searchword'],
      source: source,
    );
  }

  /// Create from database row for Mujam-style tables (simple word/meaning)
  factory DictionaryEntry.fromMujamRow(
    Map<String, dynamic> row,
    DictionarySource source,
  ) {
    return DictionaryEntry(
      id: row['id']?.toString() ?? row['arabic_id']?.toString() ?? '',
      word: row['word'] ?? row['arabic_word'] ?? '',
      meaning: row['meaning'] ?? row['arabic_meanings'],
      explanation: null,
      root: row['arabic_root'],
      searchWord: row['arabic_noharokah'],
      source: source,
    );
  }

  /// Create from database row for Ghoribul Quran table
  factory DictionaryEntry.fromGhoribulQuranRow(
    Map<String, dynamic> row,
    DictionarySource source,
  ) {
    return DictionaryEntry(
      id: row['id']?.toString() ?? '',
      word: row['ayah'] ?? '',
      meaning: row['meaning'],
      explanation: 'سورة ${row['surah_name']} - آية ${row['id_ayah']}',
      root: null,
      searchWord: row['arabic_noharokah'],
      source: source,
    );
  }

  /// Create from database row for Lisan ul Arab table
  factory DictionaryEntry.fromLisanulArabRow(
    Map<String, dynamic> row,
    DictionarySource source,
  ) {
    return DictionaryEntry(
      id: row['arabic_id']?.toString() ?? '',
      word: row['arabic_noharokah'] ?? '',
      meaning: row['arabic_meanings'],
      explanation: null,
      root: null,
      searchWord: row['arabic_noharokah'],
      source: source,
    );
  }

  /// Get display text for the meaning (truncated if needed)
  String get displayMeaning {
    final text = meaning ?? explanation ?? '';
    if (text.length > 200) {
      return '${text.substring(0, 200)}...';
    }
    return text;
  }

  /// Get full text combining meaning and explanation
  String get fullText {
    final parts = <String>[];
    if (meaning != null && meaning!.isNotEmpty) {
      parts.add(meaning!);
    }
    if (explanation != null && explanation!.isNotEmpty) {
      parts.add(explanation!);
    }
    return parts.join('\n\n');
  }
}
