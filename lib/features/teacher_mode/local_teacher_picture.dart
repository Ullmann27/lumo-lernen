import '../../core/lumo_image_generator.dart';

/// Authored pictures already shipped with the app; no generated server image.
class LocalTeacherPicture {
  const LocalTeacherPicture(this.label, this.fileName);

  final String label;
  final String fileName;

  String get asset => 'assets/lumo_design/task_objects/$fileName.webp';
  String get semanticLabel => 'Lernbild: $label';

  static const pictures = <String, LocalTeacherPicture>{
    'hund': LocalTeacherPicture('Hund', 'hund'),
    'katze': LocalTeacherPicture('Katze', 'katze'),
    'hase': LocalTeacherPicture('Hase', 'hase'),
    'maus': LocalTeacherPicture('Maus', 'maus'),
    'pferd': LocalTeacherPicture('Pferd', 'pferd'),
    'kuh': LocalTeacherPicture('Kuh', 'kuh'),
    'schaf': LocalTeacherPicture('Schaf', 'schaf'),
    'schwein': LocalTeacherPicture('Schwein', 'schwein'),
    'huhn': LocalTeacherPicture('Huhn', 'huhn'),
    'ente': LocalTeacherPicture('Ente', 'ente'),
    'fuchs': LocalTeacherPicture('Fuchs', 'fuchs'),
    'frosch': LocalTeacherPicture('Frosch', 'frosch'),
    'löwe': LocalTeacherPicture('Löwe', 'loewe'),
    'loewe': LocalTeacherPicture('Löwe', 'loewe'),
    'elefant': LocalTeacherPicture('Elefant', 'elefant'),
    'affe': LocalTeacherPicture('Affe', 'affe'),
    'pinguin': LocalTeacherPicture('Pinguin', 'pinguin'),
    'biene': LocalTeacherPicture('Biene', 'biene'),
    'baum': LocalTeacherPicture('Baum', 'baum'),
    'birne': LocalTeacherPicture('Birne', 'birne'),
    'banane': LocalTeacherPicture('Banane', 'banane'),
    'karotte': LocalTeacherPicture('Karotte', 'karotte'),
    'ball': LocalTeacherPicture('Ball', 'ball'),
    'auto': LocalTeacherPicture('Auto', 'auto'),
    'bus': LocalTeacherPicture('Bus', 'bus'),
    'haus': LocalTeacherPicture('Haus', 'haus'),
    'sonne': LocalTeacherPicture('Sonne', 'sonne'),
    'mond': LocalTeacherPicture('Mond', 'mond'),
  };

  static LocalTeacherPicture? forPrompt(String prompt) {
    final topic = LumoImageGenerator.extractMainTopic(prompt);
    return pictures[topic];
  }
}
