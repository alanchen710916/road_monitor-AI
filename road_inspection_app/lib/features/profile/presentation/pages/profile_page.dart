import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';

/// 个人中心页面
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('个人中心'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // 设置页面
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 用户信息卡片
            _buildUserCard(context),
            
            SizedBox(height: 16.h),
            
            // 统计信息
            _buildStatsSection(),
            
            SizedBox(height: 16.h),
            
            // 功能列表
            _buildFunctionList(context),
            
            SizedBox(height: 32.h),
            
            // 退出登录
            _buildLogoutButton(context),
            
            SizedBox(height: 32.h),
            
            // 版本信息
            Center(
              child: Text(
                '版本 1.0.0',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey,
                ),
              ),
            ),
            SizedBox(height: 16.h),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor,
            Theme.of(context).primaryColor.withOpacity(0.8),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // 头像
            Container(
              width: 80.w,
              height: 80.w,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: Icon(
                Icons.person,
                size: 40.w,
                color: Theme.of(context).primaryColor,
              ),
            ),
            SizedBox(height: 16.h),
            
            // 用户名
            Text(
              '巡检员-张三',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 4.h),
            
            // 部门和角色
            Text(
              '上海市公路事业发展中心 · 巡检员',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            SizedBox(height: 16.h),
            
            // 联系方式
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.phone,
                    size: 16.w,
                    color: Colors.white,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '138****8888',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('本月巡检', '156', Colors.blue),
              _buildDivider(),
              _buildStatItem('累计巡检', '1,234', Colors.green),
              _buildDivider(),
              _buildStatItem('工作天数', '89', Colors.orange),
            ],
          ),
        ),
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

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 40.h,
      color: Colors.grey[200],
    );
  }

  Widget _buildFunctionList(BuildContext context) {
    final functions = [
      {
        'icon': Icons.history,
        'title': '巡检历史',
        'subtitle': '查看所有巡检记录',
      },
      {
        'icon': Icons.offline_pin,
        'title': '离线数据',
        'subtitle': '管理离线缓存数据',
      },
      {
        'icon': Icons.map,
        'title': '离线地图',
        'subtitle': '下载离线地图包',
      },
      {
        'icon': Icons.notifications,
        'title': '消息通知',
        'subtitle': '系统消息和任务提醒',
      },
      {
        'icon': Icons.help_outline,
        'title': '使用帮助',
        'subtitle': '查看操作指南',
      },
      {
        'icon': Icons.feedback_outlined,
        'title': '意见反馈',
        'subtitle': '提交问题和建议',
      },
      {
        'icon': Icons.info_outline,
        'title': '关于我们',
        'subtitle': '版本信息和版权声明',
      },
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: functions.length,
          separatorBuilder: (context, index) => Divider(
            height: 1,
            indent: 56.w,
          ),
          itemBuilder: (context, index) {
            final function = functions[index];
            return ListTile(
              leading: Icon(
                function['icon'] as IconData,
                color: Theme.of(context).primaryColor,
              ),
              title: Text(function['title'] as String),
              subtitle: Text(
                function['subtitle'] as String,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.grey,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // 处理点击
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: SizedBox(
        width: double.infinity,
        height: 48.h,
        child: OutlinedButton(
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) {
                return AlertDialog(
                  title: const Text('确认退出'),
                  content: const Text('确定要退出登录吗？'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('取消'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        context.read<AuthBloc>().add(const AuthLogoutRequested());
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('退出'),
                    ),
                  ],
                );
              },
            );
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.red,
            side: const BorderSide(color: Colors.red),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.r),
            ),
          ),
          child: const Text('退出登录'),
        ),
      ),
    );
  }
}
