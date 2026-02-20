# 高德地图API Key申请指南

## 🌐 在线地址

**https://qtofm422oqdb4.ok.kimi.link**

---

## 🔑 如何申请高德地图API Key

### 第一步：注册高德开发者账号

1. 访问高德地图开放平台：https://lbs.amap.com/
2. 点击右上角"注册"或"登录"
3. 使用手机号注册账号

### 第二步：创建应用

1. 登录后进入控制台：https://console.amap.com/dev/index
2. 点击左侧菜单"应用管理" → "我的应用"
3. 点击"创建新应用"
4. 填写应用信息：
   - 应用名称：道路养护智能巡检
   - 应用类型：出行/导航

### 第三步：添加Key

1. 在创建的应用中，点击"添加Key"
2. 填写Key信息：
   - Key名称：巡检APP
   - 服务平台：Web端(JS API)
   - 域名白名单：可以留空（或填写你的部署域名）
3. 点击"提交"

### 第四步：获取Key

1. 创建成功后，会显示你的Key
2. 格式类似：`a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8s9t0`
3. 复制这个Key

---

## 📝 配置API Key

### 方法一：直接修改HTML文件

打开 `www/index.html`，找到第10行：

```html
<script src="https://webapi.amap.com/maps?v=2.0&key=YOUR_AMAP_KEY&plugin=AMap.Geolocation,AMap.Geocoder,AMap.PlaceSearch,AMap.Scale,AMap.ToolBar"></script>
```

将 `YOUR_AMAP_KEY` 替换为你的真实Key：

```html
<script src="https://webapi.amap.com/maps?v=2.0&key=a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8s9t0&plugin=AMap.Geolocation,AMap.Geocoder,AMap.PlaceSearch,AMap.Scale,AMap.ToolBar"></script>
```

### 方法二：通过环境变量（推荐用于生产环境）

在部署时设置环境变量，然后在构建过程中替换。

---

## ✅ 高德地图功能特性

| 功能 | 说明 |
|------|------|
| 地图显示 | 2D/3D地图 |
| 卫星地图 | 支持切换卫星图层 |
| 定位 | 使用高德定位SDK，精度更高 |
| 地理编码 | 坐标转地址，地址转坐标 |
| 搜索 | POI搜索，支持道路、地点搜索 |
| 标记 | 添加/移动标记点 |
| 信息窗口 | 点击标记显示信息 |

---

## 🔧 常见问题

### 1. Key申请失败
- 确保使用真实手机号注册
- 应用名称不要包含敏感词汇
- 如果提示"审核中"，等待1-2个工作日

### 2. 地图显示"请求来源未被授权"
- 检查Key是否正确
- 检查域名白名单设置（本地测试可留空）
- 确保使用的是Web端(JS API)类型的Key

### 3. 定位不准确
- 高德地图定位需要HTTPS环境
- 确保浏览器允许定位权限
- 室内定位精度可能较低

### 4. 搜索无结果
- 确保网络连接正常
- 检查Key的每日调用配额（免费版有上限）

---

## 📊 高德地图免费配额

| 服务 | 免费配额 |
|------|----------|
| 地图显示 | 无限 |
| 定位 | 5000次/天 |
| 地理编码 | 5000次/天 |
| 搜索 | 5000次/天 |

> 如需更高配额，可申请企业版或购买套餐

---

## 📞 技术支持

- 高德地图开放平台：https://lbs.amap.com/
- 开发者文档：https://lbs.amap.com/api/jsapi-v2/summary
- 技术支持QQ：400-810-0080

---

## 📦 项目文件

申请Key后，修改 `www/index.html` 中的Key，然后重新部署即可。
