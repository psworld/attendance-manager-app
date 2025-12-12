import 'package:json_annotation/json_annotation.dart';

part 'subject.g.dart';

@JsonSerializable()
class Subject {
  int? id;
  String name;
  int departmentId;
  int attendedClasses;
  int totalClasses;
  int canceledClasses;
  bool includeCancelledInCalculation;
  int requiredPercentage;

  Subject({
    this.id,
    required this.name,
    required this.departmentId,
    this.attendedClasses = 0,
    this.totalClasses = 0,
    this.canceledClasses = 0,
    this.includeCancelledInCalculation = false,
    this.requiredPercentage = 75,
  });

  double get currentPercentage {
    int effectiveTotal = totalClasses;
    int effectiveAttended = attendedClasses;

    if (includeCancelledInCalculation) {
      effectiveTotal += canceledClasses;
      effectiveAttended += canceledClasses;
    }

    if (effectiveTotal == 0) {
      return 100.0;
    }
    return (effectiveAttended / effectiveTotal) * 100;
  }

  int get classesToAttendToMeetGoal {
    int effectiveTotal = totalClasses;
    int effectiveAttended = attendedClasses;

    if (includeCancelledInCalculation) {
      effectiveTotal += canceledClasses;
      effectiveAttended += canceledClasses;
    }

    if (currentPercentage >= requiredPercentage) {
      return 0;
    }
    // Formula: x >= (RT - 100A) / (100 - R)
    final numerator =
        (requiredPercentage * effectiveTotal) - (100 * effectiveAttended);
    final denominator = 100 - requiredPercentage;
    if (denominator <= 0) return 999;
    return (numerator / denominator).ceil();
  }

  factory Subject.fromMap(Map<String, dynamic> map) {
    return Subject(
      id: map['id'],
      name: map['name'],
      departmentId: map['departmentId'],
      attendedClasses: map['attendedClasses'],
      totalClasses: map['totalClasses'],
      canceledClasses: map['canceledClasses'] ?? 0,
      includeCancelledInCalculation:
          (map['includeCancelledInCalculation'] ?? 0) == 1,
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
      'canceledClasses': canceledClasses,
      'includeCancelledInCalculation': includeCancelledInCalculation ? 1 : 0,
      'requiredPercentage': requiredPercentage,
    };
  }

  factory Subject.fromJson(Map<String, dynamic> json) =>
      _$SubjectFromJson(json);

  Map<String, dynamic> toJson() => _$SubjectToJson(this);
}
