import 'package:json_annotation/json_annotation.dart';

part 'subject.g.dart';

@JsonSerializable()
class Subject {
  int? id;
  String name;
  int departmentId;
  int attendedClasses;
  int totalClasses;
  int requiredPercentage;

  Subject({
    this.id,
    required this.name,
    required this.departmentId,
    this.attendedClasses = 0,
    this.totalClasses = 0,
    this.requiredPercentage = 75,
  });

  double get currentPercentage {
    if (totalClasses == 0) {
      return 100.0;
    }
    return (attendedClasses / totalClasses) * 100;
  }

  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject(
      id: map['id'],
      name: map['name'],
      departmentId: map['departmentId'],
      attendedClasses: map['attendedClasses'],
      totalClasses: map['totalClasses'],
      requiredPercentage: map['requiredPercentage'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'departmentId': departmentId,
      'attendedClasses': attendedClasses,
      'totalClasses': totalClasses,
      'requiredPercentage': requiredPercentage,
    };
  }

  factory Subject.fromJson(Map<String, dynamic> json) => _$SubjectFromJson(json);

  Map<String, dynamic> toJson() => _$SubjectToJson(this);
}
