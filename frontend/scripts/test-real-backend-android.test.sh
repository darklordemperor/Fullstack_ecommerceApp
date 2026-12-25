#!/usr/bin/env bash
set -euo pipefail

# Exercise orchestration and failure cleanup without a device or Flutter SDK.
runner="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test-real-backend-android.sh"
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT
mkdir -p "$test_root/bin"

cat > "$test_root/bin/adb" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$COMMAND_LOG"
case "$*" in
  *'settings get system font_scale') printf '1.25\r\n' ;;
  *'settings get secure show_ime_with_hard_keyboard') printf '%s\r\n' "$INITIAL_IME" ;;
  *'settings get global hide_error_dialogs') printf 'null\r\n' ;;
  *'dumpsys window windows')
    printf '  Window #3 Window{5c3126f u0 %s}:\r\n' "$FROZEN" 'com.example/.Main' ;;
  *'logcat -d') printf 'device logs\n' ;;
esac
STUB
cat > "$test_root/bin/flutter" <<'STUB'
#!/usr/bin/env bash
printf 'flutter %s\n' "$*" >> "$COMMAND_LOG"
printf 'flutter %s output\n' "$1"
if [[ "$1" == drive && "$OFFLINE_STEP" == true ]]; then
  # The journey asks for each change and waits until the device made it.
  for change in 'off enable' 'on disable'; do
    printf 'I/flutter ( 1): E2E: connection %s, please\n' "${change% *}"
    for _ in $(seq 1 100); do
      tail -n 1 "$COMMAND_LOG" | grep -qF "airplane-mode ${change#* }" && break
      sleep 0.1
    done
  done
fi
if [[ "$1" == "$FAIL_PHASE" ]]; then exit 23; fi
STUB
chmod +x "$test_root/bin/adb" "$test_root/bin/flutter"
export PATH="$test_root/bin:$PATH"

require_line() {
  if ! grep -F -- "$1" "$COMMAND_LOG" > /dev/null; then
    printf 'Missing expected command: %s\n' "$1" >&2
    cat "$COMMAND_LOG" >&2
    exit 1
  fi
}

for scenario in success auth-failure shopping-failure no-impeller; do
  export COMMAND_LOG="$test_root/$scenario.commands"
  export E2E_ARTIFACT_DIR="$test_root/$scenario evidence"
  export EMULATOR_PORT=5580 INITIAL_IME=null FAIL_PHASE=none E2E_NO_IMPELLER= OFFLINE_STEP=
  export FROZEN='StatusBar'
  expected_status=0
  case "$scenario" in
    success) OFFLINE_STEP=true ;;
    auth-failure) FAIL_PHASE=test; expected_status=23 ;;
    shopping-failure) FAIL_PHASE=drive; INITIAL_IME=0; expected_status=23 ;;
    no-impeller)
      E2E_NO_IMPELLER=true
      FROZEN='Application Not Responding: com.android.launcher3' ;;
  esac
  set +e
  bash "$runner"
  status=$?
  set -e
  if [[ "$status" -ne "$expected_status" ]]; then
    printf '%s: expected status %s, got %s\n' "$scenario" "$expected_status" "$status" >&2
    exit 1
  fi
  require_line '-s emulator-5580 shell settings put system font_scale 1.0'
  if [[ "$scenario" == no-impeller ]]; then
    flag='--no-enable-impeller '
  else
    flag=''
    if grep -F -- '--no-enable-impeller' "$COMMAND_LOG" > /dev/null; then
      printf 'Impeller must stay on unless E2E_NO_IMPELLER=true.\n' >&2
      exit 1
    fi
  fi
  require_line "flutter test -d emulator-5580 ${flag}integration_test/real_backend_auth_test.dart --dart-define=API_BASE_URL=http://10.0.2.2:18080/api/v1"
  require_line '-s emulator-5580 shell settings put system font_scale 1.25'
  require_line '-s emulator-5580 shell am force-stop com.example.ecommerce_frontend'
  if [[ "$INITIAL_IME" == null ]]; then
    require_line '-s emulator-5580 shell settings delete secure show_ime_with_hard_keyboard'
  else
    require_line '-s emulator-5580 shell settings put secure show_ime_with_hard_keyboard 0'
  fi
  require_line '-s emulator-5580 shell settings put global hide_error_dialogs 1'
  require_line '-s emulator-5580 shell cmd connectivity airplane-mode disable'
  if [[ "$OFFLINE_STEP" == true ]]; then
    require_line '-s emulator-5580 shell cmd connectivity airplane-mode enable'
    # Once when the journey asked, once more in the cleanup.
    if [[ $(grep -cF 'airplane-mode disable' "$COMMAND_LOG") -ne 2 ]]; then
      printf 'The connection must come back when the journey asks.\n' >&2
      exit 1
    fi
  elif grep -F 'airplane-mode enable' "$COMMAND_LOG" > /dev/null; then
    printf 'Airplane mode must stay off unless the journey asks.\n' >&2
    exit 1
  fi
  require_line '-s emulator-5580 shell settings delete global hide_error_dialogs'
  stopped=$(grep -cF 'am force-stop' "$COMMAND_LOG")
  if [[ "$scenario" == no-impeller ]]; then
    require_line '-s emulator-5580 shell am force-stop com.android.launcher3'
  elif [[ "$stopped" -ne 1 ]]; then
    printf 'Only the app itself may be stopped when nothing is frozen.\n' >&2
    exit 1
  fi
  test -s "$E2E_ARTIFACT_DIR/auth.log"
  test -s "$E2E_ARTIFACT_DIR/logcat.txt"
  if [[ "$scenario" == auth-failure ]]; then
    if grep -F 'flutter drive' "$COMMAND_LOG" > /dev/null; then
      printf 'Shopping must not run after failed authentication.\n' >&2
      exit 1
    fi
  else
    require_line '-s emulator-5580 shell settings put system font_scale 2.0'
    require_line '-s emulator-5580 shell settings put secure show_ime_with_hard_keyboard 1'
    require_line '-s emulator-5580 shell pm grant com.example.ecommerce_frontend android.permission.READ_MEDIA_IMAGES'
    require_line "flutter drive -d emulator-5580 ${flag}--driver=test_driver/shopping_driver.dart --target=integration_test/real_backend_shopping_test.dart --dart-define=API_BASE_URL=http://10.0.2.2:18080/api/v1 --dart-define=E2E_DISPOSABLE=true --dart-define=E2E_LANGUAGE=th --dart-define=E2E_MAILBOX_URL=http://10.0.2.2:18025"
    test -s "$E2E_ARTIFACT_DIR/shopping.log"
  fi
  printf 'PASS: %s (exit status, fixture/driver flags, logs and settings cleanup)\n' "$scenario"
done
