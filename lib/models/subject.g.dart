// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'subject.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Subject _$SubjectFromJson(Map<String, dynamic> json) => Subject(
  id: (json['id'] as num?)?.toInt(),
  name: json['name'] as String,
  departmentId: (json['departmentId'] as num).toInt(),
  attendedClasses: (json['attendedClasses'] as num?)?.toInt() ?? 0,
  totalClasses: (json['totalClasses'] as num?)?.toInt() ?? 0,
  requiredPercentage: (json['requiredPercentage'] as num?)?.toInt() ?? 75,
);

Map<String, dynamic> _$SubjectToJson(Subject instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'departmentId': instance.departmentId,
  'attendedClasses': instance.attendedClasses,
  'totalClasses': instance.totalClasses,
  'requiredPercentage': instance.requiredPercentage,
};
