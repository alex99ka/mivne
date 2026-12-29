import 'package:mivne/study/content/course.dart';

/// Some of the engine's own tests learn the first chapter from start to end.
/// Until it is written they are skipped, and then they run by themselves.
final String? waits = course.first.lessons.every((l) => l.ready)
    ? null
    : 'chapter א is not written yet';
