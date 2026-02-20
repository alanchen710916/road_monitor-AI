# 道路养护智能巡检APP

一款基于Web技术开发的跨平台道路巡检应用，支持打包成Android/iOS原生APP。

## 🌐 在线演示

**https://qtofm422oqdb4.ok.kimi.link**

> 用手机浏览器打开，可添加到主屏幕像原生APP一样使用

## 📱 安装到手机

### iPhone (Safari)
1. 用Safari打开上面的链接
2. 点击底部分享按钮 ⬆️
3. 选择"添加到主屏幕"
4. 点击"添加"

### Android (Chrome)
1. 用Chrome打开上面的链接
2. 点击右上角菜单 ⋮
3. 选择"添加到主屏幕"
4. 点击"添加"

## ✨ 功能特性

### 用户系统
- ✅ 用户注册/登录
- ✅ 个人资料管理
- ✅ 密码修改

### 巡检功能
- ✅ GPS定位获取当前位置
- ✅ 道路桩号自动计算
- ✅ 相机拍照（带水印）
- ✅ AI病害分析
- ✅ 治理建议（材料/费用/步骤）

### 数据管理
- ✅ 巡检记录列表
- ✅ 数据本地存储
- ✅ 同步状态显示
- ✅ 统计报表

## 🚀 快速开始

### 1. 注册用户
打开APP后，点击"注册"标签，填写：
- 用户名
- 手机号
- 所属单位（上海/江苏/安徽公路中心）
- 密码

### 2. 开始巡检
1. 点击首页"快速巡检"或底部相机按钮
2. 拍摄道路病害照片
3. AI自动分析病害类型
4. 可手动修正分析结果
5. 点击"保存"

### 3. 查看记录
- 点击底部"记录"查看所有巡检记录
- 点击"同步"按钮同步数据

### 4. 个人中心
- 点击底部"我的"查看个人信息
- 可编辑资料、修改密码

## 🛠️ 打包成APK

### 方法一：在线构建（推荐）

#### 使用 Vercel 部署
1. 注册 [Vercel](https://vercel.com) 账号
2. 导入本项目GitHub仓库
3. 自动部署后获得在线链接
4. 使用 [Capacitor](https://capacitorjs.com) 构建APK

#### 使用 Ionic Appflow
1. 访问 [Ionic Appflow](https://ionic.io/appflow)
2. 上传项目代码
3. 选择 Build -> Android
4. 下载APK

### 方法二：本地构建

```bash
# 1. 安装依赖
npm install

# 2. 添加Android平台
npx cap add android

# 3. 同步资源
npx cap sync android

# 4. 打开Android Studio
npx cap open android

# 5. 在Android Studio中构建APK
# Build -> Generate Signed Bundle / APK
```

详细步骤见 [BUILD_GUIDE.md](./BUILD_GUIDE.md)

## 📂 项目结构

```
road_inspection_apk/
├── www/                    # Web应用代码
│   ├── index.html         # 主页面
│   ├── css/
│   │   └── app.css        # 样式文件
│   └── js/
│       └── app.js         # 业务逻辑
├── capacitor.config.json  # Capacitor配置
├── package.json           # 项目依赖
├── vercel.json            # Vercel部署配置
├── README.md              # 项目说明
└── BUILD_GUIDE.md         # 构建指南
```

## 🔧 自定义修改

### 修改天地图API Key
编辑 `www/js/app.js`，搜索 `YOUR_API_KEY` 替换为你的天地图Key。

### 修改单位列表
编辑 `www/index.html`，找到 `regUnit` 选择框修改选项。

### 修改主题颜色
编辑 `www/css/app.css`，修改CSS变量。

## 📋 技术栈

- **前端**: HTML5 + CSS3 + JavaScript (ES6+)
- **跨平台**: Capacitor 5.x
- **地图**: Leaflet + 天地图
- **存储**: LocalStorage
- **UI**: 自定义CSS

## 📝 数据存储

所有数据存储在浏览器本地（LocalStorage）：
- 用户信息
- 巡检记录
- 应用设置

> 清除浏览器数据会导致数据丢失，建议定期同步到服务器。

## 🔄 后续开发计划

- [ ] 接入真正的AI病害识别
- [ ] 后端API开发
- [ ] 离线地图下载
- [ ] 巡检轨迹记录
- [ ] 多人协作功能
- [ ] 数据导出Excel

## 📞 联系方式

- 开发者: alan.chen@avanfresca.com
- 手机: 13601974715

## 📄 许可证

MIT License
