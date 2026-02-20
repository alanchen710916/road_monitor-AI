/// 应用配置类
/// 包含天地图API Key等敏感信息
class AppConfig {
  // 私有构造函数，防止实例化
  AppConfig._();
  
  /// 应用名称
  static const String appName = '道路养护智能巡检';
  
  /// 应用版本
  static const String appVersion = '1.0.0';
  
  /// 天地图API Key
  /// 开发者: alan.chen@avanfresca.com
  static const String tiandituApiKey = 'YOUR_TIANDITU_API_KEY_HERE';
  
  /// 天地图服务地址
  static const String tiandituBaseUrl = 'https://t{s}.tianditu.gov.cn';
  
  /// 服务器API基础地址
  static const String apiBaseUrl = 'https://api.road-inspection.example.com';
  
  /// 是否开启调试模式
  static const bool isDebug = true;
  
  /// 定位更新间隔（米）
  static const double locationUpdateDistance = 5.0;
  
  /// 搜索半径（米）
  static const double searchRadius = 1000.0;
  
  /// 离线地图存储路径
  static const String offlineMapPath = 'offline_maps';
  
  /// 照片存储路径
  static const String photoPath = 'photos';
  
  /// 数据库名称
  static const String databaseName = 'road_inspection.db';
  
  /// 数据库版本
  static const int databaseVersion = 1;
}

/// 环境类型
enum Environment {
  dev,
  test,
  prod,
}

/// 当前环境
const Environment currentEnvironment = Environment.dev;
