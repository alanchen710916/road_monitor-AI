import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:workmanager/workmanager.dart';

import 'config/app_config.dart';
import 'core/constants/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/map/presentation/bloc/location_bloc.dart';
import 'services/location_service.dart';
import 'services/sync_service.dart';

/// 后台任务回调
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case 'sync_inspection_data':
        final syncService = SyncService();
        await syncService.syncPendingInspections();
        break;
    }
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 初始化Hive
  await Hive.initFlutter();
  
  // 注册Hive适配器
  _registerHiveAdapters();
  
  // 初始化后台任务
  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: AppConfig.isDebug,
  );
  
  // 设置系统UI样式
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  
  // 设置屏幕方向
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  runApp(const RoadInspectionApp());
}

void _registerHiveAdapters() {
  // 注册Hive适配器
  // Hive.registerAdapter(InspectionAdapter());
  // Hive.registerAdapter(RoadAdapter());
  // Hive.registerAdapter(DiseaseAdapter());
}

class RoadInspectionApp extends StatelessWidget {
  const RoadInspectionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) => AuthBloc(),
            ),
            BlocProvider(
              create: (context) => LocationBloc(
                locationService: LocationService(),
              ),
            ),
          ],
          child: MaterialApp(
            title: AppConfig.appName,
            debugShowCheckedModeBanner: AppConfig.isDebug,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.light,
            home: const LoginPage(),
            routes: {
              '/login': (context) => const LoginPage(),
              '/home': (context) => const HomePage(),
            },
          ),
        );
      },
    );
  }
}
