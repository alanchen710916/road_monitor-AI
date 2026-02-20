part of 'location_bloc.dart';

/// 定位事件
abstract class LocationEvent extends Equatable {
  const LocationEvent();

  @override
  List<Object?> get props => [];
}

/// 开始定位
class LocationStarted extends LocationEvent {
  const LocationStarted();
}

/// 位置更新
class LocationUpdated extends LocationEvent {
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime? timestamp;

  const LocationUpdated({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.timestamp,
  });

  @override
  List<Object?> get props => [latitude, longitude, accuracy, timestamp];
}

/// 停止定位
class LocationStopped extends LocationEvent {
  const LocationStopped();
}
