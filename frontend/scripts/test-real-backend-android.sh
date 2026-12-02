#!/usr/bin/env bash
set -euo pipefail

# Run from frontend/ against testdata/docker-compose.e2e.yml only.
: "${E2E_ARTIFACT_DIR:?Set E2E_ARTIFACT_DIR to an absolute host evidence directory.}"
mkdir -p "$E2E_ARTIFACT_DIR"
device="emulator-${EMULATOR_PORT:-5554}"
api_base_url='http://10.0.2.2:18080/api/v1'
# The fixture's capture mailbox (Mailpit), where emailed codes arrive.
mailbox_url='http://10.0.2.2:18025'
saved_font_scale=$(adb -s "$device" shell settings get system font_scale | tr -d '\r')
saved_ime_setting=$(adb -s "$device" shell settings get secure show_ime_with_hard_keyboard | tr -d '\r')

restore_setting() {
  local namespace=$1 key=$2 value=$3
  if [[ "$value" == 'null' ]]; then
    adb -s "$device" shell settings delete "$namespace" "$key"
  else
    adb -s "$device" shell settings put "$namespace" "$key" "$value"
  fi
}

cleanup() {
  local status=$?
  trap - EXIT
  # Preserve the failing test's status while attempting every cleanup operation.
  set +e
  adb -s "$device" logcat -d > "$E2E_ARTIFACT_DIR/logcat.txt" 2>&1
  restore_setting system font_scale "$saved_font_scale"
  restore_setting secure show_ime_with_hard_keyboard "$saved_ime_setting"
  adb -s "$device" shell am force-stop com.example.ecommerce_frontend
  exit "$status"
}
trap cleanup EXIT

adb -s "$device" shell settings put system font_scale 1.0
flutter test -d "$device" integration_test/real_backend_auth_test.dart \
  "--dart-define=API_BASE_URL=$api_base_url" --reporter expanded \
  2>&1 | tee "$E2E_ARTIFACT_DIR/auth.log"

adb -s "$device" shell settings put system font_scale 2.0
adb -s "$device" shell settings put secure show_ime_with_hard_keyboard 1
flutter drive -d "$device" \
  --driver=test_driver/shopping_driver.dart \
  --target=integration_test/real_backend_shopping_test.dart \
  "--dart-define=API_BASE_URL=$api_base_url" \
  --dart-define=E2E_DISPOSABLE=true --dart-define=E2E_LANGUAGE=th \
  "--dart-define=E2E_MAILBOX_URL=$mailbox_url" \
  2>&1 | tee "$E2E_ARTIFACT_DIR/shopping.log"
