part of 'location_bloc.dart';

/// 定位状态
abstract class LocationState extends Equatable {
  const LocationState();

  @override
  List<Object?> get props => [];
}

/// 初始状态
class LocationInitial extends LocationState {}

/// 加载中
class LocationLoading extends LocationState {}

/// 已加载
class LocationLoaded extends LocationState {
  final double latitude;
  final double longitude;
  final double accuracy;
  final DateTime? timestamp;

  const LocationLoaded({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.timestamp,
  });

  @override
  List<Object?> get props => [latitude, longitude, accuracy, timestamp];
}

/// 错误
class LocationError extends LocationState {
  final String message;

  const LocationError({required this.message});

  @override
  List<Object?> get props => [message];
}
