part of 'home_bloc.dart';

/// 首页状态
abstract class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

/// 初始状态
class HomeInitial extends HomeState {}

/// 加载中
class HomeLoading extends HomeState {}

/// 已加载
class HomeLoaded extends HomeState {
  final int todayInspectionCount;
  final int crackCount;
  final int potholeCount;
  final int otherCount;
  final int pendingSyncCount;

  const HomeLoaded({
    required this.todayInspectionCount,
    required this.crackCount,
    required this.potholeCount,
    required this.otherCount,
    required this.pendingSyncCount,
  });

  @override
  List<Object?> get props => [
        todayInspectionCount,
        crackCount,
        potholeCount,
        otherCount,
        pendingSyncCount,
      ];
}

/// 错误
class HomeError extends HomeState {
  final String message;

  const HomeError({required this.message});

  @override
  List<Object?> get props => [message];
}
