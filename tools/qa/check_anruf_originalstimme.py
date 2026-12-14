"""Static release guard for the original-fox speaker route in regular calls."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


def strictly_bundled(call_screen: str, voice: str) -> bool:
    call = call_screen.split("Future<void> _speakAll(", 1)[1]
    call = call.split("Future<void>.delayed", 1)[0]
    bundled = voice.split("Future<bool> speakBundledWebsiteRecording(", 1)[1]
    bundled = bundled.split("Future<void> _play(", 1)[0]
    return (
        ".speakBundledWebsiteRecording(" in call
        and ".speakAndWaitCompleted(" not in call
        and "localVoiceLicenseAccepted" not in call
        and "allowLocalLessonSpeech" not in call
        and "websiteRecordingOnly: true" in bundled
        and "allowLocalLessonSpeech:" not in bundled
    )


class CallVoiceContract(unittest.TestCase):
    def setUp(self):
        self.screen = (ROOT / "lib/features/tutoring/lumo_call_screen.dart").read_text()
        self.voice = (ROOT / "lib/core/lumo_voice.dart").read_text()

    def test_call_allows_only_bundled_original_recordings(self):
        self.assertTrue(strictly_bundled(self.screen, self.voice))

    def test_guard_detects_a_second_voice_route(self):
        self.assertFalse(strictly_bundled(
            self.screen.replace(".speakBundledWebsiteRecording(", ".speakAndWaitCompleted("),
            self.voice,
        ))

    def test_guard_detects_disabling_recording_only(self):
        self.assertFalse(strictly_bundled(
            self.screen, self.voice.replace("websiteRecordingOnly: true", "websiteRecordingOnly: false")
        ))


if __name__ == "__main__":
    unittest.main()
