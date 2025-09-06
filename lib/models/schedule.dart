class Schedule {
  int? id;
  String name;
  bool isEditable;

  Schedule({this.id, required this.name, this.isEditable = true});

  factory Schedule.fromMap(Map<String, dynamic> map) {
    return Schedule(
      id: map['id'],
      name: map['name'],
      // Defaults to true if the column doesn't exist (for backward compatibility)
      isEditable: map['isEditable'] == 0 ? false : true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'isEditable': isEditable ? 1 : 0,
    };
  }
}
