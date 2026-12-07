/// Satu catatan riwayat (estimasi harga atau simulasi KPR).
class HistoryRecord {
  const HistoryRecord({
    required this.type,
    required this.location,
    required this.result,
    required this.date,
    this.remoteId,
    this.bed,
    this.bath,
    this.carport,
    this.surfaceArea,
    this.buildingArea,
    this.modelVersion,
  });

  /// 'prediksi' atau 'kpr'
  final String type;
  final String location;
  final int result;
  final DateTime date;
  final String? remoteId;
  final int? bed;
  final int? bath;
  final int? carport;
  final double? surfaceArea;
  final double? buildingArea;
  final String? modelVersion;

  bool get isPrediction => type == 'prediksi';

  Map<String, dynamic> toJson() => {
        'type': type,
        'location': location,
        'result': result,
        'date': date.toIso8601String(),
        if (remoteId != null) 'remote_id': remoteId,
        if (bed != null) 'bed': bed,
        if (bath != null) 'bath': bath,
        if (carport != null) 'carport': carport,
        if (surfaceArea != null) 'surface_area': surfaceArea,
        if (buildingArea != null) 'building_area': buildingArea,
        if (modelVersion != null) 'model_version': modelVersion,
      };

  factory HistoryRecord.fromJson(Map<String, dynamic> json) {
    return HistoryRecord(
      type: json['type']?.toString() ?? 'prediksi',
      location: json['location']?.toString() ?? '',
      result: (json['result'] as num?)?.toInt() ?? 0,
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      remoteId: json['remote_id']?.toString(),
      bed: (json['bed'] as num?)?.toInt(),
      bath: (json['bath'] as num?)?.toInt(),
      carport: (json['carport'] as num?)?.toInt(),
      surfaceArea: (json['surface_area'] as num?)?.toDouble(),
      buildingArea: (json['building_area'] as num?)?.toDouble(),
      modelVersion: json['model_version']?.toString(),
    );
  }
}