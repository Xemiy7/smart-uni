class ResultModel {
  final int? id;
  final String courseCode;
  final String courseName;
  final String grade;
  final double? score;
  final String semester;

  const ResultModel({
    this.id,
    required this.courseCode,
    required this.courseName,
    this.grade = '',
    this.score,
    this.semester = '1',
  });

  factory ResultModel.fromJson(Map<String, dynamic> json) {
    return ResultModel(
      id: json['result_id'] != null ? int.tryParse(json['result_id'].toString()) : (json['id'] != null ? int.tryParse(json['id'].toString()) : null),
      courseCode: (json['course_code'] ?? json['courseCode'] ?? '').toString(),
      courseName: (json['course_title'] ?? json['courseName'] ?? '').toString(),
      grade: (json['grade'] ?? '').toString(),
      score: json['score'] != null ? double.tryParse(json['score'].toString()) : (json['mark'] != null ? double.tryParse(json['mark'].toString()) : null),
      semester: (json['semester'] ?? '1').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'result_id': id,
      'course_code': courseCode,
      'course_title': courseName,
      'grade': grade,
      if (score != null) 'score': score,
      'semester': semester,
    };
  }
}
