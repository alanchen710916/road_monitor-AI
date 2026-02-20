import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

part 'home_event.dart';
part 'home_state.dart';

/// 首页Bloc
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc() : super(HomeInitial()) {
    on<HomeLoadRequested>(_onLoadRequested);
    on<HomeRefreshRequested>(_onRefreshRequested);
  }

  Future<void> _onLoadRequested(
    HomeLoadRequested event,
    Emitter<HomeState> emit,
  ) async {
    emit(HomeLoading());
    
    try {
      // TODO: 加载首页数据
      await Future.delayed(const Duration(milliseconds: 500));
      
      emit(HomeLoaded(
        todayInspectionCount: 12,
        crackCount: 5,
        potholeCount: 3,
        otherCount: 4,
        pendingSyncCount: 2,
      ));
    } catch (e) {
      emit(HomeError(message: '加载失败: $e'));
    }
  }

  Future<void> _onRefreshRequested(
    HomeRefreshRequested event,
    Emitter<HomeState> emit,
  ) async {
    // 刷新数据
    add(const HomeLoadRequested());
  }
}
