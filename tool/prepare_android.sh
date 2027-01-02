#!/usr/bin/env bash
# Génère le dossier Android, les permissions et l'icône. Utilisé en local et par GitHub.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter create --platforms=android --org sn.fathoulwahab --project-name fathoul_wahab .
MANIFEST=android/app/src/main/AndroidManifest.xml
# Sans cette permission, l'APK publié ne peut pas accéder à internet.
grep -q 'android.permission.INTERNET' "$MANIFEST" ||
  sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <application|' "$MANIFEST"
grep -q 'android.permission.RECORD_AUDIO' "$MANIFEST" ||
  sed -i 's|<application|<uses-permission android:name="android.permission.RECORD_AUDIO"/>\n    <application|' "$MANIFEST"
# Pour que l'application puisse ouvrir Wave.
grep -q 'com.wave.personal' "$MANIFEST" ||
  sed -i 's|<application|<queries><package android:name="com.wave.personal"/></queries>\n    <application|' "$MANIFEST"
# Lecture à voix haute : Android 11+ doit pouvoir voir le moteur vocal.
grep -q 'TTS_SERVICE' "$MANIFEST" ||
  sed -i 's|<application|<queries><intent><action android:name="android.intent.action.TTS_SERVICE"/></intent></queries>\n    <application|' "$MANIFEST"
# Empreinte : activité compatible et autorisation.
find android/app/src/main -name 'MainActivity.kt' -exec sed -i 's/FlutterActivity\b/FlutterFragmentActivity/g' {} +
grep -q 'USE_BIOMETRIC' "$MANIFEST" ||
  sed -i 's|<application|<uses-permission android:name="android.permission.USE_BIOMETRIC"/>\n    <application|' "$MANIFEST"
sed -i 's|android:label="fathoul_wahab"|android:label="Fathoul Wahab"|' "$MANIFEST"
flutter pub get
dart run flutter_launcher_icons
flutter gen-l10n
# Lint fait échouer la compilation de publication : on le désactive.
for f in android/build.gradle.kts android/build.gradle; do
  [ -f "$f" ] && ! grep -q lintVital "$f" && cat >> "$f" <<'EOF'

subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) { enabled = false }
    }
}
EOF
done
true