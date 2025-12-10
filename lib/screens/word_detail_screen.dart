import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/dictionary_entry.dart';

/// Detail screen showing full word information
class WordDetailScreen extends StatelessWidget {
  final DictionaryEntry entry;

  const WordDetailScreen({
    super.key,
    required this.entry,
  });

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم النسخ'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(entry.word),
          actions: [
            IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () => _copyToClipboard(context, entry.fullText),
              tooltip: 'نسخ',
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Word header card
              _buildWordHeader(context),
              const SizedBox(height: 16),
              
              // Source badge
              _buildSourceBadge(context),
              const SizedBox(height: 24),
              
              // Root word (if available)
              if (entry.root != null && entry.root!.isNotEmpty) ...[
                _buildSection(
                  context,
                  title: 'الجذر',
                  content: entry.root!,
                  icon: Icons.account_tree,
                ),
                const SizedBox(height: 16),
              ],
              
              // Meaning
              if (entry.meaning != null && entry.meaning!.isNotEmpty) ...[
                _buildSection(
                  context,
                  title: 'المعنى',
                  content: entry.meaning!,
                  icon: Icons.lightbulb_outline,
                ),
                const SizedBox(height: 16),
              ],
              
              // Explanation
              if (entry.explanation != null && entry.explanation!.isNotEmpty) ...[
                _buildSection(
                  context,
                  title: 'الشرح',
                  content: entry.explanation!,
                  icon: Icons.description_outlined,
                ),
                const SizedBox(height: 16),
              ],
              
              // If no meaning or explanation, show a message
              if ((entry.meaning == null || entry.meaning!.isEmpty) &&
                  (entry.explanation == null || entry.explanation!.isEmpty))
                Center(
                  child: Text(
                    'لا توجد تفاصيل إضافية',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWordHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            entry.word,
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          if (entry.searchWord != null && 
              entry.searchWord != entry.word &&
              entry.searchWord!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              entry.searchWord!,
              style: TextStyle(
                fontSize: 18,
                color: Theme.of(context).colorScheme.onPrimary.withOpacity(0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSourceBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.menu_book,
            size: 18,
            color: Theme.of(context).colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Text(
            entry.source.displayName,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required String content,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            content,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              height: 1.8,
            ),
            textDirection: TextDirection.rtl,
          ),
        ],
      ),
    );
  }
}
