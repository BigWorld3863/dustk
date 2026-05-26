class MonitoringStation {
  const MonitoringStation({
    required this.stationCode,
    required this.stationName,
    required this.latitude,
    required this.longitude,
  });

  final String stationCode;
  final String stationName;
  final double latitude;
  final double longitude;
}
