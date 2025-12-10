import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/dictionary_entry.dart';
import '../models/dictionary_source.dart';

/// Result class for paginated search results
class PaginatedSearchResult {
  final List<DictionaryEntry> entries;
  final bool hasMore;
  final int totalLoaded;

  PaginatedSearchResult({
    required this.entries,
    required this.hasMore,
    required this.totalLoaded,
  });
}

/// Service for managing database connections and queries
class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  final Map<String, Database> _databases = {};
  bool _initialized = false;
  String? _errorMessage;

  /// Default page size for pagination
  static const int defaultPageSize = 20;

  /// External storage path for databases (pushed via adb)
  static const String _externalDbPath = '/sdcard/Download/arabic_dict_databases';

  /// List of database files to load
  static const List<String> _dbFiles = [
    'AlmaanyArArV11.db',
    'AlmaanyArEnV14.db',
    'AlmaanyArUrV3.db',
    'AlmaanySynonymsV5.db',
    'haramcopy4.db',
  ];

  /// Get error message if initialization failed
  String? get errorMessage => _errorMessage;

  /// Initialize all databases
  Future<void> initialize({Function(String, double)? onProgress}) async {
    if (_initialized) return;

    int completed = 0;
    int loaded = 0;

    for (final dbFile in _dbFiles) {
      onProgress?.call(dbFile, completed / _dbFiles.length);
      
      // Try loading from external storage first (pushed via adb)
      final externalPath = '$_externalDbPath/$dbFile';
      
      if (await File(externalPath).exists()) {
        try {
          _databases[dbFile] = await openDatabase(externalPath, readOnly: true);
          loaded++;
        } catch (e) {
          // Failed to open database
        }
      } else {
        // Fallback: try to copy from assets to app database directory
        final dbPath = await getDatabasesPath();
        final appPath = join(dbPath, dbFile);
        
        if (!await File(appPath).exists()) {
          try {
            final data = await rootBundle.load('assets/databases/$dbFile');
            final bytes = data.buffer.asUint8List();
            await File(appPath).writeAsBytes(bytes, flush: true);
          } catch (e) {
            // Database not available in assets
            continue;
          }
        }
        
        try {
          _databases[dbFile] = await openDatabase(appPath, readOnly: true);
          loaded++;
        } catch (e) {
          // Failed to open database
        }
      }
      
      completed++;
    }

    if (loaded == 0) {
      _errorMessage = 'لم يتم العثور على قواعد البيانات.\nيرجى نقل قواعد البيانات إلى:\n$_externalDbPath';
    }

    onProgress?.call('Complete', 1.0);
    _initialized = true;
  }


  /// Get suggestions for autocomplete
  Future<List<String>> getSuggestions(String query) async {
    if (query.isEmpty || !_initialized) return [];

    final suggestions = <String>{};
    final normalizedQuery = _normalizeArabic(query);

    // Search in Almaany Keys tables (uses index on searchwordkey)
    for (final source in [
      DictionarySource.almaanyArAr,
      DictionarySource.almaanyArEn,
      DictionarySource.almaanyArUr,
      DictionarySource.almaanySynonyms,
    ]) {
      final db = _databases[source.dbFile];
      if (db == null) continue;

      try {
        final results = await db.rawQuery(
          '''
          SELECT DISTINCT wordkey 
          FROM ${source == DictionarySource.almaanyArUr || source == DictionarySource.almaanySynonyms ? 'keys' : 'Keys'}
          WHERE searchwordkey LIKE ? 
          LIMIT 5
          ''',
          ['$normalizedQuery%'],
        );

        for (final row in results) {
          final word = row['wordkey'] as String?;
          if (word != null && word.isNotEmpty) {
            suggestions.add(word);
          }
        }
      } catch (e) {
        // Ignore errors for individual sources
      }
    }

    // Also search in word tables directly (uses indices on word columns)
    for (final source in DictionarySource.values) {
      if (suggestions.length >= 15) break;
      
      final db = _databases[source.dbFile];
      if (db == null) continue;

      try {
        String wordColumn = 'word';
        if (source == DictionarySource.mujamulGhoni) {
          wordColumn = 'arabic_word';
        } else if (source == DictionarySource.ghoribulQuran) {
          wordColumn = 'ayah';
        } else if (source == DictionarySource.lisanulArab) {
          wordColumn = 'arabic_noharokah';
        }

        final results = await db.rawQuery(
          '''
          SELECT DISTINCT $wordColumn as word
          FROM ${source.tableName}
          WHERE $wordColumn LIKE ?
          LIMIT 3
          ''',
          ['$query%'],
        );

        for (final row in results) {
          final word = row['word'] as String?;
          if (word != null && word.isNotEmpty) {
            suggestions.add(word);
          }
        }
      } catch (e) {
        // Ignore errors for individual sources
      }
    }

    return suggestions.take(15).toList();
  }

  /// Search for a word across all dictionaries (non-paginated, for backward compatibility)
  Future<List<DictionaryEntry>> searchWord(String query) async {
    final result = await searchWordPaginated(query, page: 0, pageSize: 100);
    return result.entries;
  }

  /// Search for a word with pagination support
  Future<PaginatedSearchResult> searchWordPaginated(
    String query, {
    int page = 0,
    int pageSize = defaultPageSize,
    DictionarySource? sourceFilter,
  }) async {
    if (query.isEmpty || !_initialized) {
      return PaginatedSearchResult(entries: [], hasMore: false, totalLoaded: 0);
    }

    final results = <DictionaryEntry>[];
    final normalizedQuery = _normalizeArabic(query);
    final offset = page * pageSize;
    
    // Determine which sources to search
    final sourcesToSearch = sourceFilter != null 
        ? [sourceFilter] 
        : DictionarySource.values;

    // Search in each dictionary source
    for (final source in sourcesToSearch) {
      final db = _databases[source.dbFile];
      if (db == null) continue;

      try {
        final entries = await _searchInSourcePaginated(
          db, 
          source, 
          query, 
          normalizedQuery,
          limit: pageSize,
          offset: offset,
        );
        results.addAll(entries);
      } catch (e) {
        // Ignore errors for individual sources
      }
    }

    // Check if there might be more results
    final hasMore = results.length >= pageSize;
    
    return PaginatedSearchResult(
      entries: results,
      hasMore: hasMore,
      totalLoaded: (page + 1) * pageSize,
    );
  }

  /// Search in a specific dictionary source with pagination
  Future<List<DictionaryEntry>> _searchInSourcePaginated(
    Database db,
    DictionarySource source,
    String query,
    String normalizedQuery, {
    required int limit,
    required int offset,
  }) async {
    final entries = <DictionaryEntry>[];

    switch (source) {
      case DictionarySource.almaanyArAr:
      case DictionarySource.almaanyArEn:
      case DictionarySource.almaanyArUr:
      case DictionarySource.almaanySynonyms:
        final results = await db.rawQuery(
          '''
          SELECT * FROM ${source.tableName}
          WHERE searchword LIKE ? OR word LIKE ?
          ORDER BY 
            CASE 
              WHEN word = ? THEN 0
              WHEN word LIKE ? THEN 1
              ELSE 2
            END
          LIMIT ? OFFSET ?
          ''',
          ['$normalizedQuery%', '$query%', query, '$query%', limit, offset],
        );
        for (final row in results) {
          entries.add(DictionaryEntry.fromAlmaanyRow(row, source));
        }
        break;

      case DictionarySource.mujamulMuashiroh:
      case DictionarySource.mujamulWasith:
      case DictionarySource.mujamulMuhith:
      case DictionarySource.mujamulShihah:
        final results = await db.rawQuery(
          '''
          SELECT * FROM ${source.tableName}
          WHERE word LIKE ?
          ORDER BY 
            CASE 
              WHEN word = ? THEN 0
              WHEN word LIKE ? THEN 1
              ELSE 2
            END
          LIMIT ? OFFSET ?
          ''',
          ['$query%', query, '$query%', limit, offset],
        );
        for (final row in results) {
          entries.add(DictionaryEntry.fromMujamRow(row, source));
        }
        break;

      case DictionarySource.mujamulGhoni:
        final results = await db.rawQuery(
          '''
          SELECT * FROM ${source.tableName}
          WHERE arabic_word LIKE ? OR arabic_noharokah LIKE ?
          ORDER BY 
            CASE 
              WHEN arabic_word = ? THEN 0
              WHEN arabic_word LIKE ? THEN 1
              ELSE 2
            END
          LIMIT ? OFFSET ?
          ''',
          ['$query%', '$normalizedQuery%', query, '$query%', limit, offset],
        );
        for (final row in results) {
          entries.add(DictionaryEntry.fromMujamRow(row, source));
        }
        break;

      case DictionarySource.lisanulArab:
        final results = await db.rawQuery(
          '''
          SELECT * FROM ${source.tableName}
          WHERE arabic_noharokah LIKE ?
          ORDER BY 
            CASE 
              WHEN arabic_noharokah = ? THEN 0
              WHEN arabic_noharokah LIKE ? THEN 1
              ELSE 2
            END
          LIMIT ? OFFSET ?
          ''',
          ['$query%', query, '$query%', limit, offset],
        );
        for (final row in results) {
          entries.add(DictionaryEntry.fromLisanulArabRow(row, source));
        }
        break;

      case DictionarySource.ghoribulQuran:
        final results = await db.rawQuery(
          '''
          SELECT * FROM ${source.tableName}
          WHERE ayah LIKE ? OR arabic_noharokah LIKE ?
          ORDER BY 
            CASE 
              WHEN ayah = ? THEN 0
              WHEN ayah LIKE ? THEN 1
              ELSE 2
            END
          LIMIT ? OFFSET ?
          ''',
          ['$query%', '$normalizedQuery%', query, '$query%', limit, offset],
        );
        for (final row in results) {
          entries.add(DictionaryEntry.fromGhoribulQuranRow(row, source));
        }
        break;
    }

    return entries;
  }

  /// Normalize Arabic text for searching (remove diacritics)
  String _normalizeArabic(String text) {
    // Remove Arabic diacritics (tashkeel)
    const diacritics = [
      '\u064B', // fathatan
      '\u064C', // dammatan
      '\u064D', // kasratan
      '\u064E', // fatha
      '\u064F', // damma
      '\u0650', // kasra
      '\u0651', // shadda
      '\u0652', // sukun
      '\u0653', // maddah
      '\u0654', // hamza above
      '\u0655', // hamza below
      '\u0656', // subscript alef
      '\u0657', // inverted damma
      '\u0658', // mark noon ghunna
      '\u0659', // zwarakay
      '\u065A', // vowel sign small v above
      '\u065B', // vowel sign inverted small v above
      '\u065C', // vowel sign dot below
      '\u065D', // reversed damma
      '\u065E', // fatha with two dots
      '\u065F', // wavy hamza below
      '\u0670', // superscript alef
    ];

    String normalized = text;
    for (final diacritic in diacritics) {
      normalized = normalized.replaceAll(diacritic, '');
    }

    // Normalize alef variations
    normalized = normalized
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا');

    // Normalize teh marbuta
    normalized = normalized.replaceAll('ة', 'ه');

    // Normalize yeh
    normalized = normalized.replaceAll('ى', 'ي');

    return normalized;
  }

  /// Close all database connections
  Future<void> close() async {
    for (final db in _databases.values) {
      await db.close();
    }
    _databases.clear();
    _initialized = false;
  }

  /// Check if databases are initialized
  bool get isInitialized => _initialized;
}
