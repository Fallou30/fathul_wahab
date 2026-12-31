#!/usr/bin/env bash
# Génère la version web (installable sur iPhone depuis Safari).
set -euo pipefail
cd "$(dirname "$0")/.."
flutter create --platforms=web --project-name fathoul_wahab .
cp -r web_assets/. web/
sed -i 's|<title>fathoul_wahab</title>|<title>Fathoul Wahab</title>|; s|content="fathoul_wahab"|content="Fathoul Wahab"|' web/index.html
flutter pub get
flutter gen-l10n
