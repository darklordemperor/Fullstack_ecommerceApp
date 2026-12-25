#!/usr/bin/env bash
set -euo pipefail

# Run from frontend/ against testdata/docker-compose.e2e.yml only.
: "${E2E_ARTIFACT_DIR:?Set E2E_ARTIFACT_DIR to an absolute host evidence directory.}"
mkdir -p "$E2E_ARTIFACT_DIR"
device="emulator-${EMULATOR_PORT:-5554}"
api_base_url='http://10.0.2.2:18080/api/v1'
# The fixture's capture mailbox (Mailpit), where emailed codes arrive.
mailbox_url='http://10.0.2.2:18025'
# E2E_NO_IMPELLER=true renders with Skia. CI sets it: its emulator has no
# GPU, and Impeller on the host's software renderer (SwiftShader or
# lavapipe) crashed the emulator process itself mid-journey. Local runs on
# a hardware-accelerated emulator keep the default renderer, Impeller.
renderer_args=()
if [[ "${E2E_NO_IMPELLER:-}" == true ]]; then
  renderer_args=(--no-enable-impeller)
fi
saved_font_scale=$(adb -s "$device" shell settings get system font_scale | tr -d '\r')
saved_ime_setting=$(adb -s "$device" shell settings get secure show_ime_with_hard_keyboard | tr -d '\r')
saved_error_dialogs=$(adb -s "$device" shell settings get global hide_error_dialogs | tr -d '\r')

# adb waits forever for a device that went offline (an emulator that died
# mid-run did that on CI), so every call after the tests is bounded.
device_adb() {
  timeout 60 adb -s "$device" "$@"
}

restore_setting() {
  local namespace=$1 key=$2 value=$3
  if [[ "$value" == 'null' ]]; then
    device_adb shell settings delete "$namespace" "$key"
  else
    device_adb shell settings put "$namespace" "$key" "$value"
  fi
}

cleanup() {
  local status=$?
  trap - EXIT
  # Preserve the failing test's status while attempting every cleanup operation.
  set +e
  if [[ -n "${grant_pid:-}" ]]; then
    # Let a grant in progress finish (up to 2 s), then stop retrying.
    for _ in $(seq 1 20); do
      kill -0 "$grant_pid" 2> /dev/null || break
      sleep 0.1
    done
    kill "$grant_pid" 2> /dev/null
  fi
  if [[ -n "${connection_pid:-}" ]]; then
    kill "$connection_pid" 2> /dev/null
  fi
  device_adb shell cmd connectivity airplane-mode disable
  device_adb logcat -d > "$E2E_ARTIFACT_DIR/logcat.txt" 2>&1
  restore_setting system font_scale "$saved_font_scale"
  restore_setting secure show_ime_with_hard_keyboard "$saved_ime_setting"
  restore_setting global hide_error_dialogs "$saved_error_dialogs"
  device_adb shell am force-stop com.example.ecommerce_frontend
  exit "$status"
}
trap cleanup EXIT

# On a slow boot the launcher can freeze, and Android's "isn't responding" box
# then keeps the window focus: the app gets no native keyboard (seen on CI).
# Stopping the frozen app closes its box; later boxes are never shown.
adb -s "$device" shell settings put global hide_error_dialogs 1
close_frozen_app_dialogs() {
  local app
  adb -s "$device" shell dumpsys window windows | tr -d '\r' |
    sed -n 's/.*Application Not Responding: \([A-Za-z0-9_.]*\).*/\1/p' | sort -u |
    while read -r app; do
      echo "Closing the \"isn't responding\" box of $app"
      adb -s "$device" shell am force-stop "$app" < /dev/null
    done
}

close_frozen_app_dialogs
adb -s "$device" shell settings put system font_scale 1.0
# A stalled run fails with its logs instead of holding CI until the job limit.
timeout 10m flutter test -d "$device" "${renderer_args[@]}" \
  integration_test/real_backend_auth_test.dart \
  "--dart-define=API_BASE_URL=$api_base_url" --reporter expanded \
  2>&1 | tee "$E2E_ARTIFACT_DIR/auth.log"

close_frozen_app_dialogs
adb -s "$device" shell settings put system font_scale 2.0
adb -s "$device" shell settings put secure show_ime_with_hard_keyboard 1
# The journey uploads a profile photo. The system permission dialog is
# native UI the Flutter test cannot tap, so grant photo access instead. The
# auth run uninstalled the app and flutter drive installs it afresh, so keep
# trying until the package exists (the test checks the grant before use).
grant_photo_access() {
  for _ in $(seq 1 300); do
    if adb -s "$device" shell pm grant com.example.ecommerce_frontend \
      android.permission.READ_MEDIA_IMAGES > /dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  return 1
}
# Detached from the step's output so it can never hold the CI step open.
grant_photo_access > /dev/null 2>&1 < /dev/null &
grant_pid=$!
# The journey also uses the app without a connection. Only the host can switch
# airplane mode, so follow the log for the test's requests; adb itself does
# not need the emulator's network.
follow_connection_requests() {
  local wanted current=on
  while sleep 1; do
    wanted=$(grep -aoE 'E2E: connection (on|off), please' "$E2E_ARTIFACT_DIR/shopping.log" 2> /dev/null |
      tail -n 1 | cut -d ' ' -f 3 | tr -d ',') || true
    [[ -n "$wanted" && "$wanted" != "$current" ]] || continue
    if [[ "$wanted" == off ]]; then
      device_adb shell cmd connectivity airplane-mode enable || continue
    else
      device_adb shell cmd connectivity airplane-mode disable || continue
    fi
    current=$wanted
  done
}
: > "$E2E_ARTIFACT_DIR/shopping.log"
follow_connection_requests > /dev/null 2>&1 < /dev/null &
connection_pid=$!
timeout 25m flutter drive -d "$device" "${renderer_args[@]}" \
  --driver=test_driver/shopping_driver.dart \
  --target=integration_test/real_backend_shopping_test.dart \
  "--dart-define=API_BASE_URL=$api_base_url" \
  --dart-define=E2E_DISPOSABLE=true --dart-define=E2E_LANGUAGE=th \
  "--dart-define=E2E_MAILBOX_URL=$mailbox_url" \
  2>&1 | tee "$E2E_ARTIFACT_DIR/shopping.log"
