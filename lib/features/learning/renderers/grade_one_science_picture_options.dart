import 'package:flutter/material.dart';

import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../widgets/design/lumo_task_object_art.dart';

/// Real answer concepts, not a generic subject logo. Either every answer
/// has its own unambiguous representation or the original text-only row
/// stays intact. The correct answer is intentionally never consulted.
class GradeOneSciencePictureOptions {
  const GradeOneSciencePictureOptions._();

  static const _topics = <String, Map<String, _ChoicePicture>>{
    'Wetter': {
      'regen': _ChoicePicture(Icons.water_drop_rounded, Color(0xFF75DFFF)),
      'wind': _ChoicePicture(Icons.air_rounded, Color(0xFFE2F6FC)),
      'sonne':
          _ChoicePicture(Icons.wb_sunny_rounded, Color(0xFFFFD56D), 'Sonne'),
      'nebel': _ChoicePicture(Icons.foggy, Color(0xFFD8E1ED)),
      'wolken': _ChoicePicture(Icons.wb_cloudy_rounded, Color(0xFFEDF6FF)),
      'schnee': _ChoicePicture(Icons.ac_unit_rounded, Color(0xFFBDF4FF)),
      'gewitter': _ChoicePicture(Icons.thunderstorm_rounded, Color(0xFFE4C9FF)),
      'mond': _ChoicePicture(Icons.bedtime_rounded, Color(0xFFCDDCFF), 'Mond'),
    },
    'Jahreszeiten': {
      'fruehling':
          _ChoicePicture(Icons.local_florist_rounded, Color(0xFFFFADDA)),
      'sommer':
          _ChoicePicture(Icons.wb_sunny_rounded, Color(0xFFFFD56D), 'Sonne'),
      'herbst': _ChoicePicture(Icons.eco_rounded, Color(0xFFFFBE84)),
      'winter': _ChoicePicture(Icons.ac_unit_rounded, Color(0xFFBDF4FF)),
      'nacht': _ChoicePicture(Icons.bedtime_rounded, Color(0xFFCDDCFF), 'Mond'),
      'mittag': _ChoicePicture(Icons.schedule_rounded, Color(0xFFFFDC9C)),
    },
    'Tag und Nacht': {
      'sonne':
          _ChoicePicture(Icons.wb_sunny_rounded, Color(0xFFFFD56D), 'Sonne'),
      'mond': _ChoicePicture(Icons.bedtime_rounded, Color(0xFFCDDCFF), 'Mond'),
      'stern': _ChoicePicture(Icons.star_rounded, Color(0xFFFFDD77), 'Stern'),
      'laterne': _ChoicePicture(Icons.light_rounded, Color(0xFFFFE3A3)),
    },
    'Tiere': {
      // Only explicit concepts with real original object art or a clear
      // Material pictogram. An unknown species gets no partial answer set.
      'forelle': _ChoicePicture(Icons.set_meal_rounded, Color(0xFF8FDCF9)),
      'kaefer': _ChoicePicture(Icons.bug_report_rounded, Color(0xFFF9E5BB)),
    },
  };
  static const _animalArt = <String>{
    'affe',
    'biene',
    'elefant',
    'ente',
    'frosch',
    'fuchs',
    'hase',
    'huhn',
    'hund',
    'katze',
    'kuh',
    'loewe',
    'maus',
    'pferd',
    'pinguin',
    'schaf',
    'schwein',
  };

  static Map<String, Widget> forTask(TaskInstance task) {
    if (task.subject != LearningSubject.sachkunde ||
        task.parameters['grade'] != 1 ||
        task.options.length < 2 ||
        task.options.length > 6) {
      return const {};
    }
    final unit = task.parameters['unit'];
    final catalog = _topics[unit];
    if (catalog == null) return const {};
    final result = <String, Widget>{};
    final seenVisuals = <Object>{};
    for (final option in task.options) {
      final name = LumoTaskObjectArt.normalize(option.label);
      final animalAsset = unit == 'Tiere' && _animalArt.contains(name)
          ? LumoTaskObjectArt.assetForName(name)
          : null;
      final picture = catalog[name];
      final asset = animalAsset ?? LumoTaskObjectArt.assetForName(picture?.art);
      if ((asset == null && picture == null) ||
          !seenVisuals.add(asset ?? picture!.icon)) return const {};
      result[option.id] = ExcludeSemantics(
        key: ValueKey('science-choice-picture-${option.label}'),
        child: SizedBox.square(
          dimension: 54,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF143D6E),
              border: Border.all(color: const Color(0xFF69A7CE)),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: asset != null
                  ? Image.asset(asset,
                      fit: BoxFit.contain, filterQuality: FilterQuality.medium)
                  : Icon(picture!.icon, size: 33, color: picture.color),
            ),
          ),
        ),
      );
    }
    return result;
  }
}

class _ChoicePicture {
  const _ChoicePicture(this.icon, this.color, [this.art]);
  final IconData icon;
  final Color color;
  final String? art;
}
