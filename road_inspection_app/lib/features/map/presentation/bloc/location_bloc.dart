import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../../../services/location_service.dart';

part 'location_event.dart';
part 'location_state.dart';

/// 定位Bloc
class LocationBloc extends Bloc<LocationEvent, LocationState> {
  final LocationService _locationService;
  StreamSubscription? _locationSubscription;

  LocationBloc({required LocationService locationService})
      : _locationService = locationService,
        super(LocationInitial()) {
    on<LocationStarted>(_onStarted);
    on<LocationUpdated>(_onUpdated);
    on<LocationStopped>(_onStopped);
  }

  Future<void> _onStarted(
    LocationStarted event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationLoading());
    
    final hasPermission = await _locationService.checkPermission();
    if (!hasPermission) {
      emit(LocationError(message: '请开启定位权限'));
      return;
    }
    
    // 获取当前位置
    final position = await _locationService.getCurrentPosition();
    if (position != null) {
      emit(LocationLoaded(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
      ));
    }
    
    // 开始监听位置变化
    _locationSubscription?.cancel();
    _locationSubscription = _locationService
        .getPositionStream()
        .listen((position) {
      add(LocationUpdated(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
      ));
    });
  }

  Future<void> _onUpdated(
    LocationUpdated event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationLoaded(
      latitude: event.latitude,
      longitude: event.longitude,
      accuracy: event.accuracy,
      timestamp: event.timestamp,
    ));
  }

  Future<void> _onStopped(
    LocationStopped event,
    Emitter<LocationState> emit,
  ) async {
    await _locationSubscription?.cancel();
    _locationSubscription = null;
  }

  @override
  Future<void> close() {
    _locationSubscription?.cancel();
    return super.close();
  }
}
