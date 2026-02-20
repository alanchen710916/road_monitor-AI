import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 巡检记录列表页面
class InspectionListPage extends StatefulWidget {
  const InspectionListPage({super.key});

  @override
  State<InspectionListPage> createState() => _InspectionListPageState();
}

class _InspectionListPageState extends State<InspectionListPage> {
  // 筛选选项
  String _selectedFilter = '全部';
  final List<String> _filters = ['全部', '裂缝', '坑洞', '车辙', '其他'];
  
  // 排序选项
  String _selectedSort = '时间';
  final List<String> _sorts = ['时间', '严重程度', '道路'];

  // 模拟数据
  final List<Map<String, dynamic>> _inspections = [
    {
      'id': '1',
      'road': 'G104京福线',
      'stake': 'K12+345',
      'type': '横向裂缝',
      'severity': '中等',
      'time': '2024-01-15 10:30',
      'synced': true,
      'image': null,
    },
    {
      'id': '2',
      'road': 'G104京福线',
      'stake': 'K12+400',
      'type': '坑洞',
      'severity': '严重',
      'time': '2024-01-15 09:15',
      'synced': true,
      'image': null,
    },
    {
      'id': '3',
      'road': 'S202省道',
      'stake': 'K05+200',
      'type': '车辙',
      'severity': '轻微',
      'time': '2024-01-14 16:45',
      'synced': false,
      'image': null,
    },
    {
      'id': '4',
      'road': 'G104京福线',
      'stake': 'K15+800',
      'type': '网状裂缝',
      'severity': '严重',
      'time': '2024-01-14 14:20',
      'synced': true,
      'image': null,
    },
    {
      'id': '5',
      'road': 'X001县道',
      'stake': 'K03+100',
      'type': '松散',
      'severity': '中等',
      'time': '2024-01-13 11:30',
      'synced': false,
      'image': null,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('巡检记录'),
        actions: [
          // 同步按钮
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.sync),
                onPressed: _syncData,
              ),
              // 未同步数量角标
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: EdgeInsets.all(4.w),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '2',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
          // 筛选按钮
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
            itemBuilder: (context) {
              return _filters.map((filter) {
                return PopupMenuItem(
                  value: filter,
                  child: Row(
                    children: [
                      if (_selectedFilter == filter)
                        const Icon(Icons.check, size: 18),
                      SizedBox(width: 8.w),
                      Text(filter),
                    ],
                  ),
                );
              }).toList();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // 统计卡片
          _buildStatsCard(),
          
          // 记录列表
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(16.w),
              itemCount: _inspections.length,
              itemBuilder: (context, index) {
                final inspection = _inspections[index];
                return _buildInspectionCard(inspection);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withOpacity(0.1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('总计', '24', Theme.of(context).primaryColor),
          _buildStatItem('已同步', '18', Colors.green),
          _buildStatItem('待同步', '6', Colors.orange),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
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
    );
  }

  Widget _buildInspectionCard(Map<String, dynamic> inspection) {
    Color severityColor;
    switch (inspection['severity']) {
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
      margin: EdgeInsets.only(bottom: 12.h),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: InkWell(
        onTap: () {
          // 查看详情
        },
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Row(
            children: [
              // 病害图片
              Container(
                width: 80.w,
                height: 80.w,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.image,
                  size: 40.w,
                  color: Colors.grey,
                ),
              ),
              SizedBox(width: 16.w),
              
              // 信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${inspection['road']} ${inspection['stake']}',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: severityColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            inspection['severity'],
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: severityColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      inspection['type'],
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: Colors.grey[600],
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14.w,
                          color: Colors.grey,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          inspection['time'],
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          inspection['synced']
                              ? Icons.check_circle
                              : Icons.sync,
                          size: 16.w,
                          color: inspection['synced']
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // 箭头
              Icon(
                Icons.chevron_right,
                color: Colors.grey,
                size: 24.w,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _syncData() async {
    // 显示同步对话框
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('数据同步'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              SizedBox(height: 16.h),
              const Text('正在同步数据...'),
            ],
          ),
        );
      },
    );

    // 模拟同步
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('同步完成')),
      );
    }
  }
}
