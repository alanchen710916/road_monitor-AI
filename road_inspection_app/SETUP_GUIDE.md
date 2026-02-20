# 道路养护智能巡检APP - 配置指南

## 配置步骤

### 第一步：配置天地图API Key

1. 打开 `lib/config/app_config.dart`
2. 将你的天地图API Key填入：

```dart
static const String tiandituApiKey = 'YOUR_TIANDITU_API_KEY_HERE';
```

> 提示：你的天地图开发者账号是 alan.chen@avanfresca.com

### 第二步：安装Flutter环境

如果还没有安装Flutter，请访问 https://docs.flutter.dev/get-started/install 安装。

验证安装：
```bash
flutter doctor
```

### 第三步：安装项目依赖

```bash
cd road_inspection_app
flutter pub get
```

### 第四步：配置Android开发环境

1. 确保已安装Android Studio
2. 配置Android SDK
3. 创建Android模拟器或使用真机

### 第五步：配置iOS开发环境（Mac用户）

1. 确保已安装Xcode
2. 安装CocoaPods：
   ```bash
   sudo gem install cocoapods
   ```
3. 安装iOS依赖：
   ```bash
   cd ios
   pod install
   cd ..
   ```

### 第六步：运行应用

**Android:**
```bash
# 连接设备或启动模拟器
flutter devices

# 运行应用
flutter run
```

**iOS:**
```bash
# 连接iPhone或启动模拟器
flutter devices

# 运行应用
flutter run
```

## 常见问题

### 1. 地图不显示

- 检查API Key是否正确
- 检查网络连接
- 查看日志中的错误信息

### 2. 定位失败

- 确保已开启定位权限
- 在设置中检查应用权限
- 真机测试时确保GPS已开启

### 3. 相机无法使用

- 确保已授权相机权限
- 检查设备是否有可用相机
- 真机测试时确保相机正常工作

### 4. 依赖安装失败

```bash
# 清理缓存
flutter clean

# 重新获取依赖
flutter pub get
```

## 调试技巧

### 查看日志

```bash
flutter logs
```

### 热重载

按 `r` 键进行热重载

### 热重启

按 `R` 键进行热重启

### 性能分析

```bash
flutter run --profile
```

## 打包发布

### Android APK

```bash
flutter build apk --release
```

生成的APK位于：`build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle

```bash
flutter build appbundle --release
```

### iOS

```bash
flutter build ios --release
```

然后使用Xcode打开 `ios/Runner.xcworkspace` 进行归档和上传。

## 联系支持

如有问题，请联系开发者：
- 邮箱: alan.chen@avanfresca.com
- 手机: 13601974715
