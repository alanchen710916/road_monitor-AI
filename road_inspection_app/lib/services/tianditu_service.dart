import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:logger/logger.dart';

import '../config/app_config.dart';

/// 天地图服务
/// 提供天地图瓦片加载、地理编码、逆地理编码等功能
class TiandituService {
  final Logger _logger = Logger();
  final Dio _dio = Dio();
  
  // 天地图服务器列表（用于负载均衡）
  final List<String> _servers = ['0', '1', '2', '3', '4', '5', '6', '7'];
  int _currentServerIndex = 0;
  
  /// 获取下一个服务器编号
  String get _nextServer {
    final server = _servers[_currentServerIndex];
    _currentServerIndex = (_currentServerIndex + 1) % _servers.length;
    return server;
  }
  
  /// 获取天地图矢量底图图层
  TileLayer getVectorLayer() {
    return TileLayer(
      urlTemplate: 
        'https://t{_nextServer}.tianditu.gov.cn/vec_w/wmts?'
        'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
        'LAYER=vec&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&'
        'TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
        'tk=${AppConfig.tiandituApiKey}',
      subdomains: const ['0', '1', '2', '3', '4', '5', '6', '7'],
      userAgentPackageName: 'com.avanfresca.road_inspection',
    );
  }
  
  /// 获取天地图矢量注记图层
  TileLayer getVectorAnnotationLayer() {
    return TileLayer(
      urlTemplate: 
        'https://t{_nextServer}.tianditu.gov.cn/cva_w/wmts?'
        'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
        'LAYER=cva&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&'
        'TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
        'tk=${AppConfig.tiandituApiKey}',
      subdomains: const ['0', '1', '2', '3', '4', '5', '6', '7'],
      userAgentPackageName: 'com.avanfresca.road_inspection',
    );
  }
  
  /// 获取天地图影像底图图层
  TileLayer getImageLayer() {
    return TileLayer(
      urlTemplate: 
        'https://t{_nextServer}.tianditu.gov.cn/img_w/wmts?'
        'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
        'LAYER=img&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&'
        'TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
        'tk=${AppConfig.tiandituApiKey}',
      subdomains: const ['0', '1', '2', '3', '4', '5', '6', '7'],
      userAgentPackageName: 'com.avanfresca.road_inspection',
    );
  }
  
  /// 获取天地图影像注记图层
  TileLayer getImageAnnotationLayer() {
    return TileLayer(
      urlTemplate: 
        'https://t{_nextServer}.tianditu.gov.cn/cia_w/wmts?'
        'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
        'LAYER=cia&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&'
        'TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
        'tk=${AppConfig.tiandituApiKey}',
      subdomains: const ['0', '1', '2', '3', '4', '5', '6', '7'],
      userAgentPackageName: 'com.avanfresca.road_inspection',
    );
  }
  
  /// 获取天地图地形底图图层
  TileLayer getTerrainLayer() {
    return TileLayer(
      urlTemplate: 
        'https://t{_nextServer}.tianditu.gov.cn/ter_w/wmts?'
        'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
        'LAYER=ter&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&'
        'TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
        'tk=${AppConfig.tiandituApiKey}',
      subdomains: const ['0', '1', '2', '3', '4', '5', '6', '7'],
      userAgentPackageName: 'com.avanfresca.road_inspection',
    );
  }
  
  /// 逆地理编码：坐标转地址
  Future<TiandituGeocodeResult?> reverseGeocode(double lat, double lng) async {
    try {
      final url = 'https://api.tianditu.gov.cn/geocoder';
      final response = await _dio.get(
        url,
        queryParameters: {
          'type': 'geocode',
          'postStr': '{"lon":$lng,"lat":$lat,"ver":1}',
          'tk': AppConfig.tiandituApiKey,
        },
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['status'] == '0') {
          final result = data['result'];
          return TiandituGeocodeResult(
            address: result['formatted_address'] ?? '',
            roadName: result['addressComponent']?['road'] ?? '',
            district: result['addressComponent']?['district'] ?? '',
            city: result['addressComponent']?['city'] ?? '',
            province: result['addressComponent']?['province'] ?? '',
          );
        }
      }
      return null;
    } catch (e) {
      _logger.e('逆地理编码失败: $e');
      return null;
    }
  }
  
  /// 地理编码：地址转坐标
  Future<LatLng?> geocodeAddress(String address) async {
    try {
      final url = 'https://api.tianditu.gov.cn/geocoder';
      final response = await _dio.get(
        url,
        queryParameters: {
          'type': 'search',
          'postStr': '{"keyWord":"$address"}',
          'tk': AppConfig.tiandituApiKey,
        },
      );
      
      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['status'] == '0' && data['result'] != null) {
          final result = data['result'];
          if (result is List && result.isNotEmpty) {
            final location = result[0];
            final lat = double.tryParse(location['lat']?.toString() ?? '');
            final lng = double.tryParse(location['lon']?.toString() ?? '');
            if (lat != null && lng != null) {
              return LatLng(lat, lng);
            }
          }
        }
      }
      return null;
    } catch (e) {
      _logger.e('地理编码失败: $e');
      return null;
    }
  }
  
  /// 搜索周边道路
  Future<List<RoadSearchResult>> searchNearbyRoads(
    double lat,
    double lng, {
    double radius = 1000,
  }) async {
    // TODO: 调用天地图搜索API
    // 这里返回模拟数据
    return [
      RoadSearchResult(
        name: 'G104京福线',
        code: 'G104',
        distance: 150,
        location: LatLng(lat, lng),
      ),
      RoadSearchResult(
        name: 'S202省道',
        code: 'S202',
        distance: 350,
        location: LatLng(lat + 0.001, lng + 0.001),
      ),
    ];
  }
  
  /// 计算两点间距离（米）
  double calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371000; // 地球半径（米）
    
    final dLat = _degreesToRadians(point2.latitude - point1.latitude);
    final dLng = _degreesToRadians(point2.longitude - point1.longitude);
    
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(point1.latitude)) *
        cos(_degreesToRadians(point2.latitude)) *
        sin(dLng / 2) * sin(dLng / 2);
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }
  
  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }
}

/// 天地图地理编码结果
class TiandituGeocodeResult {
  final String address;
  final String roadName;
  final String district;
  final String city;
  final String province;
  
  TiandituGeocodeResult({
    required this.address,
    required this.roadName,
    required this.district,
    required this.city,
    required this.province,
  });
}

/// 道路搜索结果
class RoadSearchResult {
  final String name;
  final String code;
  final double distance;
  final LatLng location;
  
  RoadSearchResult({
    required this.name,
    required this.code,
    required this.distance,
    required this.location,
  });
}
