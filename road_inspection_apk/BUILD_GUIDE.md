# 道路养护智能巡检APP - 构建指南

## 📱 项目说明

这是一个基于 **Capacitor + Web技术** 的跨平台移动应用，可以打包成：
- Android APK（安卓手机安装包）
- iOS App（苹果手机应用）

## 🚀 快速构建APK

### 方法一：使用在线构建服务（推荐）

#### 1. 使用 Ionic Appflow（免费额度）

1. 访问 https://ionic.io/appflow
2. 注册账号并创建新项目
3. 上传本项目代码
4. 选择 "Build" -> "Android"
5. 下载生成的APK文件

#### 2. 使用 GitHub Actions 自动构建

创建 `.github/workflows/build.yml` 文件：

```yaml
name: Build Android APK

on:
  push:
    branches: [ main ]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v3
    
    - name: Setup Node.js
      uses: actions/setup-node@v3
      with:
        node-version: '18'
    
    - name: Setup Java
      uses: actions/setup-java@v3
      with:
        java-version: '17'
        distribution: 'temurin'
    
    - name: Install dependencies
      run: npm install
    
    - name: Build web assets
      run: npm run build
    
    - name: Sync Capacitor
      run: npx cap sync android
    
    - name: Build APK
      run: |
        cd android
        ./gradlew assembleRelease
    
    - name: Upload APK
      uses: actions/upload-artifact@v3
      with:
        name: app-release
        path: android/app/build/outputs/apk/release/app-release-unsigned.apk
```

### 方法二：本地构建

#### 环境要求

- Node.js 18+
- Java JDK 17
- Android Studio
- Android SDK

#### 构建步骤

1. **安装依赖**
```bash
cd road_inspection_apk
npm install
```

2. **添加Android平台**
```bash
npx cap add android
```

3. **同步Web资源**
```bash
npm run build
npx cap sync android
```

4. **打开Android Studio**
```bash
npx cap open android
```

5. **在Android Studio中构建**
- 点击菜单 `Build` -> `Generate Signed Bundle / APK`
- 选择 `APK`
- 创建或选择签名密钥
- 选择 `release` 版本
- 点击 `Finish`

6. **获取APK文件**
生成的APK位于：`android/app/build/outputs/apk/release/app-release.apk`

## 📤 发布到应用商店

### 发布到Google Play商店

1. 注册Google Play开发者账号（$25美元）
2. 访问 https://play.google.com/console
3. 创建新应用
4. 上传APK或AAB文件
5. 填写应用信息
6. 提交审核

### 发布到国内应用商店

#### 华为应用市场
- 访问 https://developer.huawei.com/consumer/cn/appgallery/
- 注册开发者账号
- 上传APK

#### 小米应用商店
- 访问 https://dev.mi.com/
- 注册开发者账号
- 上传APK

#### 应用宝
- 访问 https://open.tencent.com/
- 注册开发者账号
- 上传APK

#### OPPO/vivo应用商店
- 同样需要注册开发者账号
- 上传APK等待审核

## 🔧 自定义配置

### 修改应用信息

编辑 `capacitor.config.json`：

```json
{
  "appId": "com.avanfresca.roadinspection",
  "appName": "道路养护智能巡检",
  ...
}
```

### 修改应用图标

替换以下文件：
- `resources/icon.png` (1024x1024)
- `resources/splash.png` (2732x2732)

然后运行：
```bash
npx capacitor-assets generate
```

### 修改主题颜色

编辑 `www/css/app.css` 中的CSS变量：

```css
:root {
  --primary-color: #1890ff;
  ...
}
```

## 📋 功能清单

### ✅ 已实现功能

| 功能 | 说明 |
|------|------|
| 用户注册/登录 | 支持手机号注册，数据本地存储 |
| 用户资料管理 | 可修改用户名、密码 |
| GPS定位 | 获取当前位置，显示坐标 |
| 桩号计算 | 根据位置计算道路桩号 |
| 地图显示 | 集成天地图 |
| 拍照功能 | 调用相机拍照 |
| AI病害分析 | 模拟AI识别病害类型 |
| 治理建议 | 提供处理方案和费用估算 |
| 巡检记录 | 保存和管理巡检记录 |
| 数据同步 | 支持离线存储和同步 |
| 统计报表 | 今日/累计巡检统计 |

### 🔄 待开发功能

- [ ] 真正的AI病害识别（接入TensorFlow.js）
- [ ] 后端API对接
- [ ] 离线地图下载
- [ ] 巡检轨迹记录
- [ ] 多人协作
- [ ] 数据导出

## 🛠️ 技术栈

- **前端框架**: 原生HTML/CSS/JavaScript
- **跨平台**: Capacitor 5.x
- **地图**: Leaflet + 天地图
- **存储**: LocalStorage
- **相机**: Capacitor Camera Plugin
- **定位**: Capacitor Geolocation Plugin

## 📞 联系方式

- 开发者: alan.chen@avanfresca.com
- 手机: 13601974715

## 📄 许可证

MIT License
