#!/usr/bin/env bash
# Usage (Git Bash, à la racine du projet) :
#   bash tool/run_local.sh          lance sur le téléphone ou l'émulateur
#   bash tool/run_local.sh apk      construit l'APK
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f env.json ] || { echo "Copiez env.example.json en env.json et remplissez-le."; exit 1; }
[ -d android ] || bash tool/prepare_android.sh
flutter pub get
if [ "${1:-run}" = "apk" ]; then
  flutter build apk --release --dart-define-from-file=env.json
else
  flutter run --dart-define-from-file=env.json
fi
