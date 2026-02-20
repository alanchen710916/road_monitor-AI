import 'dart:async';
import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:logger/logger.dart';

import '../config/app_config.dart';

/// 定位服务
/// 提供GPS定位、地理编码、桩号换算等功能
class LocationService {
  final Logger _logger = Logger();
  
  // 定位设置
  static const LocationSettings _locationSettings = LocationSettings(
    accuracy: LocationAccuracy.bestForNavigation,
    distanceFilter: 5, // 每移动5米更新一次
  );
  
  /// 检查并请求定位权限
  Future<bool> checkPermission() async {
    bool serviceEnabled;
    LocationPermission permission;
    
    // 检查定位服务是否启用
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _logger.w('定位服务未启用');
      return false;
    }
    
    // 检查定位权限
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _logger.w('定位权限被拒绝');
        return false;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      _logger.w('定位权限被永久拒绝');
      return false;
    }
    
    return true;
  }
  
  /// 获取当前位置
  Future<Position?> getCurrentPosition() async {
    final hasPermission = await checkPermission();
    if (!hasPermission) {
      return null;
    }
    
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );
      _logger.i('获取当前位置: ${position.latitude}, ${position.longitude}');
      return position;
    } catch (e) {
      _logger.e('获取当前位置失败: $e');
      return null;
    }
  }
  
  /// 持续监听位置变化
  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(locationSettings: _locationSettings);
  }
  
  /// 地理编码：地址转坐标
  Future<Location?> geocodeAddress(String address) async {
    try {
      final locations = await locationFromAddress(address);
      return locations.isNotEmpty ? locations.first : null;
    } catch (e) {
      _logger.e('地理编码失败: $e');
      return null;
    }
  }
  
  /// 逆地理编码：坐标转地址
  Future<Placemark?> reverseGeocode(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      return placemarks.isNotEmpty ? placemarks.first : null;
    } catch (e) {
      _logger.e('逆地理编码失败: $e');
      return null;
    }
  }
  
  /// 计算两点间距离（米）
  double calculateDistance(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng);
  }
  
  /// 计算桩号
  /// 
  /// 原理：根据当前位置与道路起点的距离计算桩号
  /// 桩号格式: K{公里}+{米}
  /// 例如: K12+345 表示距离起点12公里345米的位置
  String calculateStakeNumber({
    required double currentLat,
    required double currentLng,
    required double startLat,
    required double startLng,
  }) {
    // 计算当前位置与道路起点的距离（米）
    final distance = calculateDistance(
      startLat,
      startLng,
      currentLat,
      currentLng,
    );
    
    // 转换为桩号格式
    final kilometers = (distance / 1000).floor();
    final meters = (distance % 1000).round();
    
    return 'K${kilometers.toString().padLeft(2, '0')}+${meters.toString().padLeft(3, '0')}';
  }
  
  /// 根据桩号计算坐标（反向计算）
  Map<String, double> calculatePositionFromStake({
    required String stake,
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    // 解析桩号
    final regex = RegExp(r'K(\d+)\+(\d+)');
    final match = regex.firstMatch(stake);
    
    if (match == null) {
      throw Exception('桩号格式错误');
    }
    
    final kilometers = int.parse(match.group(1)!);
    final meters = int.parse(match.group(2)!);
    final totalDistance = kilometers * 1000 + meters;
    
    // 计算道路总长度
    final roadLength = calculateDistance(startLat, startLng, endLat, endLng);
    
    // 计算比例
    final ratio = totalDistance / roadLength;
    
    // 线性插值计算坐标
    final lat = startLat + (endLat - startLat) * ratio;
    final lng = startLng + (endLng - startLng) * ratio;
    
    return {'latitude': lat, 'longitude': lng};
  }
  
  /// 查找最近的道路
  /// 
  /// 使用简化的最近邻算法
  Future<RoadInfo?> findNearestRoad(double lat, double lng) async {
    // TODO: 调用天地图API或本地数据库查询最近道路
    // 这里返回模拟数据
    return RoadInfo(
      id: 'road_001',
      name: 'G104京福线',
      code: 'G104',
      type: 'national',
      stake: calculateStakeNumber(
        currentLat: lat,
        currentLng: lng,
        startLat: 31.2304,
        startLng: 121.4737,
      ),
      buildYear: 2015,
      maintainUnit: '上海市公路事业发展中心',
      asphaltType: 'SBS改性沥青',
      gradation: 'AC-13C',
      latitude: lat,
      longitude: lng,
    );
  }
}

/// 道路信息模型
class RoadInfo {
  final String id;
  final String name;
  final String code;
  final String type;
  final String stake;
  final int? buildYear;
  final String? maintainUnit;
  final String? asphaltType;
  final String? gradation;
  final double latitude;
  final double longitude;
  
  RoadInfo({
    required this.id,
    required this.name,
    required this.code,
    required this.type,
    required this.stake,
    this.buildYear,
    this.maintainUnit,
    this.asphaltType,
    this.gradation,
    required this.latitude,
    required this.longitude,
  });
  
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'code': code,
    'type': type,
    'stake': stake,
    'buildYear': buildYear,
    'maintainUnit': maintainUnit,
    'asphaltType': asphaltType,
    'gradation': gradation,
    'latitude': latitude,
    'longitude': longitude,
  };
  
  factory RoadInfo.fromJson(Map<String, dynamic> json) => RoadInfo(
    id: json['id'],
    name: json['name'],
    code: json['code'],
    type: json['type'],
    stake: json['stake'],
    buildYear: json['buildYear'],
    maintainUnit: json['maintainUnit'],
    asphaltType: json['asphaltType'],
    gradation: json['gradation'],
    latitude: json['latitude'],
    longitude: json['longitude'],
  );
}
