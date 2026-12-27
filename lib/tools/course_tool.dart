
import 'package:firebase_ai/firebase_ai.dart';

/// Represents one course in the catalogue.
class Course {
  const Course({
    required this.code,
    required this.title,
    required this.time,
    required this.room,
  });

  final String code;
  final String title;
  final String time;
  final String room;

  factory Course.fromJson(Map<String, dynamic> json) => Course(
        code: json['code'] as String,
        title: json['title'] as String,
        time: json['time'] as String,
        room: json['room'] as String,
      );
}

/// Declares the tool that the AI model can call.
final courseToolDeclaration = FunctionDeclaration(
  'find_course',
  'Looks up the time and room of a course by its code, for example COMP205.',
  parameters: {
    'code': Schema.string(
      description: 'The course code, e.g. COMP205',
    ),
  },
);

/// Searches the catalogue using the course code.
Map<String, Object?> findCourse(
  Map<String, Object?> args,
  List<Course> catalog,
) {
  // Get the course code from the arguments.
  final rawCode = args['code'];

  // Check whether the code is missing, empty or not a String.
  if (rawCode is! String || rawCode.trim().isEmpty) {
    return {
      'found': false,
      'error': 'missing code',
    };
  }

  // Remove spaces and convert the code to uppercase.
  final code = rawCode.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  // Search for the matching course in the catalogue.
  for (final course in catalog) {
    if (course.code.replaceAll(RegExp(r'\s+'), '').toUpperCase() == code) {
      // Return the details when a course is found.
      return {
        'found': true,
        'code': course.code,
        'title': course.title,
        'time': course.time,
        'room': course.room,
      };
    }
  }

  // Return an error if the course does not exist.
  return {
    'found': false,
    'error': 'unknown course',
  };
}