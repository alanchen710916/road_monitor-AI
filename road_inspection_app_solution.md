
# 道路养护智能巡检APP移动端实现方案

## 目录
1. [技术选型建议](#1-技术选型建议)
2. [APP界面原型设计](#2-app界面原型设计)
3. [核心功能模块代码结构](#3-核心功能模块代码结构)
4. [天地图集成方案](#4-天地图集成方案)
5. [相机功能实现方案](#5-相机功能实现方案)
6. [GPS定位与地理编码](#6-gps定位与地理编码)
7. [离线数据存储方案](#7-离线数据存储方案)
8. [关键代码示例](#8-关键代码示例)

---

## 1. 技术选型建议

### 1.1 方案对比分析

| 维度 | React Native | Flutter | 原生开发(iOS+Android) |
|------|-------------|---------|---------------------|
| **开发效率** | ⭐⭐⭐⭐ 高 | ⭐⭐⭐⭐⭐ 极高 | ⭐⭐ 较低 |
| **性能表现** | ⭐⭐⭐ 中等 | ⭐⭐⭐⭐ 接近原生 | ⭐⭐⭐⭐⭐ 最优 |
| **地图集成** | ⭐⭐⭐ 需桥接 | ⭐⭐⭐⭐ 插件丰富 | ⭐⭐⭐⭐⭐ 原生支持 |
| **相机调用** | ⭐⭐⭐ 需桥接 | ⭐⭐⭐⭐ 插件完善 | ⭐⭐⭐⭐⭐ 原生支持 |
| **离线存储** | ⭐⭐⭐⭐ 成熟方案 | ⭐⭐⭐⭐⭐ 优秀 | ⭐⭐⭐⭐⭐ 原生支持 |
| **维护成本** | ⭐⭐⭐⭐ 较低 | ⭐⭐⭐⭐ 较低 | ⭐⭐ 较高 |
| **团队要求** | ⭐⭐⭐⭐ JS团队 | ⭐⭐⭐⭐ Dart学习成本低 | ⭐⭐ 需双端团队 |
| **社区生态** | ⭐⭐⭐⭐⭐ 成熟 | ⭐⭐⭐⭐ 快速增长 | ⭐⭐⭐⭐⭐ 完善 |

### 1.2 推荐方案：Flutter

**推荐理由：**

1. **地图集成优势**：Flutter拥有 `flutter_tianditu` 等成熟插件，天地图集成更便捷
2. **相机功能**：`camera` 插件提供统一的相机API，跨平台一致性高
3. **定位服务**：`geolocator` 插件支持高精度定位，且支持后台定位
4. **离线存储**：`sqflite` + `hive` 组合提供强大的本地数据管理能力
5. **UI一致性**：Flutter的自绘引擎确保双端UI完全一致
6. **热重载**：开发效率高，调试便捷
7. **单一代码库**：减少维护成本，适合中小型团队

### 1.3 技术栈选型

```
┌─────────────────────────────────────────────────────────────┐
│                    技术栈架构图                              │
├─────────────────────────────────────────────────────────────┤
│  表现层 (UI Layer)                                          │
│  ├── Flutter Widget (Material Design 3)                     │
│  ├── flutter_bloc (状态管理)                                 │
│  └── flutter_screenutil (屏幕适配)                          │
├─────────────────────────────────────────────────────────────┤
│  业务逻辑层 (Domain Layer)                                  │
│  ├── Use Cases (用例层)                                     │
│  ├── Repository Interfaces                                  │
│  └── Entity Models                                          │
├─────────────────────────────────────────────────────────────┤
│  数据层 (Data Layer)                                        │
│  ├── Remote: Dio + Retrofit (API调用)                       │
│  ├── Local: sqflite + hive (离线存储)                       │
│  └── Sync: connectivity_plus + workmanager                  │
├─────────────────────────────────────────────────────────────┤
│  设备功能层 (Device Layer)                                  │
│  ├── 定位: geolocator                                       │
│  ├── 相机: camera + image_picker                            │
│  ├── 地图: flutter_tianditu                                 │
│  └── 传感器: sensors_plus                                   │
└─────────────────────────────────────────────────────────────┘
```

### 1.4 核心依赖包

```yaml
# pubspec.yaml 核心依赖
dependencies:
  flutter:
    sdk: flutter

  # 状态管理
  flutter_bloc: ^8.1.3
  equatable: ^2.0.5

  # 网络请求
  dio: ^5.4.0
  retrofit: ^4.0.3

  # 定位服务
  geolocator: ^10.1.0
  geocoding: ^2.1.1

  # 相机与图片
  camera: ^0.10.5+5
  image_picker: ^1.0.7
  image: ^4.1.3

  # 地图
  flutter_tianditu: ^2.0.0

  # 本地存储
  sqflite: ^2.3.0
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  path_provider: ^2.1.1

  # 网络状态
  connectivity_plus: ^5.0.2

  # 后台任务
  workmanager: ^0.5.2

  # 工具类
  permission_handler: ^11.1.0
  intl: ^0.19.0
  logger: ^2.0.2
  uuid: ^4.2.2
```

---

## 2. APP界面原型设计

### 2.1 整体架构图

```
┌─────────────────────────────────────────────────────────────┐
│  底部导航栏 (BottomNavigationBar)                            │
│  ┌─────────┬─────────┬─────────┬─────────┬─────────┐       │
│  │  首页   │  地图   │  拍照   │  记录   │  我的   │       │
│  │  🏠    │  🗺️    │  📷    │  📋    │  👤    │       │
│  └─────────┴─────────┴─────────┴─────────┴─────────┘       │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 首页 (HomePage)

```
┌─────────────────────────────────────────┐
│  状态栏                                 │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  道路养护智能巡检系统            │   │
│  │  🌤️ 晴  24°C  2024-01-15       │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📍 当前位置                    │   │
│  │  G104国道 K1234+567            │   │
│  │  北京市朝阳区建国路             │   │
│  │  [刷新位置]                     │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌────────────┐  ┌────────────┐        │
│  │   📷 拍照   │  │  🗺️ 查看地图│        │
│  │  快速巡检   │  │  道路分布   │        │
│  └────────────┘  └────────────┘        │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📊 今日巡检统计                │   │
│  │  ┌────┐ ┌────┐ ┌────┐ ┌────┐  │   │
│  │  │ 12 │ │ 5  │ │ 3  │ │ 8  │  │   │
│  │  │拍照│ │裂缝│ │坑洞│ │其他│  │   │
│  │  └────┘ └────┘ └────┘ └────┘  │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  🔔 最近巡检记录                │   │
│  │  • G104 K1234+567 裂缝 10:30   │   │
│  │  • G104 K1235+100 坑洞 09:15   │   │
│  │  • S202 K045+200 车辙  昨天    │   │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
```

**功能说明：**
- 顶部显示当前天气和日期
- 实时显示当前道路位置（线路编码+桩号）
- 快捷操作入口：拍照、地图
- 今日巡检统计数据
- 最近巡检记录列表

### 2.3 地图页 (MapPage)

```
┌─────────────────────────────────────────┐
│  状态栏                                 │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  🔍 搜索道路或输入桩号...        │   │
│  │  [搜索图标]                     │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│                                         │
│  ┌─────────────────────────────────┐   │
│  │                                 │   │
│  │                                 │   │
│  │      [天地图显示区域]            │   │
│  │                                 │   │
│  │         📍 当前位置             │   │
│  │                                 │   │
│  │    ─── 道路线路 ───             │   │
│  │                                 │   │
│  │         🔴 病害点               │   │
│  │                                 │   │
│  └─────────────────────────────────┘   │
│                                         │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📍 G104国道 K1234+567          │   │
│  │  建设时间: 2018年               │   │
│  │  维护单位: XX养护公司           │   │
│  │  路面类型: 沥青混凝土           │   │
│  │  [查看详情] [开始巡检]          │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  [定位] [图层] [测距] [刷新]           │
└─────────────────────────────────────────┘
```

**功能说明：**
- 天地图底图显示
- 当前位置标记（蓝色圆点）
- 道路线路图层（不同颜色表示不同等级道路）
- 病害点标记（红色图标，点击显示详情）
- 底部信息卡片显示选中道路信息
- 地图控制按钮：定位、图层切换、测距、刷新

### 2.4 拍照页 (CameraPage)

```
┌─────────────────────────────────────────┐
│  状态栏                                 │
├─────────────────────────────────────────┤
│  道路病害拍照                            │
│  [返回]              [切换摄像头]       │
├─────────────────────────────────────────┤
│                                         │
│  ┌─────────────────────────────────┐   │
│  │                                 │   │
│  │                                 │   │
│  │      [相机预览区域]              │   │
│  │                                 │   │
│  │    ┌─────────────────────┐     │   │
│  │    │  📍 G104 K1234+567  │     │   │
│  │    │  2024-01-15 10:30   │     │   │
│  │    └─────────────────────┘     │   │
│  │                                 │   │
│  └─────────────────────────────────┘   │
│                                         │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  病害类型: [裂缝 ▼]             │   │
│  │  严重程度: [轻度 ▼]             │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│        ┌─────────┐                      │
│        │   📷    │     [相册] [设置]    │
│        │  拍照   │                      │
│        └─────────┘                      │
└─────────────────────────────────────────┘
```

**功能说明：**
- 全屏相机预览
- 实时叠加位置和时间水印
- 病害类型选择（裂缝、坑洞、车辙、松散、老化等）
- 严重程度选择（轻度、中度、重度）
- 拍照按钮（大圆形）
- 相册入口和相机设置

### 2.5 病害分析页 (AnalysisPage)

```
┌─────────────────────────────────────────┐
│  状态栏                                 │
├─────────────────────────────────────────┤
│  [返回]  病害智能分析        [保存]     │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │                                 │   │
│  │      [拍摄的道路照片]            │   │
│  │      (带AI标记框)               │   │
│  │                                 │   │
│  │    ┌───┐                       │   │
│  │    │裂缝│ ← AI识别区域         │   │
│  │    └───┘                       │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  🤖 AI分析结果                  │   │
│  │  ─────────────────────────────  │   │
│  │  病害类型: 横向裂缝              │   │
│  │  置信度: 95.2%                  │   │
│  │  裂缝长度: 2.3米                │   │
│  │  裂缝宽度: 5-8mm                │   │
│  │  可能原因: 温度收缩、基层反射    │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📋 治理建议                    │   │
│  │  ─────────────────────────────  │   │
│  │  推荐方案: 灌缝处理              │   │
│  │  材料建议: 改性沥青灌缝胶        │   │
│  │  预计费用: ¥150/延米            │   │
│  │  紧急程度: 一般（建议30天内处理）│   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📊 历史对比                    │   │
│  │  该位置3个月前有类似裂缝记录     │   │
│  │  [查看历史记录]                 │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  [重新拍照]  [人工修正]  [提交报告]     │
└─────────────────────────────────────────┘
```

**功能说明：**
- 显示拍摄的照片和AI识别结果
- AI分析病害类型、尺寸、原因
- 提供治理建议和费用估算
- 历史病害对比
- 支持人工修正AI结果
- 提交巡检报告

### 2.6 历史记录页 (HistoryPage)

```
┌─────────────────────────────────────────┐
│  状态栏                                 │
├─────────────────────────────────────────┤
│  巡检历史记录                            │
│  [筛选 ▼] [搜索]          [导出]       │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📅 2024年1月15日               │   │
│  │  ─────────────────────────────  │   │
│  │  ┌────┐                        │   │
│  │  │ 📷 │ G104 K1234+567         │   │
│  │  │    │ 横向裂缝 | 已同步 ✓    │   │
│  │  └────┘ 10:30                  │   │
│  │  ─────────────────────────────  │   │
│  │  ┌────┐                        │   │
│  │  │ 📷 │ G104 K1235+100         │   │
│  │  │    │ 坑洞 | 待同步 ⏳       │   │
│  │  └────┘ 09:15                  │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📅 2024年1月14日               │   │
│  │  ─────────────────────────────  │   │
│  │  ┌────┐                        │   │
│  │  │ 📷 │ S202 K045+200          │   │
│  │  │    │ 车辙 | 已同步 ✓        │   │
│  │  └────┘ 16:45                  │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  [加载更多...]                          │
└─────────────────────────────────────────┘
```

**功能说明：**
- 按日期分组的巡检记录列表
- 显示照片缩略图、位置、病害类型
- 同步状态标识（已同步/待同步）
- 筛选和搜索功能
- 导出报告功能

### 2.7 我的页面 (ProfilePage)

```
┌─────────────────────────────────────────┐
│  状态栏                                 │
├─────────────────────────────────────────┤
│  个人中心                                │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  ┌────┐                        │   │
│  │  │ 👤 │  张三                  │   │
│  │  │    │  养护工程师            │   │
│  │  └────┘  XX养护公司            │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📊 本月统计                    │   │
│  │  ┌────┐ ┌────┐ ┌────┐          │   │
│  │  │ 45 │ │ 38 │ │ 7  │          │   │
│  │  │巡检│ │同步│ │待同步│         │   │
│  │  └────┘ └────┘ └────┘          │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  ⚙️ 设置                        │   │
│  │  ─────────────────────────────  │   │
│  │  📡 离线地图下载                │   │
│  │  💾 数据同步设置                │   │
│  │  🔔 消息通知                    │   │
│  │  🗺️ 地图设置                    │   │
│  │  📷 相机设置                    │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  ┌─────────────────────────────────┐   │
│  │  📋 其他                        │   │
│  │  ─────────────────────────────  │   │
│  │  ❓ 帮助与反馈                  │   │
│  │  📖 使用指南                    │   │
│  │  ℹ️ 关于我们                    │   │
│  └─────────────────────────────────┘   │
├─────────────────────────────────────────┤
│  [退出登录]                             │
└─────────────────────────────────────────┘
```

---

## 3. 核心功能模块代码结构

### 3.1 项目目录结构

```
lib/
├── main.dart                      # 应用入口
├── app.dart                       # 应用配置
├── config/                        # 配置文件
│   ├── app_config.dart            # 应用配置
│   ├── api_config.dart            # API配置
│   └── theme_config.dart          # 主题配置
│
├── core/                          # 核心功能
│   ├── constants/                 # 常量定义
│   │   ├── app_constants.dart
│   │   └── api_constants.dart
│   ├── errors/                    # 错误处理
│   │   ├── exceptions.dart
│   │   └── failures.dart
│   ├── usecases/                  # 用例基类
│   │   └── usecase.dart
│   └── utils/                     # 工具类
│       ├── location_utils.dart
│       ├── image_utils.dart
│       └── date_utils.dart
│
├── features/                      # 功能模块
│   ├── auth/                      # 认证模块
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   ├── home/                      # 首页模块
│   │   ├── data/
│   │   ├── domain/
│   │   └── presentation/
│   │
│   ├── map/                       # 地图模块
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   ├── tianditu_local_datasource.dart
│   │   │   │   └── tianditu_remote_datasource.dart
│   │   │   ├── models/
│   │   │   │   ├── road_model.dart
│   │   │   │   └── marker_model.dart
│   │   │   └── repositories/
│   │   │       └── map_repository_impl.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   ├── road_entity.dart
│   │   │   │   └── marker_entity.dart
│   │   │   ├── repositories/
│   │   │   │   └── map_repository.dart
│   │   │   └── usecases/
│   │   │       ├── get_current_road.dart
│   │   │       ├── get_nearby_roads.dart
│   │   │       └── search_road_by_stake.dart
│   │   └── presentation/
│   │       ├── bloc/
│   │       │   ├── map_bloc.dart
│   │       │   ├── map_event.dart
│   │       │   └── map_state.dart
│   │       ├── pages/
│   │       │   └── map_page.dart
│   │       └── widgets/
│   │           ├── tianditu_map.dart
│   │           ├── road_info_card.dart
│   │           └── marker_layer.dart
│   │
│   ├── camera/                    # 相机模块
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   └── camera_local_datasource.dart
│   │   │   ├── models/
│   │   │   │   └── photo_model.dart
│   │   │   └── repositories/
│   │   │       └── camera_repository_impl.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   └── photo_entity.dart
│   │   │   ├── repositories/
│   │   │   │   └── camera_repository.dart
│   │   │   └── usecases/
│   │   │       ├── capture_photo.dart
│   │   │       └── add_watermark.dart
│   │   └── presentation/
│   │       ├── bloc/
│   │       ├── pages/
│   │       │   └── camera_page.dart
│   │       └── widgets/
│   │           ├── camera_preview.dart
│   │           ├── capture_button.dart
│   │           └── watermark_overlay.dart
│   │
│   ├── inspection/                # 巡检模块
│   │   ├── data/
│   │   │   ├── datasources/
│   │   │   │   ├── inspection_local_datasource.dart
│   │   │   │   └── inspection_remote_datasource.dart
│   │   │   ├── models/
│   │   │   │   ├── inspection_model.dart
│   │   │   │   ├── disease_model.dart
│   │   │   │   └── analysis_result_model.dart
│   │   │   └── repositories/
│   │   │       └── inspection_repository_impl.dart
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   │   ├── inspection_entity.dart
│   │   │   │   ├── disease_entity.dart
│   │   │   │   └── analysis_result_entity.dart
│   │   │   ├── repositories/
│   │   │   │   └── inspection_repository.dart
│   │   │   └── usecases/
│   │   │       ├── create_inspection.dart
│   │   │       ├── analyze_disease.dart
│   │   │       ├── get_inspection_history.dart
│   │   │       └── sync_inspections.dart
│   │   └── presentation/
│   │       ├── bloc/
│   │       ├── pages/
│   │       │   ├── inspection_list_page.dart
│   │       │   ├── inspection_detail_page.dart
│   │       │   └── analysis_page.dart
│   │       └── widgets/
│   │
│   └── sync/                      # 数据同步模块
│       ├── data/
│       ├── domain/
│       └── presentation/
│
├── services/                      # 服务层
│   ├── location_service.dart      # 定位服务
│   ├── camera_service.dart        # 相机服务
│   ├── storage_service.dart       # 存储服务
│   ├── sync_service.dart          # 同步服务
│   └── ai_analysis_service.dart   # AI分析服务
│
├── database/                      # 数据库
│   ├── app_database.dart          # 数据库配置
│   ├── dao/                       # 数据访问对象
│   │   ├── inspection_dao.dart
│   │   ├── road_dao.dart
│   │   └── photo_dao.dart
│   └── entities/                  # 数据库实体
│       ├── inspection_entity.dart
│       ├── road_entity.dart
│       └── photo_entity.dart
│
└── widgets/                       # 公共组件
    ├── common_button.dart
    ├── loading_indicator.dart
    ├── error_widget.dart
    └── empty_state.dart
```

### 3.2 架构模式：Clean Architecture + BLoC

```
┌─────────────────────────────────────────────────────────────┐
│                    Clean Architecture                        │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│   ┌─────────────────────────────────────────────────────┐   │
│   │              Presentation Layer                      │   │
│   │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│   │  │    Page     │  │   Widget    │  │    BLoC     │  │   │
│   │  │             │  │             │  │             │  │   │
│   │  └──────┬──────┘  └─────────────┘  └──────┬──────┘  │   │
│   │         │                                  │         │   │
│   │         └──────────────────────────────────┘         │   │
│   │                         │                            │   │
│   └─────────────────────────┼────────────────────────────┘   │
│                             │                                │
│                             ▼                                │
│   ┌─────────────────────────────────────────────────────┐   │
│   │                Domain Layer                          │   │
│   │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│   │  │   Entity    │  │  UseCase    │  │ Repository  │  │   │
│   │  │   (业务对象) │  │  (业务逻辑)  │  │ Interface   │  │   │
│   │  └─────────────┘  └──────┬──────┘  └──────┬──────┘  │   │
│   │                          │                │         │   │
│   └──────────────────────────┼────────────────┼─────────┘   │
│                              │                │              │
│                              ▼                ▼              │
│   ┌─────────────────────────────────────────────────────┐   │
│   │                 Data Layer                           │   │
│   │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│   │  │   Model     │  │ DataSource  │  │ Repository  │  │   │
│   │  │   (数据模型) │  │ (数据来源)  │  │  Impl       │  │   │
│   │  └─────────────┘  └──────┬──────┘  └─────────────┘  │   │
│   │                          │                          │   │
│   │         ┌────────────────┼────────────────┐         │   │
│   │         ▼                ▼                ▼         │   │
│   │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│   │  │   API       │  │   Local DB  │  │   Cache     │  │   │
│   │  │  (远程)     │  │  (SQLite)   │  │  (内存)     │  │   │
│   │  └─────────────┘  └─────────────┘  └─────────────┘  │   │
│   └─────────────────────────────────────────────────────┘   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

---

## 4. 天地图集成方案

### 4.1 天地图SDK简介

天地图是国家测绘地理信息局建设的地理信息公共服务平台，提供：
- 矢量地图服务
- 影像地图服务
- 地形地图服务
- 地理编码服务
- 逆地理编码服务
- 路径规划服务

### 4.2 集成步骤

#### 步骤1：申请天地图Key

```
1. 访问 https://www.tianditu.gov.cn/
2. 注册开发者账号
3. 创建应用，获取AppKey
4. 配置应用包名和Bundle ID
```

#### 步骤2：添加依赖

```yaml
# pubspec.yaml
dependencies:
  flutter_tianditu: ^2.0.0
  flutter_map: ^6.1.0
  latlong2: ^0.9.0
```

#### 步骤3：Android配置

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<manifest>
    <!-- 网络权限 -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />

    <!-- 定位权限 -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />

    <application
        android:name="${applicationName}"
        android:label="道路养护巡检"
        android:usesCleartextTraffic="true">

        <!-- 天地图Key配置 -->
        <meta-data
            android:name="com.tianditu.apikey"
            android:value="YOUR_TIANDITU_KEY" />

    </application>
</manifest>
```

#### 步骤4：iOS配置

```xml
<!-- ios/Runner/Info.plist -->
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" ...>
<plist version="1.0">
<dict>
    <!-- 定位权限 -->
    <key>NSLocationWhenInUseUsageDescription</key>
    <string>需要定位权限来获取当前道路信息</string>
    <key>NSLocationAlwaysUsageDescription</key>
    <string>需要后台定位权限来持续记录巡检轨迹</string>
    <key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
    <string>需要定位权限来获取当前道路信息</string>

    <!-- 相机权限 -->
    <key>NSCameraUsageDescription</key>
    <string>需要相机权限来拍摄道路病害照片</string>

    <!-- 相册权限 -->
    <key>NSPhotoLibraryUsageDescription</key>
    <string>需要相册权限来保存巡检照片</string>
</dict>
</plist>
```

### 4.3 天地图组件实现

```dart
// lib/features/map/presentation/widgets/tianditu_map.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class TiandituMap extends StatefulWidget {
  final LatLng? initialPosition;
  final List<Marker> markers;
  final List<Polyline> polylines;
  final Function(LatLng)? onTap;
  final Function(LatLng)? onLongPress;
  final MapController? mapController;

  const TiandituMap({
    Key? key,
    this.initialPosition,
    this.markers = const [],
    this.polylines = const [],
    this.onTap,
    this.onLongPress,
    this.mapController,
  }) : super(key: key);

  @override
  State<TiandituMap> createState() => _TiandituMapState();
}

class _TiandituMapState extends State<TiandituMap> {
  late MapController _mapController;

  // 天地图图层配置
  final String tiandituKey = 'YOUR_TIANDITU_KEY';

  @override
  void initState() {
    super.initState();
    _mapController = widget.mapController ?? MapController();
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: widget.initialPosition ?? LatLng(39.9042, 116.4074),
        initialZoom: 15.0,
        onTap: (_, latLng) => widget.onTap?.call(latLng),
        onLongPress: (_, latLng) => widget.onLongPress?.call(latLng),
      ),
      children: [
        // 天地图矢量底图
        TileLayer(
          urlTemplate: 
            'http://t0.tianditu.gov.cn/vec_w/wmts?'
            'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
            'LAYER=vec&STYLE=default&TILEMATRIXSET=w&'
            'FORMAT=tiles&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
            'tk=$tiandituKey',
          userAgentPackageName: 'com.example.road_inspection',
        ),
        // 天地图注记层
        TileLayer(
          urlTemplate: 
            'http://t0.tianditu.gov.cn/cva_w/wmts?'
            'SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&'
            'LAYER=cva&STYLE=default&TILEMATRIXSET=w&'
            'FORMAT=tiles&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&'
            'tk=$tiandituKey',
          userAgentPackageName: 'com.example.road_inspection',
        ),
        // 道路线路层
        PolylineLayer(
          polylines: widget.polylines,
        ),
        // 标记点层
        MarkerLayer(
          markers: widget.markers,
        ),
      ],
    );
  }
}
```

### 4.4 道路信息查询服务

```dart
// lib/services/road_info_service.dart

import 'package:dio/dio.dart';
import '../features/map/domain/entities/road_entity.dart';

class RoadInfoService {
  final Dio _dio;
  final String _tiandituKey;

  RoadInfoService(this._dio, this._tiandituKey);

  /// 根据经纬度获取道路信息
  Future<RoadEntity?> getRoadByLocation(double lat, double lng) async {
    try {
      // 1. 调用天地图逆地理编码API
      final response = await _dio.get(
        'http://api.tianditu.gov.cn/geocoder',
        queryParameters: {
          'type': 'geocode',
          'postStr': '{"lon":$lng,"lat":$lat,"ver":1}',
          'tk': _tiandituKey,
        },
      );

      if (response.data['status'] == '0') {
        final result = response.data['result'];

        // 2. 从本地数据库或服务器获取详细道路信息
        final roadCode = await _getRoadCodeFromLocation(lat, lng);
        final stake = await _calculateStakeNumber(roadCode, lat, lng);

        return RoadEntity(
          id: result['addressComponent']['roadcode'] ?? '',
          name: result['addressComponent']['road'] ?? '',
          code: roadCode,
          stake: stake,
          buildYear: await _getBuildYear(roadCode),
          maintainUnit: await _getMaintainUnit(roadCode),
          asphaltType: await _getAsphaltType(roadCode),
          gradation: await _getGradation(roadCode),
          latitude: lat,
          longitude: lng,
        );
      }
      return null;
    } catch (e) {
      throw Exception('获取道路信息失败: $e');
    }
  }

  /// 根据线路编码和位置计算桩号
  Future<String> _calculateStakeNumber(
    String roadCode, 
    double lat, 
    double lng
  ) async {
    // 调用服务器API或本地算法计算桩号
    // 例如: S123 K12+345
    final response = await _dio.post(
      '/api/road/calculate-stake',
      data: {
        'roadCode': roadCode,
        'latitude': lat,
        'longitude': lng,
      },
    );

    return response.data['stake'] ?? '';
  }

  /// 搜索道路
  Future<List<RoadEntity>> searchRoads(String keyword) async {
    final response = await _dio.get(
      '/api/road/search',
      queryParameters: {'keyword': keyword},
    );

    return (response.data['roads'] as List)
        .map((json) => RoadEntity.fromJson(json))
        .toList();
  }
}
```

---

## 5. 相机功能实现方案

### 5.1 相机服务设计

```dart
// lib/services/camera_service.dart

import 'dart:io';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];

  /// 初始化相机
  Future<void> initialize() async {
    _cameras = await availableCameras();
    if (_cameras.isNotEmpty) {
      await switchCamera(_cameras.first);
    }
  }

  /// 切换相机
  Future<void> switchCamera(CameraDescription camera) async {
    await _controller?.dispose();

    _controller = CameraController(
      camera,
      ResolutionPreset.ultraHigh, // 最高分辨率
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await _controller!.initialize();
  }

  /// 获取相机控制器
  CameraController? get controller => _controller;

  /// 拍照
  Future<File?> takePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      throw Exception('相机未初始化');
    }

    try {
      final XFile photo = await _controller!.takePicture();
      return File(photo.path);
    } catch (e) {
      throw Exception('拍照失败: $e');
    }
  }

  /// 添加水印
  Future<File> addWatermark({
    required File imageFile,
    required String roadCode,
    required String stake,
    required DateTime timestamp,
    required double latitude,
    required double longitude,
  }) async {
    // 读取原图
    final bytes = await imageFile.readAsBytes();
    img.Image? originalImage = img.decodeImage(bytes);

    if (originalImage == null) {
      throw Exception('无法解码图片');
    }

    // 创建水印文本
    final watermarkText = '''
道路: $roadCode
桩号: $stake
时间: ${_formatDateTime(timestamp)}
坐标: ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}
    '''.trim();

    // 添加水印背景
    final watermarkHeight = 120;
    final newHeight = originalImage.height + watermarkHeight;

    img.Image watermarkedImage = img.Image(
      width: originalImage.width,
      height: newHeight,
    );

    // 复制原图
    img.compositeImage(
      watermarkedImage, 
      originalImage, 
      dstX: 0, 
      dstY: 0
    );

    // 添加黑色背景
    img.fillRect(
      watermarkedImage,
      x1: 0,
      y1: originalImage.height,
      x2: originalImage.width,
      y2: newHeight,
      color: img.ColorRgba8(0, 0, 0, 180),
    );

    // 添加文字
    img.drawString(
      watermarkedImage,
      watermarkText,
      font: img.arial14,
      x: 20,
      y: originalImage.height + 20,
      color: img.ColorRgba8(255, 255, 255, 255),
    );

    // 保存图片
    final directory = await getApplicationDocumentsDirectory();
    final fileName = 'IMG_${_formatDateTimeForFile(timestamp)}.jpg';
    final outputPath = path.join(directory.path, 'photos', fileName);

    // 确保目录存在
    await Directory(path.dirname(outputPath)).create(recursive: true);

    final outputFile = File(outputPath);
    await outputFile.writeAsBytes(img.encodeJpg(watermarkedImage, quality: 90));

    // 删除原图
    await imageFile.delete();

    return outputFile;
  }

  /// 释放资源
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
           '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateTimeForFile(DateTime dt) {
    return '${dt.year}${dt.month.toString().padLeft(2, '0')}${dt.day.toString().padLeft(2, '0')}_'
           '${dt.hour.toString().padLeft(2, '0')}${dt.minute.toString().padLeft(2, '0')}${dt.second.toString().padLeft(2, '0')}';
  }
}
```

### 5.2 相机页面实现

```dart
// lib/features/camera/presentation/pages/camera_page.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../services/camera_service.dart';
import '../../../../services/location_service.dart';
import '../bloc/camera_bloc.dart';

class CameraPage extends StatefulWidget {
  const CameraPage({Key? key}) : super(key: key);

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  late CameraService _cameraService;
  late LocationService _locationService;
  bool _isInitializing = true;
  int _selectedCameraIndex = 0;

  // 病害类型选择
  String _selectedDiseaseType = '裂缝';
  final List<String> _diseaseTypes = [
    '裂缝', '坑洞', '车辙', '松散', '老化', '沉陷', '其他'
  ];

  // 严重程度选择
  String _selectedSeverity = '轻度';
  final List<String> _severityLevels = ['轻度', '中度', '重度'];

  @override
  void initState() {
    super.initState();
    _cameraService = CameraService();
    _locationService = LocationService();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    await _cameraService.initialize();
    setState(() {
      _isInitializing = false;
    });
  }

  @override
  void dispose() {
    _cameraService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isInitializing
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // 相机预览
                Positioned.fill(
                  child: CameraPreview(_cameraService.controller!),
                ),

                // 顶部信息栏
                Positioned(
                  top: MediaQuery.of(context).padding.top,
                  left: 0,
                  right: 0,
                  child: _buildTopBar(),
                ),

                // 底部控制栏
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: _buildBottomBar(),
                ),

                // 位置水印预览
                Positioned(
                  bottom: 200,
                  left: 16,
                  child: _buildLocationOverlay(),
                ),
              ],
            ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black54, Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const Text(
            '道路病害拍照',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
            onPressed: _switchCamera,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 病害类型和严重程度选择
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  label: '病害类型',
                  value: _selectedDiseaseType,
                  items: _diseaseTypes,
                  onChanged: (value) {
                    setState(() => _selectedDiseaseType = value!);
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDropdown(
                  label: '严重程度',
                  value: _selectedSeverity,
                  items: _severityLevels,
                  onChanged: (value) {
                    setState(() => _selectedSeverity = value!);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 拍照按钮
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.photo_library, color: Colors.white, size: 32),
                onPressed: _openGallery,
              ),
              GestureDetector(
                onTap: _takePhoto,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    color: Colors.white24,
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings, color: Colors.white, size: 32),
                onPressed: _openSettings,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: Colors.black87,
          style: const TextStyle(color: Colors.white),
          isExpanded: true,
          hint: Text(label, style: const TextStyle(color: Colors.white70)),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildLocationOverlay() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.red, size: 16),
              const SizedBox(width: 4),
              Text(
                'G104 K1234+567',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _formatDateTime(DateTime.now()),
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  void _switchCamera() async {
    final cameras = await availableCameras();
    if (cameras.length > 1) {
      _selectedCameraIndex = (_selectedCameraIndex + 1) % cameras.length;
      await _cameraService.switchCamera(cameras[_selectedCameraIndex]);
      setState(() {});
    }
  }

  Future<void> _takePhoto() async {
    try {
      // 获取当前位置
      final position = await _locationService.getCurrentPosition();

      // 拍照
      final photo = await _cameraService.takePhoto();
      if (photo == null) return;

      // 添加水印
      final watermarkedPhoto = await _cameraService.addWatermark(
        imageFile: photo,
        roadCode: 'G104',
        stake: 'K1234+567',
        timestamp: DateTime.now(),
        latitude: position.latitude,
        longitude: position.longitude,
      );

      // 跳转到分析页面
      Navigator.pushNamed(
        context,
        '/analysis',
        arguments: {
          'photoPath': watermarkedPhoto.path,
          'diseaseType': _selectedDiseaseType,
          'severity': _selectedSeverity,
          'position': position,
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('拍照失败: $e')),
      );
    }
  }

  void _openGallery() {
    // 打开相册
  }

  void _openSettings() {
    // 打开相机设置
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
           '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
```

---

## 6. GPS定位与地理编码

### 6.1 定位服务实现

```dart
// lib/services/location_service.dart

import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  // 定位精度配置
  static const LocationSettings _locationSettings = LocationSettings(
    accuracy: LocationAccuracy.bestForNavigation, // 最高精度
    distanceFilter: 5, // 每移动5米更新一次
  );

  /// 检查并请求定位权限
  Future<bool> checkPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 检查定位服务是否启用
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('请开启定位服务');
    }

    // 检查定位权限
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('定位权限被拒绝');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('定位权限被永久拒绝，请在设置中开启');
    }

    return true;
  }

  /// 获取当前位置
  Future<Position> getCurrentPosition() async {
    await checkPermission();
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
    );
  }

  /// 持续监听位置变化
  Stream<Position> getPositionStream() {
    checkPermission();
    return Geolocator.getPositionStream(locationSettings: _locationSettings);
  }

  /// 地理编码：地址转坐标
  Future<Location?> geocodeAddress(String address) async {
    try {
      List<Location> locations = await locationFromAddress(address);
      return locations.isNotEmpty ? locations.first : null;
    } catch (e) {
      throw Exception('地理编码失败: $e');
    }
  }

  /// 逆地理编码：坐标转地址
  Future<Placemark?> reverseGeocode(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      return placemarks.isNotEmpty ? placemarks.first : null;
    } catch (e) {
      throw Exception('逆地理编码失败: $e');
    }
  }

  /// 计算两点间距离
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
  Future<String> calculateStakeNumber({
    required String roadCode,
    required double currentLat,
    required double currentLng,
    required double startLat,
    required double startLng,
  }) async {
    // 计算当前位置与道路起点的距离（米）
    double distance = calculateDistance(
      startLat,
      startLng,
      currentLat,
      currentLng,
    );

    // 转换为桩号格式
    int kilometers = (distance / 1000).floor();
    int meters = (distance % 1000).round();

    return 'K${kilometers.toString().padLeft(2, '0')}+${meters.toString().padLeft(3, '0')}';
  }

  /// 根据桩号计算坐标（反向计算）
  Future<Map<String, double>> calculatePositionFromStake({
    required String roadCode,
    required String stake,
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) async {
    // 解析桩号
    final regex = RegExp(r'K(\d+)\+(\d+)');
    final match = regex.firstMatch(stake);

    if (match == null) {
      throw Exception('桩号格式错误');
    }

    int kilometers = int.parse(match.group(1)!);
    int meters = int.parse(match.group(2)!);
    double totalDistance = kilometers * 1000 + meters;

    // 计算道路总长度
    double roadLength = calculateDistance(startLat, startLng, endLat, endLng);

    // 计算比例
    double ratio = totalDistance / roadLength;

    // 线性插值计算坐标
    double lat = startLat + (endLat - startLat) * ratio;
    double lng = startLng + (endLng - startLng) * ratio;

    return {'latitude': lat, 'longitude': lng};
  }
}
```

### 6.2 定位管理器（BLoC）

```dart
// lib/features/map/presentation/bloc/location_bloc.dart

import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../services/location_service.dart';
import '../../domain/entities/road_entity.dart';
import '../../domain/usecases/get_current_road.dart';

// Events
abstract class LocationEvent extends Equatable {
  const LocationEvent();
  @override
  List<Object?> get props => [];
}

class StartLocationTracking extends LocationEvent {}
class StopLocationTracking extends LocationEvent {}
class LocationUpdated extends LocationEvent {
  final Position position;
  const LocationUpdated(this.position);
  @override
  List<Object?> get props => [position];
}
class ManualLocationInput extends LocationEvent {
  final double latitude;
  final double longitude;
  const ManualLocationInput(this.latitude, this.longitude);
  @override
  List<Object?> get props => [latitude, longitude];
}

// States
abstract class LocationState extends Equatable {
  const LocationState();
  @override
  List<Object?> get props => [];
}

class LocationInitial extends LocationState {}
class LocationLoading extends LocationState {}
class LocationTracking extends LocationState {
  final Position position;
  final RoadEntity? currentRoad;
  const LocationTracking(this.position, {this.currentRoad});
  @override
  List<Object?> get props => [position, currentRoad];
}
class LocationError extends LocationState {
  final String message;
  const LocationError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class LocationBloc extends Bloc<LocationEvent, LocationState> {
  final LocationService _locationService;
  final GetCurrentRoad _getCurrentRoad;
  StreamSubscription<Position>? _positionSubscription;

  LocationBloc({
    required LocationService locationService,
    required GetCurrentRoad getCurrentRoad,
  })  : _locationService = locationService,
        _getCurrentRoad = getCurrentRoad,
        super(LocationInitial()) {
    on<StartLocationTracking>(_onStartTracking);
    on<StopLocationTracking>(_onStopTracking);
    on<LocationUpdated>(_onLocationUpdated);
    on<ManualLocationInput>(_onManualInput);
  }

  Future<void> _onStartTracking(
    StartLocationTracking event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationLoading());

    try {
      // 获取当前位置
      final position = await _locationService.getCurrentPosition();

      // 获取当前道路信息
      final roadResult = await _getCurrentRoad(
        GetCurrentRoadParams(
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );

      RoadEntity? road;
      roadResult.fold(
        (failure) => null,
        (r) => road = r,
      );

      emit(LocationTracking(position, currentRoad: road));

      // 开始监听位置变化
      _positionSubscription = _locationService
          .getPositionStream()
          .listen((position) {
        add(LocationUpdated(position));
      });
    } catch (e) {
      emit(LocationError(e.toString()));
    }
  }

  Future<void> _onStopTracking(
    StopLocationTracking event,
    Emitter<LocationState> emit,
  ) async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    emit(LocationInitial());
  }

  Future<void> _onLocationUpdated(
    LocationUpdated event,
    Emitter<LocationState> emit,
  ) async {
    // 获取当前道路信息
    final roadResult = await _getCurrentRoad(
      GetCurrentRoadParams(
        latitude: event.position.latitude,
        longitude: event.position.longitude,
      ),
    );

    RoadEntity? road;
    roadResult.fold(
      (failure) => null,
      (r) => road = r,
    );

    emit(LocationTracking(event.position, currentRoad: road));
  }

  Future<void> _onManualInput(
    ManualLocationInput event,
    Emitter<LocationState> emit,
  ) async {
    emit(LocationLoading());

    try {
      // 根据手动输入的坐标获取道路信息
      final roadResult = await _getCurrentRoad(
        GetCurrentRoadParams(
          latitude: event.latitude,
          longitude: event.longitude,
        ),
      );

      RoadEntity? road;
      roadResult.fold(
        (failure) => emit(LocationError(failure.message)),
        (r) {
          road = r;
          emit(LocationTracking(
            Position(
              latitude: event.latitude,
              longitude: event.longitude,
              timestamp: DateTime.now(),
              accuracy: 0,
              altitude: 0,
              heading: 0,
              speed: 0,
              speedAccuracy: 0,
              altitudeAccuracy: 0,
              headingAccuracy: 0,
            ),
            currentRoad: road,
          ));
        },
      );
    } catch (e) {
      emit(LocationError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _positionSubscription?.cancel();
    return super.close();
  }
}
```

---

## 7. 离线数据存储方案

### 7.1 存储架构设计

```
┌─────────────────────────────────────────────────────────────┐
│                    离线存储架构                              │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                 内存缓存层 (Runtime Cache)            │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│  │  │  RoadCache  │  │PhotoCache   │  │UserCache    │  │   │
│  │  │  (LruCache) │  │(LruCache)   │  │(LruCache)   │  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  │   │
│  └─────────────────────────────────────────────────────┘   │
│                              │                               │
│                              ▼                               │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                 本地数据库层 (SQLite)                 │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│  │  │inspections  │  │    roads    │  │   photos    │  │   │
│  │  │  巡检记录表  │  │  道路信息表  │  │  照片信息表  │  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│  │  │  diseases   │  │    users    │  │ sync_queue  │  │   │
│  │  │  病害信息表  │  │  用户信息表  │  │  同步队列表  │  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  │   │
│  └─────────────────────────────────────────────────────┘   │
│                              │                               │
│                              ▼                               │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                 文件存储层 (File System)              │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  │   │
│  │  │ /photos/    │  │ /maps/      │  │ /logs/      │  │   │
│  │  │  巡检照片   │  │  离线地图   │  │  日志文件   │  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 7.2 数据库设计

```dart
// lib/database/app_database.dart

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AppDatabase {
  static final AppDatabase _instance = AppDatabase._internal();
  static Database? _database;

  factory AppDatabase() => _instance;
  AppDatabase._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'road_inspection.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 巡检记录表
    await db.execute('''
      CREATE TABLE inspections (
        id TEXT PRIMARY KEY,
        road_code TEXT NOT NULL,
        stake_number TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        disease_type TEXT NOT NULL,
        severity TEXT NOT NULL,
        photo_path TEXT NOT NULL,
        description TEXT,
        ai_analysis_result TEXT,
        status INTEGER DEFAULT 0, -- 0:待同步, 1:已同步
        created_at INTEGER NOT NULL,
        synced_at INTEGER
      )
    ''');

    // 道路信息表
    await db.execute('''
      CREATE TABLE roads (
        id TEXT PRIMARY KEY,
        code TEXT UNIQUE NOT NULL,
        name TEXT NOT NULL,
        level TEXT,
        build_year INTEGER,
        maintain_unit TEXT,
        asphalt_type TEXT,
        gradation TEXT,
        start_latitude REAL,
        start_longitude REAL,
        end_latitude REAL,
        end_longitude REAL,
        total_length REAL,
        updated_at INTEGER
      )
    ''');

    // 病害信息表
    await db.execute('''
      CREATE TABLE diseases (
        id TEXT PRIMARY KEY,
        inspection_id TEXT NOT NULL,
        type TEXT NOT NULL,
        subtype TEXT,
        length REAL,
        width REAL,
        depth REAL,
        area REAL,
        confidence REAL,
        ai_suggestion TEXT,
        treatment_suggestion TEXT,
        estimated_cost REAL,
        urgency_level TEXT,
        FOREIGN KEY (inspection_id) REFERENCES inspections (id)
      )
    ''');

    // 同步队列表
    await db.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL, -- CREATE, UPDATE, DELETE
        data TEXT NOT NULL,
        retry_count INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL,
        last_attempt_at INTEGER
      )
    ''');

    // 创建索引
    await db.execute(
      'CREATE INDEX idx_inspections_road ON inspections(road_code)',
    );
    await db.execute(
      'CREATE INDEX idx_inspections_status ON inspections(status)',
    );
    await db.execute(
      'CREATE INDEX idx_sync_queue_type ON sync_queue(entity_type)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 数据库升级逻辑
  }

  // 关闭数据库
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
```

### 7.3 数据访问对象（DAO）

```dart
// lib/database/dao/inspection_dao.dart

import 'package:sqflite/sqflite.dart';
import '../app_database.dart';
import '../entities/inspection_entity.dart';

class InspectionDao {
  final AppDatabase _database = AppDatabase();

  Future<Database> get _db async => await _database.database;

  /// 插入巡检记录
  Future<String> insert(InspectionEntity inspection) async {
    final db = await _db;
    await db.insert(
      'inspections',
      inspection.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return inspection.id;
  }

  /// 批量插入巡检记录
  Future<void> insertBatch(List<InspectionEntity> inspections) async {
    final db = await _db;
    final batch = db.batch();

    for (var inspection in inspections) {
      batch.insert(
        'inspections',
        inspection.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// 获取所有巡检记录
  Future<List<InspectionEntity>> getAll() async {
    final db = await _db;
    final maps = await db.query('inspections', orderBy: 'created_at DESC');
    return maps.map((map) => InspectionEntity.fromMap(map)).toList();
  }

  /// 获取待同步的记录
  Future<List<InspectionEntity>> getPendingSync() async {
    final db = await _db;
    final maps = await db.query(
      'inspections',
      where: 'status = ?',
      whereArgs: [0],
      orderBy: 'created_at ASC',
    );
    return maps.map((map) => InspectionEntity.fromMap(map)).toList();
  }

  /// 根据ID获取记录
  Future<InspectionEntity?> getById(String id) async {
    final db = await _db;
    final maps = await db.query(
      'inspections',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return InspectionEntity.fromMap(maps.first);
    }
    return null;
  }

  /// 根据道路编码获取记录
  Future<List<InspectionEntity>> getByRoadCode(String roadCode) async {
    final db = await _db;
    final maps = await db.query(
      'inspections',
      where: 'road_code = ?',
      whereArgs: [roadCode],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => InspectionEntity.fromMap(map)).toList();
  }

  /// 更新记录状态为已同步
  Future<void> markAsSynced(String id) async {
    final db = await _db;
    await db.update(
      'inspections',
      {
        'status': 1,
        'synced_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 删除记录
  Future<void> delete(String id) async {
    final db = await _db;
    await db.delete(
      'inspections',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 获取统计信息
  Future<Map<String, int>> getStatistics() async {
    final db = await _db;

    final totalResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM inspections',
    );
    final syncedResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM inspections WHERE status = 1',
    );
    final pendingResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM inspections WHERE status = 0',
    );

    return {
      'total': totalResult.first['count'] as int,
      'synced': syncedResult.first['count'] as int,
      'pending': pendingResult.first['count'] as int,
    };
  }
}
```

### 7.4 数据同步服务

```dart
// lib/services/sync_service.dart

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:workmanager/workmanager.dart';
import '../database/dao/inspection_dao.dart';
import '../database/dao/sync_queue_dao.dart';

class SyncService {
  final InspectionDao _inspectionDao;
  final SyncQueueDao _syncQueueDao;
  final Connectivity _connectivity;

  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  bool _isSyncing = false;

  SyncService({
    required InspectionDao inspectionDao,
    required SyncQueueDao syncQueueDao,
    Connectivity? connectivity,
  })  : _inspectionDao = inspectionDao,
        _syncQueueDao = syncQueueDao,
        _connectivity = connectivity ?? Connectivity();

  /// 初始化同步服务
  Future<void> initialize() async {
    // 监听网络状态变化
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _onConnectivityChanged,
    );

    // 注册后台同步任务
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );

    await Workmanager().registerPeriodicTask(
      'sync-task',
      'sync-inspections',
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }

  /// 网络状态变化处理
  void _onConnectivityChanged(ConnectivityResult result) {
    if (result != ConnectivityResult.none) {
      // 有网络连接，触发同步
      syncPendingData();
    }
  }

  /// 同步待同步数据
  Future<SyncResult> syncPendingData() async {
    if (_isSyncing) {
      return SyncResult.alreadySyncing;
    }

    _isSyncing = true;

    try {
      // 检查网络连接
      final connectivityResult = await _connectivity.checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        return SyncResult.noConnection;
      }

      // 获取待同步的巡检记录
      final pendingInspections = await _inspectionDao.getPendingSync();

      if (pendingInspections.isEmpty) {
        return SyncResult.nothingToSync;
      }

      int successCount = 0;
      int failCount = 0;

      for (var inspection in pendingInspections) {
        try {
          // 上传照片
          final photoUrl = await _uploadPhoto(inspection.photoPath);

          // 上传巡检数据
          await _uploadInspection(inspection.copyWith(photoUrl: photoUrl));

          // 标记为已同步
          await _inspectionDao.markAsSynced(inspection.id);

          successCount++;
        } catch (e) {
          // 同步失败，增加重试计数
          await _syncQueueDao.incrementRetryCount(inspection.id);
          failCount++;
        }
      }

      return SyncResult(
        successCount: successCount,
        failCount: failCount,
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// 上传照片
  Future<String> _uploadPhoto(String photoPath) async {
    // 实现照片上传逻辑
    // 返回照片URL
    return '';
  }

  /// 上传巡检数据
  Future<void> _uploadInspection(InspectionEntity inspection) async {
    // 实现巡检数据上传逻辑
  }

  /// 下载离线数据
  Future<void> downloadOfflineData() async {
    // 下载道路信息
    final roads = await _fetchRoadsFromServer();
    await _saveRoadsToLocal(roads);

    // 下载离线地图瓦片
    await _downloadOfflineMapTiles();
  }

  /// 释放资源
  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
  }
}

// 同步结果类
class SyncResult {
  final int successCount;
  final int failCount;
  final bool isAlreadySyncing;
  final bool isNoConnection;
  final bool isNothingToSync;

  SyncResult({
    this.successCount = 0,
    this.failCount = 0,
    this.isAlreadySyncing = false,
    this.isNoConnection = false,
    this.isNothingToSync = false,
  });

  static final SyncResult alreadySyncing = SyncResult(isAlreadySyncing: true);
  static final SyncResult noConnection = SyncResult(isNoConnection: true);
  static final SyncResult nothingToSync = SyncResult(isNothingToSync: true);
}

// 后台任务回调
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case 'sync-inspections':
        final syncService = SyncService(
          inspectionDao: InspectionDao(),
          syncQueueDao: SyncQueueDao(),
        );
        await syncService.syncPendingData();
        break;
    }
    return Future.value(true);
  });
}
```

---

## 8. 关键代码示例

### 8.1 主应用入口

```dart
// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'app.dart';
import 'core/utils/logger.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // 配置日志
  Logger.configure(
    level: LogLevel.debug,
    enableConsole: true,
    enableFile: true,
  );

  // 捕获全局异常
  FlutterError.onError = (FlutterErrorDetails details) {
    Logger.e('Flutter Error', details.exception, details.stack);
  };

  runApp(const RoadInspectionApp());
}
```

### 8.2 应用配置

```dart
// lib/app.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'config/theme_config.dart';
import 'core/utils/bloc_observer.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/map/presentation/pages/map_page.dart';
import 'features/camera/presentation/pages/camera_page.dart';
import 'features/inspection/presentation/pages/analysis_page.dart';
import 'features/inspection/presentation/pages/history_page.dart';
import 'features/profile/presentation/pages/profile_page.dart';
import 'services/location_service.dart';
import 'services/camera_service.dart';
import 'services/sync_service.dart';

class RoadInspectionApp extends StatelessWidget {
  const RoadInspectionApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => LocationService()),
        RepositoryProvider(create: (_) => CameraService()),
        RepositoryProvider(create: (_) => SyncService(...)),
      ],
      child: MultiBlocProvider(
        providers: [
          // 注册BLoC
        ],
        child: MaterialApp(
          title: '道路养护智能巡检',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,
          navigatorObservers: [BlocObserver()],
          initialRoute: '/',
          routes: {
            '/': (context) => const MainNavigationPage(),
            '/map': (context) => const MapPage(),
            '/camera': (context) => const CameraPage(),
            '/analysis': (context) => const AnalysisPage(),
            '/history': (context) => const HistoryPage(),
            '/profile': (context) => const ProfilePage(),
          },
        ),
      ),
    );
  }
}

// 主导航页面
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({Key? key}) : super(key: key);

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomePage(),
    const MapPage(),
    const CameraPage(),
    const HistoryPage(),
    const ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: '地图',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt),
            label: '拍照',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: '记录',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outlined),
            selectedIcon: Icon(Icons.person),
            label: '我的',
          ),
        ],
      ),
    );
  }
}
```

### 8.3 主题配置

```dart
// lib/config/theme_config.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // 品牌色
  static const Color primaryColor = Color(0xFF1976D2);
  static const Color secondaryColor = Color(0xFF388E3C);
  static const Color accentColor = Color(0xFFFF9800);
  static const Color errorColor = Color(0xFFD32F2F);
  static const Color warningColor = Color(0xFFF57C00);
  static const Color successColor = Color(0xFF388E3C);

  // 病害等级颜色
  static const Color mildColor = Color(0xFF4CAF50);
  static const Color moderateColor = Color(0xFFFF9800);
  static const Color severeColor = Color(0xFFF44336);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primaryColor),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.dark,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
    );
  }
}
```

### 8.4 AI病害分析服务

```dart
// lib/services/ai_analysis_service.dart

import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../features/inspection/domain/entities/analysis_result_entity.dart';

class AIAnalysisService {
  final Dio _dio;
  final String _baseUrl;

  AIAnalysisService({
    required Dio dio,
    required String baseUrl,
  })  : _dio = dio,
        _baseUrl = baseUrl;

  /// 分析道路病害照片
  Future<AnalysisResultEntity> analyzeDiseasePhoto({
    required File photoFile,
    String? diseaseType,
  }) async {
    try {
      // 1. 上传照片到AI分析服务
      final formData = FormData.fromMap({
        'photo': await MultipartFile.fromFile(
          photoFile.path,
          filename: 'disease_photo.jpg',
        ),
        'disease_type': diseaseType,
      });

      final response = await _dio.post(
        '$_baseUrl/api/ai/analyze',
        data: formData,
        options: Options(
          headers: {'Content-Type': 'multipart/form-data'},
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

      if (response.statusCode == 200) {
        final data = response.data['data'];

        return AnalysisResultEntity(
          diseaseType: data['disease_type'],
          diseaseSubtype: data['disease_subtype'],
          confidence: data['confidence'].toDouble(),
          length: data['length']?.toDouble(),
          width: data['width']?.toDouble(),
          depth: data['depth']?.toDouble(),
          area: data['area']?.toDouble(),
          possibleCauses: List<String>.from(data['possible_causes'] ?? []),
          treatmentSuggestion: data['treatment_suggestion'],
          recommendedMaterials: List<String>.from(data['recommended_materials'] ?? []),
          estimatedCost: data['estimated_cost']?.toDouble(),
          urgencyLevel: data['urgency_level'],
          aiMarkedImageUrl: data['marked_image_url'],
          similarCases: (data['similar_cases'] as List?)
              ?.map((c) => SimilarCase.fromJson(c))
              .toList(),
        );
      } else {
        throw Exception('AI分析失败: ${response.statusMessage}');
      }
    } on DioException catch (e) {
      throw Exception('网络错误: ${e.message}');
    } catch (e) {
      throw Exception('AI分析失败: $e');
    }
  }

  /// 批量分析照片
  Future<List<AnalysisResultEntity>> analyzeBatch(
    List<File> photoFiles,
  ) async {
    final results = <AnalysisResultEntity>[];

    for (var photo in photoFiles) {
      try {
        final result = await analyzeDiseasePhoto(photoFile: photo);
        results.add(result);
      } catch (e) {
        // 记录失败但不中断
        results.add(AnalysisResultEntity(
          diseaseType: '未知',
          confidence: 0,
          errorMessage: e.toString(),
        ));
      }
    }

    return results;
  }

  /// 获取病害类型列表
  Future<List<DiseaseType>> getDiseaseTypes() async {
    final response = await _dio.get('$_baseUrl/api/ai/disease-types');

    return (response.data['data'] as List)
        .map((json) => DiseaseType.fromJson(json))
        .toList();
  }

  /// 获取治理方案
  Future<TreatmentPlan> getTreatmentPlan({
    required String diseaseType,
    required double severity,
    required double length,
    double? width,
  }) async {
    final response = await _dio.post(
      '$_baseUrl/api/ai/treatment-plan',
      data: {
        'disease_type': diseaseType,
        'severity': severity,
        'length': length,
        'width': width,
      },
    );

    return TreatmentPlan.fromJson(response.data['data']);
  }
}
```

### 8.5 网络请求配置

```dart
// lib/core/network/dio_client.dart

import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import '../constants/api_constants.dart';

class DioClient {
  late Dio _dio;
  final Logger _logger = Logger();

  DioClient() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _setupInterceptors();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          _logger.i('REQUEST: ${options.method} ${options.path}');
          _logger.d('Headers: ${options.headers}');
          _logger.d('Data: ${options.data}');

          // 添加认证Token
          // options.headers['Authorization'] = 'Bearer $token';

          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.i('RESPONSE: ${response.statusCode} ${response.requestOptions.path}');
          _logger.d('Data: ${response.data}');
          return handler.next(response);
        },
        onError: (error, handler) {
          _logger.e('ERROR: ${error.response?.statusCode} ${error.requestOptions.path}');
          _logger.e('Message: ${error.message}');

          // 处理特定错误码
          if (error.response?.statusCode == 401) {
            // Token过期，需要重新登录
          }

          return handler.next(error);
        },
      ),
    );

    // 添加重试拦截器
    _dio.interceptors.add(
      RetryInterceptor(
        dio: _dio,
        retries: 3,
        retryDelays: const [
          Duration(seconds: 1),
          Duration(seconds: 2),
          Duration(seconds: 3),
        ],
      ),
    );
  }

  Dio get dio => _dio;
}

// 重试拦截器
class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int retries;
  final List<Duration> retryDelays;

  RetryInterceptor({
    required this.dio,
    required this.retries,
    required this.retryDelays,
  });

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final extra = err.requestOptions.extra;
    final retryCount = extra['retry_count'] ?? 0;

    if (retryCount < retries && _shouldRetry(err)) {
      extra['retry_count'] = retryCount + 1;

      await Future.delayed(retryDelays[retryCount]);

      try {
        final response = await dio.request(
          err.requestOptions.path,
          options: Options(
            method: err.requestOptions.method,
            headers: err.requestOptions.headers,
            extra: extra,
          ),
          data: err.requestOptions.data,
          queryParameters: err.requestOptions.queryParameters,
        );
        return handler.resolve(response);
      } catch (e) {
        return handler.next(err);
      }
    }

    return handler.next(err);
  }

  bool _shouldRetry(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
           error.type == DioExceptionType.sendTimeout ||
           error.type == DioExceptionType.receiveTimeout ||
           error.type == DioExceptionType.connectionError;
  }
}
```

---

## 9. 部署与发布

### 9.1 Android发布配置

```gradle
// android/app/build.gradle

android {
    compileSdkVersion 34

    defaultConfig {
        applicationId "com.example.road_inspection"
        minSdkVersion 21
        targetSdkVersion 34
        versionCode 1
        versionName "1.0.0"
    }

    signingConfigs {
        release {
            keyAlias 'road_inspection'
            keyPassword 'your_key_password'
            storeFile file('road_inspection.keystore')
            storePassword 'your_store_password'
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
        }
    }
}
```

### 9.2 iOS发布配置

```
1. 配置证书和描述文件
2. 设置Bundle ID: com.example.roadInspection
3. 配置App Icons和Launch Screen
4. 设置隐私权限描述
5. 归档并上传到App Store Connect
```

---

## 10. 总结

本方案为道路养护智能巡检APP提供了完整的移动端实现方案，主要特点：

1. **技术选型**：推荐使用Flutter框架，兼顾开发效率和用户体验
2. **架构设计**：采用Clean Architecture + BLoC模式，代码结构清晰
3. **地图集成**：使用flutter_map + 天地图瓦片服务，满足国内地图需求
4. **定位服务**：geolocator提供高精度定位，支持桩号自动计算
5. **相机功能**：camera插件实现拍照+水印叠加功能
6. **离线存储**：SQLite + 文件存储，支持无网络环境工作
7. **数据同步**：WorkManager实现后台自动同步

### 开发时间估算

| 模块 | 预估工时 |
|------|---------|
| 项目搭建与配置 | 2天 |
| 地图模块 | 5天 |
| 定位与桩号计算 | 3天 |
| 相机功能 | 3天 |
| 病害分析页面 | 4天 |
| 历史记录与同步 | 4天 |
| 离线存储 | 3天 |
| UI优化与测试 | 5天 |
| **总计** | **约29天** |

---

*文档版本: v1.0*
*创建日期: 2024-01-15*
