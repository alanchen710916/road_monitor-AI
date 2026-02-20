part of 'auth_bloc.dart';

/// 认证状态
abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// 初始状态
class AuthInitial extends AuthState {}

/// 加载中
class AuthLoading extends AuthState {}

/// 已认证
class AuthAuthenticated extends AuthState {
  final String userId;
  final String username;
  final String token;

  const AuthAuthenticated({
    required this.userId,
    required this.username,
    required this.token,
  });

  @override
  List<Object?> get props => [userId, username, token];
}

/// 未认证
class AuthUnauthenticated extends AuthState {}

/// 错误
class AuthError extends AuthState {
  final String message;

  const AuthError({required this.message});

  @override
  List<Object?> get props => [message];
}
