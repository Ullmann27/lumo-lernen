import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_visual_aid_service.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';

LumoTask task(String prompt, String answer) => LumoTask(
      id: 'local-visual-test',
      grade: 1,
      subject: 'Mathematik',
      unit: 'Plus bis 10',
      prompt: prompt,
      answer: answer,
      choices: const [],
      explanation: 'Eine lokale Erklärung.',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const service = LumoVisualAidService();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'picture help never creates a transport in any parent mode or attempt',
    () async {
      var networkClients = 0;
      await HttpOverrides.runZoned(
        () async {
          for (final mode in AiLearningMode.values) {
            for (final attempt in [0, 2, 3, 10]) {
              final settings = AppSettings(
                aiProxyEnabled: true,
                aiLearningMode: mode,
                aiProxyUrl: 'https://unused.invalid',
              );
              expect(
                service.shouldUsePaidImage(
                  task: task('3 + 2 = ?', '5'),
                  attemptCount: attempt,
                  childRequestedImage: true,
                  settings: settings,
                ),
                isFalse,
              );
              final aid = await service.buildAid(
                task: task('3 + 2 = ?', '5'),
                grade: 1,
                attemptCount: attempt,
                settings: settings,
                childId: 'synthetic-child',
                childName: 'SYNTHETIC_PRIVATE_NAME',
                childRequestedImage: true,
              );
              expect(aid.source, 'local_visual');
              expect(aid.costly, isFalse);
              expect(aid.hasImage, isFalse);
              expect(aid.steps, hasLength(3));
              expect(aid.steps.last.caption, contains('5 '));
              expect(aid.steps.last.visual.split(' '), hasLength(5));
            }
          }
        },
        createHttpClient: (_) {
          networkClients++;
          throw StateError(
            'No remote transport is authorized for picture help.',
          );
        },
      );
      expect(networkClients, 0);
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        expect(
          prefs.get(key).toString(),
          isNot(contains('SYNTHETIC_PRIVATE_NAME')),
        );
      }
      final recent = await const LumoVisualAidMemory().recentThemes(
        childId: 'synthetic-child',
      );
      expect(recent.length, lessThanOrEqualTo(8));
    },
  );

  test(
    'local count pictures agree with independent small arithmetic results',
    () async {
      for (var a = 0; a <= 10; a++) {
        for (var b = 0; b <= 10; b++) {
          for (final operator in ['+', '-', '−']) {
            final result = operator == '+' ? a + b : a - b;
            if (result < 0) continue;
            final aid = await service.buildAid(
              task: task('$a $operator $b = ?', '$result'),
              grade: 1,
              attemptCount: 3,
              settings: const AppSettings(),
              childId: 'counting-fixture',
            );
            expect(aid.steps, hasLength(3), reason: '$a $operator $b');
            if (result == 0) {
              expect(aid.steps.last.visual, startsWith('0 '));
            } else {
              expect(
                aid.steps.last.visual.split(' '),
                hasLength(result),
                reason: '$a $operator $b',
              );
            }
            if (b == 0) expect(aid.explanation, contains('bleibt gleich'));
            if (b == 1) {
              expect(
                  aid.steps[1].caption,
                  contains(
                      operator == '+' ? 'kommt dazu' : 'wird weggenommen'));
            }
            if (operator != '+' && result == 1) {
              expect(aid.steps.last.caption, startsWith('3. Übrig bleibt 1 '));
            }
          }
        }
      }
    },
  );

  test(
    'unsupported expressions retain authored content instead of wrong pictures',
    () async {
      const cases = {
        '1.5 + 2 = ?': '3.5',
        '1,5 + 2 = ?': '3,5',
        '-3 + 5 = ?': '2',
        '2 + 3 - 1 = ?': '4',
        '3 + 2 = ?': '6',
        '20 + 10 = ?': '30',
      };
      for (final entry in cases.entries) {
        final aid = await service.buildAid(
          task: task(entry.key, entry.value),
          grade: 1,
          attemptCount: 3,
          settings: const AppSettings(),
          childId: 'boundary-fixture',
        );
        expect(aid.title, 'Bildhilfe zu Mathematik', reason: entry.key);
        expect(aid.steps.first.visual, entry.key);
        expect(aid.steps[2].visual, entry.value);
      }
    },
  );
}
