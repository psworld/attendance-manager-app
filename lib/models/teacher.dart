import 'package:json_annotation/json_annotation.dart';

part 'teacher.g.dart';

@JsonSerializable()
class Teacher {
  int? id;
  String name;
  int departmentId;
  String? imagePath;
  String? designation;
  String? remarks;

  // This is not stored in DB, but used for UI.
  @JsonKey(includeFromJson: false, includeToJson: false)
  String? departmentName;

  Teacher({
    this.id,
    required this.name,
    required this.departmentId,
    this.imagePath,
    this.departmentName,
    this.designation,
    this.remarks,
  });

  factory Teacher.fromMap(Map<String, dynamic> map) {
    return Teacher(
      id: map['id'],
      name: map['name'],
      departmentId: map['departmentId'],
      imagePath: map['imagePath'],
      designation: map['designation'],
      remarks: map['remarks'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'departmentId': departmentId,
      'imagePath': imagePath,
      'designation': designation,
      'remarks': remarks,
    };
  }

  factory Teacher.fromJson(Map<String, dynamic> json) => _$TeacherFromJson(json);
  Map<String, dynamic> toJson() => _$TeacherToJson(this);
}
