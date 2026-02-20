import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../map/presentation/pages/map_page.dart';
import '../../../camera/presentation/pages/camera_page.dart';
import '../../../inspection/presentation/pages/inspection_list_page.dart';
import '../../../profile/presentation/pages/profile_page.dart';
import '../bloc/home_bloc.dart';

/// 首页
/// 包含底部导航栏，切换各个功能模块
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  
  final List<Widget> _pages = [
    const _HomeContent(),
    const MapPage(),
    const CameraPage(),
    const InspectionListPage(),
    const ProfilePage(),
  ];
  
  final List<String> _titles = [
    '首页',
    '地图',
    '拍照',
    '记录',
    '我的',
  ];
  
  final List<IconData> _icons = [
    Icons.home_outlined,
    Icons.map_outlined,
    Icons.camera_alt_outlined,
    Icons.list_alt_outlined,
    Icons.person_outline,
  ];
  
  final List<IconData> _activeIcons = [
    Icons.home,
    Icons.map,
    Icons.camera_alt,
    Icons.list_alt,
    Icons.person,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Theme.of(context).primaryColor,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12.sp,
        ),
        items: List.generate(
          _titles.length,
          (index) => BottomNavigationBarItem(
            icon: Icon(_icons[index]),
            activeIcon: Icon(_activeIcons[index]),
            label: _titles[index],
          ),
        ),
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.pushNamed(context, '/camera');
              },
              icon: const Icon(Icons.camera_alt),
              label: const Text('快速巡检'),
            )
          : null,
    );
  }
}

/// 首页内容
class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 顶部标题栏
            _buildHeader(),
            
            SizedBox(height: 20.h),
            
            // 当前位置卡片
            _buildLocationCard(context),
            
            SizedBox(height: 20.h),
            
            // 快捷操作
            _buildQuickActions(context),
            
            SizedBox(height: 20.h),
            
            // 今日统计
            _buildTodayStats(),
            
            SizedBox(height: 20.h),
            
            // 最近记录
            _buildRecentRecords(),
          ],
        ),
      ),
    );
  }
  
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '道路养护智能巡检',
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '让道路巡检更智能、更高效',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        // 天气图标
        Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Column(
            children: [
              const Icon(Icons.wb_sunny, color: Colors.orange),
              SizedBox(height: 4.h),
              Text(
                '24°C',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.orange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildLocationCard(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: LinearGradient(
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withOpacity(0.8),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: Colors.white,
                ),
                SizedBox(width: 8.w),
                Text(
                  '当前位置',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () {
                    // 刷新位置
                  },
                  icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
                  label: Text(
                    '刷新',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              'G104国道 K12+345',
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              '上海市浦东新区世纪大道',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                _buildInfoChip('建设年份', '2015年'),
                SizedBox(width: 12.w),
                _buildInfoChip('维护单位', '上海公路中心'),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildInfoChip(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.sp,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '快捷操作',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                context,
                icon: Icons.camera_alt,
                title: '快速巡检',
                subtitle: '拍照识别病害',
                color: Colors.blue,
                onTap: () {
                  Navigator.pushNamed(context, '/camera');
                },
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildActionCard(
                context,
                icon: Icons.map,
                title: '查看地图',
                subtitle: '道路分布一览',
                color: Colors.green,
                onTap: () {
                  // 切换到地图页
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Container(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 28.w,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildTodayStats() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '今日巡检统计',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _buildStatCard('拍照', '12', Colors.blue),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: _buildStatCard('裂缝', '5', Colors.orange),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: _buildStatCard('坑洞', '3', Colors.red),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: _buildStatCard('其他', '4', Colors.purple),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildStatCard(String label, String value, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRecentRecords() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '最近巡检记录',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton(
              onPressed: () {
                // 查看全部
              },
              child: const Text('查看全部'),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        _buildRecordItem(
          road: 'G104 K12+345',
          type: '横向裂缝',
          severity: '中等',
          time: '10:30',
          synced: true,
        ),
        _buildRecordItem(
          road: 'G104 K12+400',
          type: '坑洞',
          severity: '严重',
          time: '09:15',
          synced: true,
        ),
        _buildRecordItem(
          road: 'S202 K05+200',
          type: '车辙',
          severity: '轻微',
          time: '昨天',
          synced: false,
        ),
      ],
    );
  }
  
  Widget _buildRecordItem({
    required String road,
    required String type,
    required String severity,
    required String time,
    required bool synced,
  }) {
    Color severityColor;
    switch (severity) {
      case '轻微':
        severityColor = Colors.green;
        break;
      case '中等':
        severityColor = Colors.orange;
        break;
      case '严重':
        severityColor = Colors.red;
        break;
      default:
        severityColor = Colors.grey;
    }
    
    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      child: ListTile(
        leading: Container(
          width: 48.w,
          height: 48.w,
          decoration: BoxDecoration(
            color: severityColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(
            Icons.image,
            color: severityColor,
          ),
        ),
        title: Text(
          road,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '$type · $severity',
          style: TextStyle(
            fontSize: 12.sp,
            color: Colors.grey,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              time,
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey,
              ),
            ),
            SizedBox(width: 8.w),
            Icon(
              synced ? Icons.check_circle : Icons.sync,
              color: synced ? Colors.green : Colors.orange,
              size: 18.w,
            ),
          ],
        ),
      ),
    );
  }
}
