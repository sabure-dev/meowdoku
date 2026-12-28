#!/usr/bin/env bash
set -euo pipefail

# Meowdoku — 1-command Android release & Supabase publish pipeline.
# Usage:
#   ./tool/release_android.sh "Краткое описание изменений"
#   ./tool/release_android.sh --bump patch "Краткое описание изменений"
#   ./tool/release_android.sh --skip-build --skip-tests "Описание"
#   ./tool/release_android.sh --force "Критическое обновление"
#   ./tool/release_android.sh --keep 2 "Сохранить 2 последних APK в бакете"
#   ./tool/release_android.sh --dry-run "Проверка без публикации"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

ENV_FILE="$ROOT_DIR/tool/.release.env"
SKIP_BUILD=false
SKIP_TESTS=false
FORCE_UPDATE=false
DRY_RUN=false
BUMP_MODE=""
AUTO_TAG=false
KEEP_RELEASES_ARG=""
CHANGELOG=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --skip-build) SKIP_BUILD=true; shift ;;
    --skip-tests) SKIP_TESTS=true; shift ;;
    --force) FORCE_UPDATE=true; shift ;;
    --dry-run) DRY_RUN=true; shift ;;
    --tag) AUTO_TAG=true; shift ;;
    --bump) BUMP_MODE="$2"; shift 2 ;;
    --keep) KEEP_RELEASES_ARG="$2"; shift 2 ;;
    -h|--help)
      sed -n '3,11p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      if [[ -z "$CHANGELOG" ]]; then
        CHANGELOG="$1"
      else
        CHANGELOG="$CHANGELOG $1"
      fi
      shift
      ;;
  esac
done

# 1. Load local env config (gitignored).
if [[ -f "$ENV_FILE" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
fi

SUPABASE_URL="${SUPABASE_URL:-https://csankeglfgcgqpinhaas.supabase.co}"
SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-sb_publishable_e9QTSceNbj_8-JZKfUnN5Q_dP-CMYqm}"
SUPABASE_SERVICE_ROLE_KEY="${SUPABASE_SERVICE_ROLE_KEY:-}"
RELEASE_BUCKET="${RELEASE_BUCKET:-releases}"
KEEP_RELEASES="${KEEP_RELEASES_ARG:-${KEEP_RELEASES:-1}}"

# 1b. Optional automatic version bump across pubspec.yaml + app_update_service.dart!
if [[ -n "$BUMP_MODE" ]]; then
  if [[ "$BUMP_MODE" != "patch" && "$BUMP_MODE" != "minor" && "$BUMP_MODE" != "major" ]]; then
    echo "ERROR: --bump must be one of: patch, minor, major" >&2
    exit 1
  fi
  python3 -c "
import re, sys
mode = sys.argv[1]
pub = open('pubspec.yaml', encoding='utf-8').read()
m = re.search(r'^version:\s*([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)\s*$', pub, re.M)
if not m:
    sys.exit('ERROR: Could not parse version in pubspec.yaml')
maj, mino, pat, bld = int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4))
if mode == 'major':
    maj += 1; mino = 0; pat = 0
elif mode == 'minor':
    mino += 1; pat = 0
else:
    pat += 1
bld += 1
new_name = f'{maj}.{mino}.{pat}'
pub_new = re.sub(r'^version:\s*[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+', f'version: {new_name}+{bld}', pub, count=1, flags=re.M)
open('pubspec.yaml', 'w', encoding='utf-8').write(pub_new)

svc = open('lib/core/update/app_update_service.dart', encoding='utf-8').read()
svc_new = re.sub(r\"static const String name = '[^']+';\", f\"static const String name = '{new_name}';\", svc, count=1)
svc_new = re.sub(r'static const int buildNumber = [0-9]+;', f'static const int buildNumber = {bld};', svc_new, count=1)
open('lib/core/update/app_update_service.dart', 'w', encoding='utf-8').write(svc_new)
print(f'✓ Bumped version ({mode}): {new_name}+{bld}')
" "$BUMP_MODE"
fi

# 2. Extract version from pubspec.yaml & verify AppVersion matches.
VERSION_RAW="$(python3 -c "
import re, sys
txt = open('pubspec.yaml', encoding='utf-8').read()
m = re.search(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$', txt, re.M)
if not m:
    sys.exit('ERROR: Could not parse version: X.Y.Z+N from pubspec.yaml')
print(f'{m.group(1)} {m.group(2)}')
")"
VERSION_NAME="${VERSION_RAW% *}"
BUILD_NUMBER="${VERSION_RAW#* }"

python3 -c "
import re, sys
txt = open('lib/core/update/app_update_service.dart', encoding='utf-8').read()
mn = re.search(r\"static const String name = '([^']+)';\", txt)
mb = re.search(r'static const int buildNumber = ([0-9]+);', txt)
if not mn or not mb:
    sys.exit('ERROR: Could not parse AppVersion from app_update_service.dart')
if mn.group(1) != '$VERSION_NAME' or mb.group(1) != '$BUILD_NUMBER':
    sys.exit(f'ERROR: Version mismatch! pubspec.yaml=${VERSION_NAME}+${BUILD_NUMBER}, AppVersion={mn.group(1)}+{mb.group(1)}')
print(f'✓ Version verified: {mn.group(1)}+{mb.group(1)}')
"

if [[ -z "$CHANGELOG" ]]; then
  CHANGELOG="Обновление Meowdoku v${VERSION_NAME}"
fi

# 3. Ensure macOS Flutter/Android SDK env.
if [[ -d "/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home" ]]; then
  export JAVA_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"
  export PATH="$JAVA_HOME/bin:$PATH"
fi
if [[ -d "/opt/homebrew/share/android-commandlinetools" ]]; then
  export ANDROID_SDK_ROOT="/opt/homebrew/share/android-commandlinetools"
fi
if [[ -d "/Users/denoir/development/flutter/bin" ]]; then
  export PATH="/Users/denoir/development/flutter/bin:$PATH"
fi

# 4. Run analyze & tests.
if [[ "$SKIP_TESTS" == false ]]; then
  echo "→ Checking flutter analyze & tests..."
  flutter analyze
  flutter test
fi

# 5. Build arm64-v8a release APK (fits Supabase Free 50 MB limit!).
RAW_APK="$ROOT_DIR/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
if [[ "$SKIP_BUILD" == false ]]; then
  echo "→ Building release APK v${VERSION_NAME}+${BUILD_NUMBER} (arm64-v8a)..."
  flutter build apk --release \
    --split-per-abi \
    --target-platform android-arm64 \
    --dart-define="SUPABASE_URL=$SUPABASE_URL" \
    --dart-define="SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY"
fi

if [[ ! -f "$RAW_APK" ]]; then
  echo "ERROR: APK not found at $RAW_APK" >&2
  exit 1
fi

# 6. Rename & check size limit (50 MB = 52428800 bytes).
APK_SIZE="$(stat -f%z "$RAW_APK" 2>/dev/null || stat -c%s "$RAW_APK")"
MAX_SIZE=52428800
if (( APK_SIZE > MAX_SIZE )); then
  echo "ERROR: APK size ($APK_SIZE bytes) exceeds Supabase 50 MB limit!" >&2
  exit 1
fi

REMOTE_FILE="meowdoku-${VERSION_NAME}.apk"
mkdir -p "$ROOT_DIR/build/releases"
FINAL_APK="$ROOT_DIR/build/releases/$REMOTE_FILE"
cp "$RAW_APK" "$FINAL_APK"
APK_MB="$(python3 -c "print(f'{$APK_SIZE / (1024*1024):.1f}')")"
DOWNLOAD_URL="${SUPABASE_URL}/storage/v1/object/public/${RELEASE_BUCKET}/${REMOTE_FILE}"

echo "✓ Prepared: $FINAL_APK (${APK_MB} MB)"
echo "  URL:       $DOWNLOAD_URL"
echo "   Changelog: $CHANGELOG"
echo "   Force:     $FORCE_UPDATE"
echo "   Keep APKs: $KEEP_RELEASES"

if [[ "$DRY_RUN" == true ]]; then
  echo "✓ Dry run complete — nothing uploaded."
  exit 0
fi

# 7. Require service_role / secret key ONLY for publishing.
if [[ -z "$SUPABASE_SERVICE_ROLE_KEY" || "$SUPABASE_SERVICE_ROLE_KEY" == *"PASTE_YOUR"* ]]; then
  cat >&2 <<EOF

⚠️  Не задан SUPABASE_SERVICE_ROLE_KEY!
   1. cp tool/.release.env.example tool/.release.env
   2. Вставьте ваш Secret key (sb_secret_... или legacy service_role) из:
      Supabase Dashboard -> Project Settings -> API Keys
   3. Повторите: ./tool/release_android.sh --skip-build --skip-tests "$CHANGELOG"

EOF
  exit 1
fi

# 8. Upload APK to Supabase Storage (upsert overwrites if re-publishing same version).
echo "→ Uploading ${REMOTE_FILE} to bucket '${RELEASE_BUCKET}'..."
UPLOAD_BODY="$(mktemp)"
UPLOAD_CODE="$(curl -sS -o "$UPLOAD_BODY" -w "%{http_code}" \
  -X POST "${SUPABASE_URL}/storage/v1/object/${RELEASE_BUCKET}/${REMOTE_FILE}" \
  -H "Authorization: Bearer ${SUPABASE_SERVICE_ROLE_KEY}" \
  -H "apikey: ${SUPABASE_SERVICE_ROLE_KEY}" \
  -H "x-upsert: true" \
  -H "Content-Type: application/vnd.android.package-archive" \
  --data-binary "@${FINAL_APK}")"

if [[ "$UPLOAD_CODE" -lt 200 || "$UPLOAD_CODE" -ge 300 ]]; then
  echo "ERROR: Storage upload failed (HTTP $UPLOAD_CODE):" >&2
  cat "$UPLOAD_BODY" >&2
  rm -f "$UPLOAD_BODY"
  exit 1
fi
rm -f "$UPLOAD_BODY"
echo "✓ Uploaded to Storage (${REMOTE_FILE})"

# 9. Deactivate previous active Android releases.
echo "→ Deactivating old Android releases..."
PATCH_BODY="$(mktemp)"
PATCH_CODE="$(curl -sS -o "$PATCH_BODY" -w "%{http_code}" \
  -X PATCH "${SUPABASE_URL}/rest/v1/app_releases?platform=eq.android&is_active=eq.true" \
  -H "Authorization: Bearer ${SUPABASE_SERVICE_ROLE_KEY}" \
  -H "apikey: ${SUPABASE_SERVICE_ROLE_KEY}" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=minimal" \
  -d '{"is_active": false}')"

if [[ "$PATCH_CODE" -lt 200 || "$PATCH_CODE" -ge 300 ]]; then
  echo "ERROR: Failed to deactivate old releases (HTTP $PATCH_CODE):" >&2
  cat "$PATCH_BODY" >&2
  rm -f "$PATCH_BODY"
  exit 1
fi
rm -f "$PATCH_BODY"

# 10. Insert new active release row (JSON-encoded safely via python3).
PAYLOAD="$(python3 -c "
import json, sys
print(json.dumps({
    'platform': 'android',
    'version_name': sys.argv[1],
    'build_number': int(sys.argv[2]),
    'download_url': sys.argv[3],
    'changelog': sys.argv[4],
    'force_update': sys.argv[5] == 'true',
    'is_active': True,
}, ensure_ascii=False))
" "$VERSION_NAME" "$BUILD_NUMBER" "$DOWNLOAD_URL" "$CHANGELOG" "$FORCE_UPDATE")"

echo "→ Publishing row to public.app_releases..."
POST_BODY="$(mktemp)"
POST_CODE="$(curl -sS -o "$POST_BODY" -w "%{http_code}" \
  -X POST "${SUPABASE_URL}/rest/v1/app_releases" \
  -H "Authorization: Bearer ${SUPABASE_SERVICE_ROLE_KEY}" \
  -H "apikey: ${SUPABASE_SERVICE_ROLE_KEY}" \
  -H "Content-Type: application/json" \
  -H "Prefer: return=representation" \
  -d "$PAYLOAD")"

if [[ "$POST_CODE" -lt 200 || "$POST_CODE" -ge 300 ]]; then
  echo "ERROR: Failed to insert app_releases row (HTTP $POST_CODE):" >&2
  cat "$POST_BODY" >&2
  rm -f "$POST_BODY"
  exit 1
fi

echo ""
echo "🎉 Релиз Meowdoku v${VERSION_NAME}+${BUILD_NUMBER} опубликован!"
echo "   APK: $DOWNLOAD_URL"
cat "$POST_BODY"
echo ""
rm -f "$POST_BODY"

# 11. Remove old meowdoku-*.apk files from Storage bucket (only after publish succeeded!).
if [[ "$KEEP_RELEASES" =~ ^[0-9]+$ ]] && (( KEEP_RELEASES >= 1 )); then
  echo "→ Cleaning old APKs in bucket '${RELEASE_BUCKET}' (keeping ${KEEP_RELEASES})..."
  LIST_BODY="$(mktemp)"
  LIST_CODE="$(curl -sS -o "$LIST_BODY" -w "%{http_code}" \
    -X POST "${SUPABASE_URL}/storage/v1/object/list/${RELEASE_BUCKET}" \
    -H "Authorization: Bearer ${SUPABASE_SERVICE_ROLE_KEY}" \
    -H "apikey: ${SUPABASE_SERVICE_ROLE_KEY}" \
    -H "Content-Type: application/json" \
    -d '{"prefix":"","limit":100,"offset":0,"sortBy":{"column":"created_at","order":"desc"}}')"

  if [[ "$LIST_CODE" -ge 200 && "$LIST_CODE" -lt 300 ]]; then
    DELETE_PAYLOAD="$(python3 -c "
import json, sys
current = sys.argv[1]
keep = int(sys.argv[2])
items = json.load(open(sys.argv[3], encoding='utf-8'))
apks = [i.get('name', '') for i in items if isinstance(i, dict) and i.get('name', '').startswith('meowdoku-') and i.get('name', '').endswith('.apk')]
# Always keep the newly published APK first, then up to (keep - 1) most recent older APKs.
older = [n for n in apks if n != current]
to_delete = older[max(0, keep - 1):]
if to_delete:
    print(json.dumps({'prefixes': to_delete}))
" "$REMOTE_FILE" "$KEEP_RELEASES" "$LIST_BODY")"
    rm -f "$LIST_BODY"

    if [[ -n "$DELETE_PAYLOAD" ]]; then
      DEL_BODY="$(mktemp)"
      DEL_CODE="$(curl -sS -o "$DEL_BODY" -w "%{http_code}" \
        -X DELETE "${SUPABASE_URL}/storage/v1/object/${RELEASE_BUCKET}" \
        -H "Authorization: Bearer ${SUPABASE_SERVICE_ROLE_KEY}" \
        -H "apikey: ${SUPABASE_SERVICE_ROLE_KEY}" \
        -H "Content-Type: application/json" \
        -d "$DELETE_PAYLOAD")"
      if [[ "$DEL_CODE" -ge 200 && "$DEL_CODE" -lt 300 ]]; then
        echo "✓ Deleted old APKs: $DELETE_PAYLOAD"
      else
        echo "⚠️  Warning: could not delete old APKs (HTTP $DEL_CODE): $(cat "$DEL_BODY")" >&2
      fi
      rm -f "$DEL_BODY"
    else
      echo "✓ No old APKs to remove."
    fi
  else
    echo "⚠️  Warning: could not list bucket for cleanup (HTTP $LIST_CODE)" >&2
    rm -f "$LIST_BODY"
  fi
fi

# 12. Optional git tag after successful publish.
if [[ "$AUTO_TAG" == true ]]; then
  TAG_NAME="v${VERSION_NAME}"
  if git rev-parse "$TAG_NAME" >/dev/null 2>&1; then
    echo "ℹ️  Tag $TAG_NAME already exists, skipping."
  else
    git tag -a "$TAG_NAME" -m "Release v${VERSION_NAME}+${BUILD_NUMBER}: ${CHANGELOG}"
    echo "✓ Created git tag: $TAG_NAME"
  fi
fi
