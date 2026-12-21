# Installation

1. Installer Flutter 3.35.7+ (Dart 3.9.2+) et VS Code.
2. Copier `config/dart_defines.example.json` vers `config/dart_defines.json` et renseigner l'URL et la cle publishable Supabase.
3. `flutter pub get`
4. `flutter run --dart-define-from-file=config/dart_defines.json`
5. Tests : `flutter analyze` puis `flutter test`.

Ne jamais versionner `config/dart_defines.json`, `android/key.properties` ni de keystore.
