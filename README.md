# Arabic Dictionary App 📖

A comprehensive Arabic dictionary Flutter application with multiple dictionary sources for Arabic language learners and researchers.

## Features

- 🔍 **Powerful Search** - Fast search across multiple dictionaries
- 📚 **11 Dictionary Sources** including:
  - **المعاني عربي-عربي** - Arabic to Arabic
  - **المعاني عربي-إنجليزي** - Arabic to English
  - **المعاني عربي-أردو** - Arabic to Urdu
  - **المرادفات** - Synonyms
  - **معجم اللغة المعاصرة** - Contemporary Arabic
  - **المعجم الوسيط** - Al-Wasith Dictionary
  - **المعجم المحيط** - Al-Muhith Dictionary
  - **معجم الصحاح** - Al-Shihah Dictionary
  - **المعجم الغني** - Al-Ghoni Dictionary
  - **لسان العرب** - Lisan al-Arab
  - **غريب القرآن** - Quranic Terms
- 🌙 **RTL Support** - Full right-to-left text support for Arabic
- 📱 **Material Design** - Modern, clean interface

## Screenshots

*Coming soon*

## Getting Started

### Prerequisites

- Flutter SDK ^3.10.3
- Android Studio / Xcode

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/Usman-bhat/Arabic-Dictionary-App-.git
   ```

2. Navigate to the project directory:
   ```bash
   cd Arabic-Dictionary-App-
   ```

3. Install dependencies:
   ```bash
   flutter pub get
   ```

4. Run the app:
   ```bash
   flutter run
   ```

## Database Setup

The app uses SQLite databases for dictionary data. Database files should be placed in:
- **Android**: `/storage/emulated/0/Download/databases/`

Required database files:
- `AlmaanyArArV11.db`
- `AlmaanyArEnV14.db`
- `AlmaanyArUrV3.db`
- `AlmaanySynonymsV5.db`
- `haramcopy4.db`

## Tech Stack

- **Framework**: Flutter
- **Language**: Dart
- **Database**: SQLite (sqflite)
- **Storage**: path_provider

## License

This project is for personal/educational use.

## Author

**Usman Bhat**

---

⭐ Star this repo if you find it helpful!
