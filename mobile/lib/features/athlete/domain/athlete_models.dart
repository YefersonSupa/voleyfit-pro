/// Modelo para la Ficha Médica y Antropometría del atleta (Nutri Qaly / Examen Físico).
class MedicalExam {
  final String date;
  final String weightKg;
  final String heightCm;
  final String bodyFatPercent;
  final String muscleMass;
  final String bloodPressure;
  final String chestCm;
  final String waistCm;
  final String hipsCm;
  final String armCm;
  final String thighCm;
  final String calfCm;
  final String gait;
  final String knees;
  final String doctorNotes;
  final String alerts;

  const MedicalExam({
    required this.date,
    required this.weightKg,
    required this.heightCm,
    required this.bodyFatPercent,
    required this.muscleMass,
    required this.bloodPressure,
    required this.chestCm,
    required this.waistCm,
    required this.hipsCm,
    required this.armCm,
    required this.thighCm,
    required this.calfCm,
    required this.gait,
    required this.knees,
    required this.doctorNotes,
    required this.alerts,
  });

  factory MedicalExam.defaultBaseline() {
    return const MedicalExam(
      date: '2026-11-05',
      weightKg: '55.3',
      heightCm: '172.0',
      bodyFatPercent: '8.8',
      muscleMass: '28.3 kg (50.4 magra)',
      bloodPressure: '115/75 (Normal)',
      chestCm: '90.0',
      waistCm: '78.0',
      hipsCm: '86.0',
      armCm: '25.0',
      thighCm: '43.0',
      calfCm: '31.0',
      gait: 'Neutra',
      knees: 'Normal',
      doctorNotes:
          'Objetivo: Ganar Masa Muscular, mejorar resistencia y fuerza. Subir a 65.1 kg con superávit limpio sin taparse de grasa. Sin antecedentes patológicos (S/A).',
      alerts:
          'Muslos (43 cm) y brazos (25 cm) son puntos prioritarios. Hidratación calculada en 2.8 a 3.0 L por ECF de 13.8L.',
    );
  }

  double get heightMeters => (double.tryParse(heightCm) ?? 172.0) / 100.0;
  double get weightNum => double.tryParse(weightKg) ?? 55.3;
  double get fatPercentNum => double.tryParse(bodyFatPercent) ?? 8.8;
  double get fatKg => (weightNum * fatPercentNum) / 100.0;

  String get muscleShort {
    final base = muscleMass.split('(').first.trim();
    return base.contains('kg') ? base : '$base kg';
  }

  MedicalExam copyWith({
    String? date,
    String? weightKg,
    String? heightCm,
    String? bodyFatPercent,
    String? muscleMass,
    String? bloodPressure,
    String? chestCm,
    String? waistCm,
    String? hipsCm,
    String? armCm,
    String? thighCm,
    String? calfCm,
    String? gait,
    String? knees,
    String? doctorNotes,
    String? alerts,
  }) {
    return MedicalExam(
      date: date ?? this.date,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      bodyFatPercent: bodyFatPercent ?? this.bodyFatPercent,
      muscleMass: muscleMass ?? this.muscleMass,
      bloodPressure: bloodPressure ?? this.bloodPressure,
      chestCm: chestCm ?? this.chestCm,
      waistCm: waistCm ?? this.waistCm,
      hipsCm: hipsCm ?? this.hipsCm,
      armCm: armCm ?? this.armCm,
      thighCm: thighCm ?? this.thighCm,
      calfCm: calfCm ?? this.calfCm,
      gait: gait ?? this.gait,
      knees: knees ?? this.knees,
      doctorNotes: doctorNotes ?? this.doctorNotes,
      alerts: alerts ?? this.alerts,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': date,
      'weight': weightKg,
      'height': heightCm,
      'fat': bodyFatPercent,
      'muscle': muscleMass,
      'bp': bloodPressure,
      'chest': chestCm,
      'waist': waistCm,
      'hips': hipsCm,
      'arm': armCm,
      'thigh': thighCm,
      'calf': calfCm,
      'gait': gait,
      'knees': knees,
      'doctorNotes': doctorNotes,
      'alerts': alerts,
    };
  }

  factory MedicalExam.fromMap(Map<String, dynamic> map) {
    final def = MedicalExam.defaultBaseline();
    return MedicalExam(
      date: map['date'] as String? ?? def.date,
      weightKg: map['weight'] as String? ?? def.weightKg,
      heightCm: map['height'] as String? ?? def.heightCm,
      bodyFatPercent: map['fat'] as String? ?? def.bodyFatPercent,
      muscleMass: map['muscle'] as String? ?? def.muscleMass,
      bloodPressure: map['bp'] as String? ?? def.bloodPressure,
      chestCm: map['chest'] as String? ?? def.chestCm,
      waistCm: map['waist'] as String? ?? def.waistCm,
      hipsCm: map['hips'] as String? ?? def.hipsCm,
      armCm: map['arm'] as String? ?? def.armCm,
      thighCm: map['thigh'] as String? ?? def.thighCm,
      calfCm: map['calf'] as String? ?? def.calfCm,
      gait: map['gait'] as String? ?? def.gait,
      knees: map['knees'] as String? ?? def.knees,
      doctorNotes: map['doctorNotes'] as String? ?? def.doctorNotes,
      alerts: map['alerts'] as String? ?? def.alerts,
    );
  }
}

/// Comida planificada dentro de la dieta universitaria.
class NutritionMeal {
  final String title;
  final String badge;
  final List<String> items;
  final String note;

  const NutritionMeal({
    required this.title,
    required this.badge,
    required this.items,
    required this.note,
  });
}

/// Fase de calentamiento pre-partido en cancha de vóley.
class PrematchPhase {
  final String title;
  final String duration;
  final String subtitle;
  final List<String> steps;
  final String videoUrl;

  const PrematchPhase({
    required this.title,
    required this.duration,
    this.subtitle = '',
    required this.steps,
    required this.videoUrl,
  });
}

/// Término del glosario técnico o hábito saludable.
class GuideItem {
  final String title;
  final String subtitle;
  final String content;

  const GuideItem({
    required this.title,
    required this.subtitle,
    required this.content,
  });
}
