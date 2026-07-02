class CourseModel {
  final int? id;
  final String courseCode;
  final String courseName;
  final int unit;
  final String semester;

  const CourseModel({
    this.id,
    required this.courseCode,
    required this.courseName,
    this.unit = 3,
    this.semester = '1',
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) {
    return CourseModel(
      id: json['course_id'] != null ? int.tryParse(json['course_id'].toString()) : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      courseCode: (json['course_code'] ?? json['courseCode'] ?? '').toString(),
      courseName: (json['course_title'] ?? json['courseName'] ?? '').toString(),
      unit: json['units'] != null ? int.tryParse(json['units'].toString()) ?? 0 : (json['unit'] != null ? int.tryParse(json['unit'].toString()) ?? 0 : 0),
      semester: (json['semester'] ?? '1').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'course_id': id,
      'course_code': courseCode,
      'course_title': courseName,
      'units': unit,
      'semester': semester,
    };
  }
}
