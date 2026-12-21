# Deploiement

## Edge Function learning-search
    supabase secrets set GEMINI_API_KEY=... ALLOWED_ORIGIN=https://votre-domaine AI_DAILY_LIMIT=30
    supabase functions deploy learning-search

Variables optionnelles : GEMINI_MODEL, GEMINI_API_REVISION.

## APK signe
1. `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Copier `android/key.properties.example` vers `android/key.properties` et remplir.
3. `flutter build apk --release --split-per-abi --dart-define-from-file=config/dart_defines.json`
4. Sauvegarder le keystore hors du depot : le perdre empeche toute mise a jour de l'app.

## Web
`flutter build web --release --dart-define-from-file=config/dart_defines.json`, puis heberger le dossier `build/web` (le niveau gratuit de Cloudflare Pages ou Netlify suffit).
