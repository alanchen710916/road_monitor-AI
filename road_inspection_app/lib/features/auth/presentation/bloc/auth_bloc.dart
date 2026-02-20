import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// 认证Bloc
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(AuthInitial()) {
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthCheckRequested>(_onCheckRequested);
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    
    try {
      // TODO: 调用登录API
      await Future.delayed(const Duration(seconds: 1));
      
      // 模拟登录成功
      emit(AuthAuthenticated(
        userId: 'user_001',
        username: event.username,
        token: 'mock_token',
      ));
    } catch (e) {
      emit(AuthError(message: '登录失败: $e'));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    
    try {
      // TODO: 调用登出API
      await Future.delayed(const Duration(milliseconds: 500));
      emit(AuthInitial());
    } catch (e) {
      emit(AuthError(message: '登出失败: $e'));
    }
  }

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    // TODO: 检查本地存储的token是否有效
    emit(AuthInitial());
  }
}
