import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart';

import '../../../../services/tianditu_service.dart';
import '../bloc/location_bloc.dart';

/// 地图页面
/// 显示天地图，展示当前位置和周边道路
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final TiandituService _tiandituService = TiandituService();
  
  bool _showSatellite = false;
  LatLng? _currentPosition;
  
  @override
  void initState() {
    super.initState();
    // 初始化位置为上海
    _currentPosition = const LatLng(31.2304, 121.4737);
    
    // 请求定位权限并获取当前位置
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LocationBloc>().add(LocationStarted());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('道路地图'),
        actions: [
          // 切换地图类型
          IconButton(
            icon: Icon(_showSatellite ? Icons.map : Icons.satellite),
            onPressed: () {
              setState(() {
                _showSatellite = !_showSatellite;
              });
            },
            tooltip: _showSatellite ? '切换矢量图' : '切换卫星图',
          ),
          // 定位到当前位置
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: _goToCurrentLocation,
            tooltip: '定位到当前位置',
          ),
        ],
      ),
      body: BlocListener<LocationBloc, LocationState>(
        listener: (context, state) {
          if (state is LocationLoaded) {
            setState(() {
              _currentPosition = LatLng(state.latitude, state.longitude);
            });
            _mapController.move(_currentPosition!, 16);
          }
        },
        child: Stack(
          children: [
            // 地图
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPosition ?? const LatLng(31.2304, 121.4737),
                initialZoom: 14,
                maxZoom: 18,
                minZoom: 4,
              ),
              children: [
                // 底图图层
                if (_showSatellite) ...[
                  _tiandituService.getImageLayer(),
                  _tiandituService.getImageAnnotationLayer(),
                ] else ...[
                  _tiandituService.getVectorLayer(),
                  _tiandituService.getVectorAnnotationLayer(),
                ],
                // 当前位置标记
                if (_currentPosition != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _currentPosition!,
                        width: 40.w,
                        height: 40.w,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor.withOpacity(0.3),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Container(
                              width: 16.w,
                              height: 16.w,
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            // 底部信息卡片
            Positioned(
              left: 16.w,
              right: 16.w,
              bottom: 16.h,
              child: _buildInfoCard(),
            ),
            // 搜索栏
            Positioned(
              left: 16.w,
              right: 16.w,
              top: 16.h,
              child: _buildSearchBar(),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSearchBar() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: '搜索道路名称或桩号',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {},
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16.w,
            vertical: 14.h,
          ),
        ),
        onSubmitted: (value) {
          // 搜索道路
          _searchRoad(value);
        },
      ),
    );
  }
  
  Widget _buildInfoCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Container(
        padding: EdgeInsets.all(16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.location_on,
                    color: Theme.of(context).primaryColor,
                    size: 24.w,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'G104京福线',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'K12+345 右侧',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    // 查看详情
                  },
                  icon: const Icon(Icons.info_outline, size: 18),
                  label: const Text('详情'),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: 24.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoItem('建设年份', '2015'),
                _buildInfoItem('维护单位', '上海公路中心'),
                _buildInfoItem('路面类型', '沥青混凝土'),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildInfoItem(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            color: Colors.grey,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
  
  void _goToCurrentLocation() {
    if (_currentPosition != null) {
      _mapController.move(_currentPosition!, 16);
    } else {
      context.read<LocationBloc>().add(LocationStarted());
    }
  }
  
  void _searchRoad(String query) async {
    // TODO: 调用天地图搜索API
    // 这里可以搜索道路名称或桩号
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('搜索: $query')),
    );
  }
}
