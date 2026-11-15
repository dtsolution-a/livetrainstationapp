import '../utils/name_localizer.dart';
class TrainException {
  final String trainNumber;
  final String trainName;
  final String startDate;
  final String sourceStationCode;
  final String destinationStationCode;
  final String primaryType;
  final String message;

  TrainException({
    required this.trainNumber,
    required this.trainName,
    required this.startDate,
    required this.sourceStationCode,
    required this.destinationStationCode,
    required this.primaryType,
    required this.message,
  });

  factory TrainException.fromJson(Map<String, dynamic> json) {
    return TrainException(
      trainNumber: json['trainNumber']?.toString() ?? '',
      trainName: NameLocalizer.train(json['trainNumber']?.toString() ?? '', json['trainName']?.toString() ?? ''),
      startDate: json['startDate']?.toString() ?? '',
      sourceStationCode: json['sourceStationCode']?.toString() ?? '',
      destinationStationCode: json['destinationStationCode']?.toString() ?? '',
      primaryType: json['primaryType']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
    );
  }
}
