/// Represents a student record, backed by the Supabase `students` table.
class Student {
  const Student({
    required this.id,
    required this.name,
    required this.className,
    required this.roll,
    this.fatherName = '',
    this.motherName = '',
    this.mobile = '',
    this.address = '',
    this.dob,
    this.aadhaarNumber = '',
    this.admissionNumber = '',
    this.admissionDate,
    this.sessionId,
  });

  final String id;
  final String name;
  final String className;
  final String roll;
  final String fatherName;
  final String motherName;
  final String mobile;
  final String address;
  final DateTime? dob;
  final String aadhaarNumber;
  final String admissionNumber;
  final DateTime? admissionDate;
  final String? sessionId;

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as String,
      name: json['name'] as String,
      className: json['class_name'] as String,
      roll: json['roll_number'] as String,
      fatherName: json['father_name'] as String? ?? '',
      motherName: json['mother_name'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      address: json['address'] as String? ?? '',
      dob: json['dob'] != null ? DateTime.parse(json['dob'] as String) : null,
      aadhaarNumber: json['aadhaar_number'] as String? ?? '',
      admissionNumber: json['admission_number'] as String? ?? '',
      admissionDate: json['admission_date'] != null
          ? DateTime.parse(json['admission_date'] as String)
          : null,
      sessionId: json['session_id'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'name': name,
      'class_name': className,
      'roll_number': roll,
      'father_name': fatherName,
      'mother_name': motherName,
      'mobile': mobile,
      'address': address,
      'dob': dob?.toIso8601String().split('T').first,
      'aadhaar_number': aadhaarNumber,
      'admission_number': admissionNumber,
      'admission_date': admissionDate?.toIso8601String().split('T').first,
      if (sessionId != null) 'session_id': sessionId,
    };
  }
}

/// The fixed list of classes offered by the school.
class SchoolClasses {
  SchoolClasses._();

  static const List<String> all = [
    '6th',
    '7th',
    '8th',
    '9th',
    '10th',
    '11th Arts',
    '11th Science',
    '12th Arts',
    '12th Science',
  ];
}
