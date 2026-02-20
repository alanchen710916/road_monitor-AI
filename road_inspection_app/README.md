# 道路养护智能巡检APP

基于Flutter开发的跨平台道路养护巡检应用，支持iOS和Android。

## 功能特性

- **实时定位**：获取当前位置，自动计算道路桩号
- **天地图集成**：使用天地图API显示道路地图
- **病害拍照**：拍照并自动添加水印（道路信息、坐标、时间）
- **AI病害分析**：识别裂缝、坑洞、车辙等病害类型
- **离线支持**：支持离线巡检，有网络时自动同步
- **数据管理**：巡检记录管理、同步、导出

## 技术栈

- **跨平台框架**: Flutter 3.x
- **状态管理**: flutter_bloc
- **地图**: flutter_map + 天地图瓦片
- **定位**: geolocator
- **相机**: camera
- **本地存储**: sqflite + hive
- **网络请求**: dio

## 环境要求

- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Android SDK >= 21
- iOS >= 12.0

## 快速开始

### 1. 克隆项目

```bash
cd road_inspection_app
```

### 2. 配置天地图API Key

编辑 `lib/config/app_config.dart`，将你的天地图API Key填入：

```dart
static const String tiandituApiKey = 'YOUR_TIANDITU_API_KEY_HERE';
```

### 3. 安装依赖

```bash
flutter pub get
```

### 4. 运行项目

**Android:**
```bash
flutter run
```

**iOS:**
```bash
cd ios
pod install
cd ..
flutter run
```

## 项目结构

```
lib/
├── config/              # 配置文件
│   └── app_config.dart  # 应用配置（API Key等）
├── core/                # 核心代码
│   ├── constants/       # 常量定义
│   ├── errors/          # 错误处理
│   └── utils/           # 工具类
├── features/            # 功能模块
│   ├── auth/            # 认证模块
│   ├── home/            # 首页模块
│   ├── map/             # 地图模块
│   ├── camera/          # 相机模块
│   ├── inspection/      # 巡检记录模块
│   └── profile/         # 个人中心模块
├── services/            # 服务层
│   ├── location_service.dart    # 定位服务
│   ├── tianditu_service.dart    # 天地图服务
│   ├── camera_service.dart      # 相机服务
│   └── sync_service.dart        # 同步服务
├── database/            # 数据库
│   ├── app_database.dart        # 数据库管理
│   ├── dao/             # 数据访问对象
│   └── entities/        # 实体类
├── widgets/             # 公共组件
└── main.dart            # 应用入口
```

## 主要功能说明

### 1. 定位与桩号换算

应用使用GPS获取当前位置，并根据道路数据计算桩号（如 K12+345）。

```dart
// 获取当前位置
final position = await locationService.getCurrentPosition();

// 计算桩号
final stake = locationService.calculateStakeNumber(
  currentLat: position.latitude,
  currentLng: position.longitude,
  startLat: roadStartLat,
  startLng: roadStartLng,
);
// 结果: K12+345
```

### 2. 天地图集成

使用天地图瓦片服务显示地图：

```dart
// 矢量底图
TileLayer getVectorLayer() {
  return TileLayer(
    urlTemplate: 'https://t{s}.tianditu.gov.cn/vec_w/wmts?tk=YOUR_API_KEY',
    subdomains: const ['0', '1', '2', '3', '4', '5', '6', '7'],
  );
}
```

### 3. 病害拍照

拍照后自动添加水印：

```dart
final watermarkedPhoto = await cameraService.addWatermark(
  imageFile: photoFile,
  roadCode: 'G104',
  stake: 'K12+345',
  timestamp: DateTime.now(),
  latitude: 31.2304,
  longitude: 121.4737,
);
```

### 4. AI病害分析

模拟AI分析病害类型和严重程度：

```dart
// 分析结果
AnalysisResult(
  diseaseType: '横向裂缝',
  confidence: 0.952,
  length: 2.3,
  width: 0.005,
  severity: '中等',
  causes: ['温度应力', '基层反射裂缝'],
  treatment: TreatmentSuggestion(...),
);
```

## 权限配置

### Android

在 `AndroidManifest.xml` 中已配置以下权限：

- `INTERNET` - 网络访问
- `ACCESS_FINE_LOCATION` - 精确定位
- `ACCESS_COARSE_LOCATION` - 粗略定位
- `CAMERA` - 相机
- `READ_EXTERNAL_STORAGE` - 读取存储
- `WRITE_EXTERNAL_STORAGE` - 写入存储

### iOS

在 `Info.plist` 中已配置权限说明：

- `NSLocationWhenInUseUsageDescription` - 定位权限
- `NSCameraUsageDescription` - 相机权限
- `NSPhotoLibraryUsageDescription` - 相册权限

## 打包发布

### Android

```bash
# 生成发布版APK
flutter build apk --release

# 生成App Bundle
flutter build appbundle --release
```

### iOS

```bash
# 生成发布版
flutter build ios --release

# 然后使用Xcode归档并上传
```

## 注意事项

1. **天地图API Key**: 必须配置有效的天地图API Key才能正常显示地图
2. **定位权限**: 首次使用需要用户授权定位权限
3. **相机权限**: 首次拍照需要用户授权相机权限
4. **网络连接**: 地图和AI分析需要网络连接

## 开发者信息

- **开发者**: alan.chen@avanfresca.com
- **手机号**: 13601974715

## 许可证

MIT License
