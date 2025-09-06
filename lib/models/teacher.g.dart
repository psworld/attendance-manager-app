// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'teacher.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Teacher _$TeacherFromJson(Map<String, dynamic> json) => Teacher(
  id: (json['id'] as num?)?.toInt(),
  name: json['name'] as String,
  departmentId: (json['departmentId'] as num).toInt(),
  imagePath: json['imagePath'] as String?,
  designation: json['designation'] as String?,
  remarks: json['remarks'] as String?,
);

Map<String, dynamic> _$TeacherToJson(Teacher instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'departmentId': instance.departmentId,
  'imagePath': instance.imagePath,
  'designation': instance.designation,
  'remarks': instance.remarks,
};
