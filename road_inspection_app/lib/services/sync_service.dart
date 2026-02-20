import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'package:workmanager/workmanager.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';

/// 同步服务
/// 管理离线数据的同步
class SyncService {
  final Logger _logger = Logger();
  final Dio _dio = Dio();
  final AppDatabase _database = AppDatabase();
  
  /// 检查网络连接
  Future<bool> checkConnectivity() async {
    final connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult != ConnectivityResult.none;
  }
  
  /// 同步待同步的巡检记录
  Future<SyncResult> syncPendingInspections() async {
    _logger.i('开始同步巡检数据');
    
    final hasNetwork = await checkConnectivity();
    if (!hasNetwork) {
      _logger.w('无网络连接，跳过同步');
      return SyncResult(success: false, message: '无网络连接');
    }
    
    try {
      final db = await _database.database;
      
      // 获取待同步的记录
      final pendingRecords = await db.query(
        'inspections',
        where: 'status = ?',
        whereArgs: [0], // 0 = 待同步
        orderBy: 'created_at ASC',
      );
      
      if (pendingRecords.isEmpty) {
        _logger.i('没有待同步的记录');
        return SyncResult(success: true, message: '没有待同步的记录');
      }
      
      _logger.i('找到 ${pendingRecords.length} 条待同步记录');
      
      int successCount = 0;
      int failCount = 0;
      
      for (final record in pendingRecords) {
        try {
          // TODO: 调用API上传数据
          // final response = await _dio.post(
          //   '${AppConfig.apiBaseUrl}/api/inspections',
          //   data: record,
          // );
          
          // 模拟上传成功
          await Future.delayed(const Duration(milliseconds: 500));
          
          // 更新记录状态为已同步
          await db.update(
            'inspections',
            {
              'status': 1,
              'synced_at': DateTime.now().millisecondsSinceEpoch,
            },
            where: 'id = ?',
            whereArgs: [record['id']],
          );
          
          successCount++;
          _logger.i('同步成功: ${record['id']}');
        } catch (e) {
          failCount++;
          _logger.e('同步失败: ${record['id']}, 错误: $e');
        }
      }
      
      final message = '同步完成: 成功 $successCount 条, 失败 $failCount 条';
      _logger.i(message);
      
      return SyncResult(
        success: failCount == 0,
        message: message,
        successCount: successCount,
        failCount: failCount,
      );
    } catch (e) {
      _logger.e('同步过程出错: $e');
      return SyncResult(success: false, message: '同步失败: $e');
    }
  }
  
  /// 添加到同步队列
  Future<void> addToSyncQueue({
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> data,
  }) async {
    final db = await _database.database;
    
    await db.insert('sync_queue', {
      'entity_type': entityType,
      'entity_id': entityId,
      'operation': operation,
      'data': jsonEncode(data),
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    
    _logger.i('添加到同步队列: $entityType - $entityId');
  }
  
  /// 注册后台同步任务
  Future<void> registerBackgroundSync() async {
    await Workmanager().registerPeriodicTask(
      'sync_inspection_data',
      'sync_inspection_data',
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
    
    _logger.i('后台同步任务已注册');
  }
  
  /// 取消后台同步任务
  Future<void> cancelBackgroundSync() async {
    await Workmanager().cancelByUniqueName('sync_inspection_data');
    _logger.i('后台同步任务已取消');
  }
}

/// 同步结果
class SyncResult {
  final bool success;
  final String message;
  final int? successCount;
  final int? failCount;
  
  SyncResult({
    required this.success,
    required this.message,
    this.successCount,
    this.failCount,
  });
}
