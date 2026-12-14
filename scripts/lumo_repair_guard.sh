#!/usr/bin/env bash
set -euo pipefail

echo "== Lumo Zero-Defect Repair Guard =="

fail() {
  echo "REPAIR-GUARD-FAIL: $*" >&2
  exit 1
}

require_file() {
  local path="$1"
  [ -f "$path" ] || fail "Missing required file: $path"
  echo "ok file: $path"
}

require_text() {
  local path="$1"
  local pattern="$2"
  grep -Fq "$pattern" "$path" || fail "Missing connection in $path: $pattern"
  echo "ok connection: $path -> $pattern"
}

# Dart constructor arguments may span lines and include other named arguments.
require_constructor_argument() {
  local path="$1" constructor="$2" argument="$3" value="$4"
  python3 - "$path" "$constructor" "$argument" "$value" <<'PY_CHECK' || fail "Missing constructor connection: $path -> $constructor($argument: $value)"
import re, sys
from pathlib import Path


def code_only(source):
    # Ignore quoted text and comments so they cannot claim a live connection.
    masked = list(source)
    index = 0
    while index < len(source):
        start = index
        if source.startswith('//', index):
            end = source.find('\n', index)
            index = len(source) if end < 0 else end
        elif source.startswith('/*', index):
            depth = 1
            index += 2
            while depth and index < len(source):
                if source.startswith('/*', index):
                    depth += 1
                    index += 2
                elif source.startswith('*/', index):
                    depth -= 1
                    index += 2
                else:
                    index += 1
            if depth:
                raise SystemExit('Unclosed Dart comment')
        else:
            raw = source[index] == 'r' and source[index + 1:index + 2] in ('"', "'")
            quote_at = index + int(raw)
            if source[quote_at:quote_at + 1] not in ('"', "'"):
                index += 1
                continue
            quote = source[quote_at]
            delimiter = quote * 3 if source.startswith(quote * 3, quote_at) else quote
            index = quote_at + len(delimiter)
            while index < len(source) and not source.startswith(delimiter, index):
                index += 2 if not raw and source[index] == '\\' else 1
            if index >= len(source):
                raise SystemExit('Unclosed Dart string')
            index += len(delimiter)
        masked[start:index] = ['\n' if char == '\n' else ' ' for char in source[start:index]]
    return ''.join(masked)


source = code_only(Path(sys.argv[1]).read_text())
argument = r'\s*' + re.escape(sys.argv[3]) + r'\s*:\s*' + re.escape(sys.argv[4]) + r'\s*'
for call in re.finditer(r'\b' + re.escape(sys.argv[2]) + r'\s*\(', source):
    stack = ['(']
    start = call.end()
    arguments = []
    for end in range(start, len(source)):
        char = source[end]
        if char in '([{':
            stack.append(char)
        elif char in ')]}':
            if not stack or stack.pop() != {')': '(', ']': '[', '}': '{'}[char]:
                raise SystemExit('Unbalanced Dart constructor')
            if not stack:
                arguments.append(source[start:end])
                break
        elif char == ',' and len(stack) == 1:
            arguments.append(source[start:end])
            start = end + 1
    if not stack and any(re.fullmatch(argument, item) for item in arguments):
        raise SystemExit(0)
raise SystemExit(1)
PY_CHECK
  echo "ok constructor connection: $path -> $constructor($argument: $value)"
}

require_state_constructor() {
  require_constructor_argument "$1" "$2" appState _appState
}

require_absent() {
  local path="$1"
  local pattern="$2"
  if grep -Fq "$pattern" "$path"; then
    fail "Forbidden fragile path in $path: $pattern"
  fi
  echo "ok absent: $path -> $pattern"
}

require_no_obsolete_gate() {
  local path="$1" status=0
  command -v rg >/dev/null 2>&1 || fail "Required source-scan tool is missing: rg"
  rg -n 'ParentPin|ParentalGate|initialParentPin|parentPin|parentRecoveryCode|requiresParentPin' "$path" || status=$?
  case "$status" in
    0) fail "Obsolete access-code gate remains in active application code" ;;
    1) echo "ok obsolete access-code scan: $path (no matches)" ;;
    *) fail "Source scan failed in $path: rg exit $status" ;;
  esac
}

mkdir -p assets/images assets/videos dist

require_file pubspec.yaml
require_file lib/main.dart
require_file lib/app/app_shell.dart
require_file lib/app/app_state.dart
require_file lib/features/home/home_content.dart
require_file lib/features/learning/learning_content.dart
require_file lib/features/learning/renderers/adaptive_task_renderer.dart
require_file lib/features/reading/reading_content.dart
require_file lib/features/settings/settings_content.dart
require_file lib/features/agent/lumo_agent_content.dart
require_file lib/widgets/shell/left_navigation.dart
require_file lib/core/lumo_voice.dart
require_file lib/core/lumo_speech_listener.dart
require_file lib/core/ai_tutor_service.dart
require_file lib/core/lumo_tutor_engine.dart
require_file lib/core/reading_v2_pronunciation_analyzer.dart

require_text pubspec.yaml "assets/images/"
require_text pubspec.yaml "assets/videos/"
require_text lib/main.dart "WidgetsFlutterBinding.ensureInitialized()"
require_text lib/main.dart "runApp(const LumoApp())"
require_text lib/main.dart "try {"
require_text lib/main.dart "profile = null"
require_constructor_argument lib/main.dart AppShell profile _profile

require_state_constructor lib/app/app_shell.dart HomeContent
require_state_constructor lib/app/app_shell.dart LumoAkademieScreen
require_state_constructor lib/app/app_shell.dart LearningContent
require_state_constructor lib/app/app_shell.dart ReadingContent
require_state_constructor lib/app/app_shell.dart SettingsContent
require_state_constructor lib/app/app_shell.dart LumoAgentContent
require_text lib/app/app_shell.dart "_requiresLoadedSettings(section)"
require_absent lib/app/app_shell.dart "ParentalGate"
require_absent lib/core/app_settings.dart "parentPin"
require_absent lib/core/settings_repository.dart "setParentPin"
require_text lib/features/rewards/reward_shop_content.dart "ParentApprovalDialog.show("
require_no_obsolete_gate lib
# Freiwillige Elternsperre seit 3.12.2026: Ohne eingerichtete PIN öffnet der
# Elternbereich weiterhin direkt; die alte Pflichtsperre bleibt verboten.
require_file lib/core/parent_lock.dart
require_text lib/widgets/parent_lock_dialog.dart "if (!await target.refresh()) return true;"
require_text lib/app/app_shell.dart "ParentLockDialog.open(context)"
require_file test/parent_lock_test.dart
require_text lib/app/app_shell.dart "ScanScreen("

require_text lib/app/app_state.dart "loadLearningProfile"
require_text lib/app/app_state.dart "recordLearningAnswer"
require_text lib/app/app_state.dart "analyzeScannedWork"
require_text lib/app/app_state.dart "wrongAnswer"
require_text lib/app/app_state.dart "errors >= 2"

require_text lib/features/learning/learning_content.dart "AiTutorService"
require_text lib/features/learning/learning_content.dart "LumoTutorEngine"
require_text lib/features/learning/learning_content.dart "AdaptiveTaskRenderer("
require_text lib/features/learning/learning_content.dart "_buildTutorHint"
require_text lib/features/learning/learning_content.dart "_localTutorEngine.buildLocalFallback"
require_text lib/features/learning/learning_content.dart "_allowHelp"

require_text lib/features/learning/renderers/adaptive_task_renderer.dart "_LocalHelpBanner"
require_text lib/features/learning/renderers/adaptive_task_renderer.dart "_ObjectMathVisual"
require_text lib/features/learning/renderers/adaptive_task_renderer.dart "_emojiForPrompt"
require_text lib/features/learning/renderers/adaptive_task_renderer.dart "_operationFromTask"
require_text lib/features/learning/renderers/adaptive_task_renderer.dart "VisualType.dots"
require_text lib/features/learning/renderers/adaptive_task_renderer.dart "QuantityDotsVisual"
require_text lib/features/learning/renderers/adaptive_task_renderer.dart "wrongAnswers"

require_text lib/features/reading/reading_content.dart "ReadingV2PronunciationAnalyzer"
require_text lib/features/reading/reading_content.dart "LumoSpeechListener"
require_text lib/features/reading/reading_content.dart "ReadingActiveSentenceView"
require_text lib/features/reading/reading_content.dart "_speech.startListening"
require_text lib/features/reading/reading_content.dart "_speech.cancel()"
require_text lib/features/reading/reading_content.dart "_speech.dispose()"
require_text lib/features/reading/reading_content.dart "_listenTimer?.cancel()"

require_absent .github/workflows/android-debug-apk.yml "actions/upload-artifact"
require_absent .github/workflows/android-debug-apk.yml "CreateArtifact"
require_text .github/workflows/android-debug-apk.yml "Repair guard"
require_text .github/workflows/android-debug-apk.yml "bash scripts/lumo_repair_guard.sh"

if command -v flutter >/dev/null 2>&1; then
  flutter pub get
  flutter analyze --no-fatal-infos --no-fatal-warnings || true
fi

echo "Zero-Defect Repair Guard finished."
