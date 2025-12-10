import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/dictionary_entry.dart';
import '../models/dictionary_source.dart';
import '../services/database_service.dart';
import 'about_screen.dart';
import 'word_detail_screen.dart';

/// Main home screen with search functionality
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  
  bool _isLoading = true;
  bool _permissionDenied = false;
  String _loadingMessage = 'جاري تحميل القواميس...';
  double _loadingProgress = 0.0;
  
  List<String> _suggestions = [];
  List<DictionaryEntry> _results = [];
  bool _isSearching = false;
  bool _isLoadingMore = false;
  bool _hasMoreResults = false;
  bool _showSuggestions = false;
  
  Timer? _debounceTimer;
  DictionarySource? _selectedFilter;
  String _currentQuery = '';
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _requestPermissionsAndInitialize();
    _searchFocusNode.addListener(_onFocusChange);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onFocusChange() {
    if (_searchFocusNode.hasFocus && _suggestions.isNotEmpty) {
      setState(() => _showSuggestions = true);
    }
  }

  void _onScroll() {
    // Load more when user scrolls near the bottom
    if (_scrollController.position.pixels >= 
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _requestPermissionsAndInitialize() async {
    if (!Platform.isAndroid) {
      // Non-Android platforms don't need these permissions
      await _initializeDatabase();
      return;
    }

    setState(() {
      _loadingMessage = 'جاري طلب الصلاحيات...';
    });

    // Request storage permission
    PermissionStatus status;
    
    // For Android 11+ (API 30+), we need MANAGE_EXTERNAL_STORAGE
    if (await Permission.manageExternalStorage.isGranted) {
      status = PermissionStatus.granted;
    } else {
      // First try regular storage permission
      status = await Permission.storage.request();
      
      // If denied or we're on Android 11+, try MANAGE_EXTERNAL_STORAGE
      if (status != PermissionStatus.granted) {
        status = await Permission.manageExternalStorage.request();
      }
    }

    if (status == PermissionStatus.granted) {
      await _initializeDatabase();
    } else if (status == PermissionStatus.permanentlyDenied) {
      setState(() {
        _permissionDenied = true;
        _isLoading = false;
      });
    } else {
      // Denied but can ask again
      setState(() {
        _permissionDenied = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _openSettings() async {
    await openAppSettings();
  }

  Future<void> _retryPermission() async {
    setState(() {
      _isLoading = true;
      _permissionDenied = false;
    });
    await _requestPermissionsAndInitialize();
  }

  Future<void> _initializeDatabase() async {
    await _dbService.initialize(
      onProgress: (dbName, progress) {
        if (mounted) {
          setState(() {
            _loadingProgress = progress;
            _loadingMessage = 'جاري تحميل: $dbName';
          });
        }
      },
    );
    
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    
    if (value.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final suggestions = await _dbService.getSuggestions(value);
      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _showSuggestions = suggestions.isNotEmpty;
        });
      }
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _showSuggestions = false;
      _currentQuery = query;
      _currentPage = 0;
      _results = [];
    });

    _searchFocusNode.unfocus();

    final result = await _dbService.searchWordPaginated(
      query,
      page: 0,
      sourceFilter: _selectedFilter,
    );
    
    if (mounted) {
      setState(() {
        _results = result.entries;
        _hasMoreResults = result.hasMore;
        _isSearching = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMoreResults || _currentQuery.isEmpty) return;

    setState(() {
      _isLoadingMore = true;
    });

    _currentPage++;
    
    final result = await _dbService.searchWordPaginated(
      _currentQuery,
      page: _currentPage,
      sourceFilter: _selectedFilter,
    );
    
    if (mounted) {
      setState(() {
        _results.addAll(result.entries);
        _hasMoreResults = result.hasMore;
        _isLoadingMore = false;
      });
    }
  }

  void _onSuggestionTap(String suggestion) {
    _searchController.text = suggestion;
    _performSearch(suggestion);
  }

  void _onResultTap(DictionaryEntry entry) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WordDetailScreen(entry: entry),
      ),
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _suggestions = [];
      _results = [];
      _showSuggestions = false;
      _selectedFilter = null;
      _currentQuery = '';
      _currentPage = 0;
      _hasMoreResults = false;
    });
  }

  void _onFilterChanged(DictionarySource? filter) {
    setState(() {
      _selectedFilter = filter;
    });
    // Re-run search with new filter
    if (_currentQuery.isNotEmpty) {
      _performSearch(_currentQuery);
    }
  }

  List<DictionaryEntry> get _filteredResults {
    if (_selectedFilter == null) return _results;
    return _results.where((e) => e.source == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_permissionDenied) {
      return _buildPermissionDeniedScreen();
    }

    if (_isLoading) {
      return _buildLoadingScreen();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildSearchBar(),
              if (_showSuggestions) 
                Flexible(
                  flex: 0,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.3,
                    ),
                    child: _buildSuggestions(),
                  ),
                ),
              if (_results.isNotEmpty) _buildFilterChips(),
              Expanded(
                child: _isSearching
                    ? const Center(child: CircularProgressIndicator())
                    : _buildResults(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionDeniedScreen() {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.errorContainer,
                Theme.of(context).colorScheme.surface,
              ],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.folder_off_rounded,
                    size: 100,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'صلاحية التخزين مطلوبة',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'يحتاج التطبيق للوصول إلى التخزين لقراءة ملفات القواميس.\n\nيرجى منح الصلاحية للمتابعة.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: _retryPermission,
                    icon: const Icon(Icons.refresh),
                    label: const Text('إعادة المحاولة'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: _openSettings,
                    icon: const Icon(Icons.settings),
                    label: const Text('فتح الإعدادات'),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'مسار قواعد البيانات:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const SelectableText(
                          '/sdcard/Download/arabic_dict_databases/',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                          textDirection: TextDirection.ltr,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.primaryContainer,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 80,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
              const SizedBox(height: 24),
              Text(
                'القاموس العربي',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: 200,
                child: LinearProgressIndicator(
                  value: _loadingProgress,
                  backgroundColor: Colors.white24,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _loadingMessage,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 32,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'القاموس العربي',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'حول التطبيق',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        decoration: InputDecoration(
          hintText: 'ابحث عن كلمة عربية...',
          hintTextDirection: TextDirection.rtl,
          prefixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: _clearSearch,
                )
              : null,
          suffixIcon: IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _performSearch(_searchController.text),
          ),
          fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        onChanged: _onSearchChanged,
        onSubmitted: _performSearch,
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.25,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: _suggestions.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, endIndent: 16),
          itemBuilder: (context, index) {
            final suggestion = _suggestions[index];
            return ListTile(
              dense: true,
              title: Text(
                suggestion,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontSize: 16),
              ),
              leading: Icon(
                Icons.history,
                size: 20,
                color: Theme.of(context).colorScheme.outline,
              ),
              onTap: () => _onSuggestionTap(suggestion),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    // Get unique sources from results
    final sources = _results.map((e) => e.source).toSet().toList();
    
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FilterChip(
              label: Text('الكل (${_results.length}${_hasMoreResults ? '+' : ''})'),
              selected: _selectedFilter == null,
              onSelected: (_) => _onFilterChanged(null),
            ),
          ),
          ...sources.map((source) {
            final count = _results.where((e) => e.source == source).length;
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: FilterChip(
                label: Text('${source.displayName} ($count)'),
                selected: _selectedFilter == source,
                onSelected: (_) => _onFilterChanged(source),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_results.isEmpty) {
      return _buildEmptyState();
    }

    final filteredResults = _filteredResults;
    
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: filteredResults.length + (_hasMoreResults ? 1 : 0),
      itemBuilder: (context, index) {
        // Show loading indicator at the bottom
        if (index == filteredResults.length) {
          return _buildLoadingMoreIndicator();
        }
        
        final entry = filteredResults[index];
        return _buildResultCard(entry);
      },
    );
  }

  Widget _buildLoadingMoreIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      alignment: Alignment.center,
      child: _isLoadingMore
          ? const CircularProgressIndicator()
          : TextButton.icon(
              onPressed: _loadMore,
              icon: const Icon(Icons.expand_more),
              label: const Text('تحميل المزيد'),
            ),
    );
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search,
              size: 60,
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'ابحث عن كلمة عربية',
              style: TextStyle(
                fontSize: 18,
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ستظهر النتائج من جميع القواميس',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(DictionaryEntry entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _onResultTap(entry),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.word,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textDirection: TextDirection.rtl,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      entry.source.displayName,
                      style: TextStyle(
                        fontSize: 10,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              if (entry.root != null && entry.root!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'الجذر: ${entry.root}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  textDirection: TextDirection.rtl,
                ),
              ],
              const SizedBox(height: 8),
              Text(
                entry.displayMeaning,
                style: Theme.of(context).textTheme.bodyMedium,
                textDirection: TextDirection.rtl,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'اضغط للمزيد',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_back_ios,
                    size: 12,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
