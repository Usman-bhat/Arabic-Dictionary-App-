/// Enum defining all available dictionary sources
enum DictionarySource {
  almaanyArAr('المعاني عربي-عربي', 'AlmaanyArArV11.db', 'wordTable'),
  almaanyArEn('المعاني عربي-إنجليزي', 'AlmaanyArEnV14.db', 'WordTable'),
  almaanyArUr('المعاني عربي-أردو', 'AlmaanyArUrV3.db', 'wordTable'),
  almaanySynonyms('المرادفات', 'AlmaanySynonymsV5.db', 'wordTable'),
  mujamulMuashiroh('معجم اللغة المعاصرة', 'haramcopy4.db', 'mujamul_muashiroh'),
  mujamulWasith('المعجم الوسيط', 'haramcopy4.db', 'mujamul_wasith'),
  mujamulMuhith('المعجم المحيط', 'haramcopy4.db', 'mujamul_muhith'),
  mujamulShihah('معجم الصحاح', 'haramcopy4.db', 'mujamul_shihah'),
  mujamulGhoni('المعجم الغني', 'haramcopy4.db', 'mujamul_ghoni'),
  lisanulArab('لسان العرب', 'haramcopy4.db', 'lisanularab'),
  ghoribulQuran('غريب القرآن', 'haramcopy4.db', 'ghoribulquran');

  final String displayName;
  final String dbFile;
  final String tableName;

  const DictionarySource(this.displayName, this.dbFile, this.tableName);

  /// Get unique database files
  static Set<String> get uniqueDbFiles =>
      DictionarySource.values.map((e) => e.dbFile).toSet();
}
