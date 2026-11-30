import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../athlete/domain/athlete_models.dart';

/// Mensaje persistente en el historial de conversación con el Coach IA.
class AiChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? imageBase64;
  final MedicalExam? extractedMedicalExam;
  final bool examApplied;
  final String? providerUsed;

  const AiChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.imageBase64,
    this.extractedMedicalExam,
    this.examApplied = false,
    this.providerUsed,
  });

  Uint8List? get imageBytes {
    if (imageBase64 == null || imageBase64!.isEmpty) return null;
    try {
      return base64Decode(imageBase64!);
    } catch (_) {
      return null;
    }
  }

  AiChatMessage copyWith({
    String? id,
    String? text,
    bool? isUser,
    DateTime? timestamp,
    String? imageBase64,
    MedicalExam? extractedMedicalExam,
    bool? examApplied,
    String? providerUsed,
  }) {
    return AiChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      imageBase64: imageBase64 ?? this.imageBase64,
      extractedMedicalExam: extractedMedicalExam ?? this.extractedMedicalExam,
      examApplied: examApplied ?? this.examApplied,
      providerUsed: providerUsed ?? this.providerUsed,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'text': text,
      'isUser': isUser,
      'timestamp': Timestamp.fromDate(timestamp),
      if (imageBase64 != null) 'imageBase64': imageBase64,
      if (extractedMedicalExam != null)
        'extractedMedicalExam': extractedMedicalExam!.toMap(),
      'examApplied': examApplied,
      if (providerUsed != null) 'providerUsed': providerUsed,
    };
  }

  factory AiChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final ts = data['timestamp'];
    DateTime parsedTime = DateTime.now();
    if (ts is Timestamp) {
      parsedTime = ts.toDate();
    } else if (ts is String) {
      parsedTime = DateTime.tryParse(ts) ?? DateTime.now();
    }

    MedicalExam? parsedExam;
    final rawExam = data['extractedMedicalExam'];
    if (rawExam is Map<String, dynamic>) {
      parsedExam = MedicalExam.fromMap(rawExam);
    }

    return AiChatMessage(
      id: doc.id,
      text: data['text'] as String? ?? '',
      isUser: data['isUser'] as bool? ?? false,
      timestamp: parsedTime,
      imageBase64: data['imageBase64'] as String?,
      extractedMedicalExam: parsedExam,
      examApplied: data['examApplied'] as bool? ?? false,
      providerUsed: data['providerUsed'] as String?,
    );
  }
}
