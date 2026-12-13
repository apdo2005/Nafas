// كل التواريخ بتتخزن كنص بصيغة 'yyyy-MM-dd' عشان الـ JOIN على date يشتغل صح.

class UserProfile {
  final int? id;
  final String conditionType; // مثال: 'asthma' أو 'allergy'
  final String updatedAt; // ISO-8601

  const UserProfile({
    this.id,
    required this.conditionType,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'condition_type': conditionType,
        'updated_at': updatedAt,
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as int?,
        conditionType: map['condition_type'] as String,
        updatedAt: map['updated_at'] as String,
      );
}

class AirQualityLog {
  final int? id;
  final String date; // 'yyyy-MM-dd'
  final int hour; // 0..23
  final int aqi;
  final double pm25;
  final double no2;
  final String statusText;

  const AirQualityLog({
    this.id,
    required this.date,
    required this.hour,
    required this.aqi,
    required this.pm25,
    required this.no2,
    required this.statusText,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'date': date,
        'hour': hour,
        'aqi': aqi,
        'pm25': pm25,
        'no2': no2,
        'status_text': statusText,
      };

  factory AirQualityLog.fromMap(Map<String, dynamic> map) => AirQualityLog(
        id: map['id'] as int?,
        date: map['date'] as String,
        hour: map['hour'] as int,
        aqi: map['aqi'] as int,
        pm25: (map['pm25'] as num).toDouble(),
        no2: (map['no2'] as num).toDouble(),
        statusText: map['status_text'] as String,
      );
}

class SymptomLog {
  static const int good = 1; // كويس
  static const int moderate = 2; // متوسط
  static const int bad = 3; // وحش

  final int? id;
  final String date; // 'yyyy-MM-dd' — سجل واحد لكل يوم
  final int feelingLevel; // 1 | 2 | 3
  final String? notes;

  SymptomLog({
    this.id,
    required this.date,
    required this.feelingLevel,
    this.notes,
  }) : assert(feelingLevel >= good && feelingLevel <= bad,
            'feelingLevel لازم يكون 1 أو 2 أو 3');

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'date': date,
        'feeling_level': feelingLevel,
        'notes': notes,
      };

  factory SymptomLog.fromMap(Map<String, dynamic> map) => SymptomLog(
        id: map['id'] as int?,
        date: map['date'] as String,
        feelingLevel: map['feeling_level'] as int,
        notes: map['notes'] as String?,
      );
}
