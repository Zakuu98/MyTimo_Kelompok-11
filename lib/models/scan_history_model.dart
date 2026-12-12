import 'package:flutter/material.dart';

/// Model item Riwayat Pemindaian (Modul 1 & Shared State MyTimo)
/// Terhubung dengan Data Tanaman melalui [plantId] & [plantName].
class ScanHistoryItem {
  final String id;
  final String plantId;
  final String title;
  final String plantName;
  final String dateTimeText;
  final String status; // 'Sedang', 'Sehat', 'Parah'
  final String diseaseName; // 'Early Blight', 'Late Blight', 'Daun Sehat'
  final double confidence;
  final String imageAsset;
  final DateTime date;
  final String notes;

  const ScanHistoryItem({
    required this.id,
    this.plantId = '',
    required this.title,
    required this.plantName,
    required this.dateTimeText,
    required this.status,
    required this.diseaseName,
    required this.confidence,
    required this.imageAsset,
    required this.date,
    this.notes = '',
  });

  ScanHistoryItem copyWith({
    String? id,
    String? plantId,
    String? title,
    String? plantName,
    String? dateTimeText,
    String? status,
    String? diseaseName,
    double? confidence,
    String? imageAsset,
    DateTime? date,
    String? notes,
  }) {
    return ScanHistoryItem(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      title: title ?? this.title,
      plantName: plantName ?? this.plantName,
      dateTimeText: dateTimeText ?? this.dateTimeText,
      status: status ?? this.status,
      diseaseName: diseaseName ?? this.diseaseName,
      confidence: confidence ?? this.confidence,
      imageAsset: imageAsset ?? this.imageAsset,
      date: date ?? this.date,
      notes: notes ?? this.notes,
    );
  }

  Color get badgeBgColor {
    switch (status.toLowerCase()) {
      case 'sehat':
        return const Color(0xFFC5F3C1);
      case 'sedang':
        return const Color(0xFFEFDF64);
      case 'parah':
        return const Color(0xFFFFB1B1);
      default:
        return const Color(0xFFE5E7EB);
    }
  }

  Color get badgeTextColor {
    switch (status.toLowerCase()) {
      case 'sehat':
        return const Color(0xFF178401);
      case 'sedang':
        return const Color(0xFFBA6900);
      case 'parah':
        return const Color(0xFFCC0000);
      default:
        return const Color(0xFF374151);
    }
  }
}
