import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// About/Credits screen showing developer information
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  // Developer information - update these with your details
  static const String developerName = 'Mohammad Usman';
  static const String githubUsername = 'Usman-bhat';
  static const String githubUrl = 'https://github.com/Usman-bhat';
  static const String appVersion = '1.0.0';

  void _openGitHub(BuildContext context) async {
    // Copy GitHub URL to clipboard since we can't open URLs without url_launcher
    await Clipboard.setData(ClipboardData(text: githubUrl));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم نسخ رابط GitHub'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('حول التطبيق'),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // App icon
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.secondary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.menu_book_rounded,
                  size: 80,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 24),
              // App name
              Text(
                'القاموس العربي',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'الإصدار $appVersion',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              const SizedBox(height: 32),
              // Description
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 32,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'قاموس عربي شامل يجمع بين عدة قواميس ومعاجم عربية في تطبيق واحد. يوفر البحث السريع والاقتراحات والمعاني التفصيلية.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Developer section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(
                        Icons.code,
                        size: 32,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'المطور',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        developerName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () => _openGitHub(context),
                        icon: const Icon(Icons.link),
                        label: Text('@$githubUsername'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Data sources
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(
                        Icons.library_books,
                        size: 32,
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'مصادر البيانات',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildDataSource('المعاني العربي-العربي'),
                      _buildDataSource('المعاني العربي-الإنجليزي'),
                      _buildDataSource('المعاني العربي-الأردية'),
                      _buildDataSource('معجم المترادفات'),
                      _buildDataSource('المعجم المعاصر'),
                      _buildDataSource('المعجم الوسيط'),
                      _buildDataSource('المعجم المحيط'),
                      _buildDataSource('مختار الصحاح'),
                      _buildDataSource('الغني'),
                      _buildDataSource('لسان العرب'),
                      _buildDataSource('غريب القرآن'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                '❤️ صُنع بحب',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataSource(String name) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Text(name, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}
