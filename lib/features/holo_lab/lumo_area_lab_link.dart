import 'package:flutter/material.dart';

import '../../core/explain/lumo_explain_model.dart';
import '../../widgets/holo/lumo_holo.dart';
import 'lumo_holo_area_lab_screen.dart';
import 'lumo_shape_lesson.dart';
import 'lumo_shape_lesson_screen.dart';

/// Weg von einer Flächen- oder Umfangaufgabe in Lumos Holo-Stunde und ins
/// Flächen-Labor.
///
/// Das Labor öffnet nie mit dem Rechteck der Aufgabe: Dort stünde sonst die
/// Lösung als Zahl. Das Kind baut selbst und zählt selbst.
class LumoAreaLabLink extends StatelessWidget {
  const LumoAreaLabLink({super.key, required this.model, this.quiet = false});

  final ShapeModel model;
  final bool quiet;

  /// Passt das Labor zu diesem Holo-Bild?
  static ShapeModel? of(ExplainModel? model) => model is ShapeModel &&
          (model.mode == ShapeMode.area || model.mode == ShapeMode.perimeter) &&
          (model.kind == ShapeKind.rectangle || model.kind == ShapeKind.square)
      ? model
      : null;

  /// Startform, deren Fläche und Umfang beide anders sind als in der
  /// Aufgabe. So steht im Labor keine Zahl, die schon die Antwort wäre.
  static HoloAreaShape startShape(ShapeModel model) {
    final area = model.width * model.height;
    final perimeter = 2 * (model.width + model.height);
    for (final (w, h) in const [(4, 3), (5, 2), (3, 3), (6, 3)]) {
      final shape = HoloAreaShape.rectangle(w, h);
      if (shape.area != area && shape.perimeter != perimeter) return shape;
    }
    return HoloAreaShape.rectangle(2, 1);
  }

  @override
  Widget build(BuildContext context) {
    final perimeter = model.mode == ShapeMode.perimeter;
    final lesson = ShapeLesson.forModel(model);
    final style = OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      minimumSize: const Size(48, 48),
      side: BorderSide(color: LumoHolo.cyan.withOpacity(.7), width: 1.3),
      textStyle: const TextStyle(
          fontFamily: 'Nunito', fontSize: 15, fontWeight: FontWeight.w800),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          // Erst verstehen, dann selbst bauen.
          if (lesson != null)
            OutlinedButton.icon(
              key: const ValueKey('lumo-explain-shape-lesson'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LumoShapeLessonScreen(
                    lesson: lesson,
                    reduceMotion: quiet,
                    doneLabel: 'Zurück zur Tafel',
                  ),
                ),
              ),
              icon: const Icon(Icons.school_rounded, size: 20),
              label: Text(perimeter
                  ? 'Lumo erklärt den Umfang'
                  : 'Lumo erklärt die Fläche'),
              style: style.copyWith(
                side: WidgetStatePropertyAll(BorderSide(
                    color: LumoHolo.gold.withOpacity(.85), width: 1.3)),
              ),
            ),
          OutlinedButton.icon(
            key: const ValueKey('lumo-explain-area-lab'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => LumoHoloAreaLabScreen(
                  reduceMotion: quiet,
                  initialShape: startShape(model),
                  initialView:
                      perimeter ? HoloAreaView.perimeter : HoloAreaView.area,
                ),
              ),
            ),
            icon: const Icon(Icons.grid_on_rounded, size: 20),
            label: Text(perimeter
                ? 'Rand im Flächen-Labor abgehen'
                : 'Im Flächen-Labor selbst bauen'),
            style: style,
          ),
        ],
      ),
    );
  }
}
