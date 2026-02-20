# API 文档

本文档介绍道路养护智能巡检系统的核心API和函数。

---

## 目录

1. [地图API](#1-地图api)
2. [定位API](#2-定位api)
3. [搜索API](#3-搜索api)
4. [相机API](#4-相机api)
5. [语音API](#5-语音api)
6. [存储API](#6-存储api)

---

## 1. 地图API

### 1.1 初始化地图

```javascript
function initMaps()
```

初始化首页地图组件。

**返回值**: 无

---

### 1.2 打开全屏地图

```javascript
function openFullMap()
```

打开全屏地图页面。

**返回值**: 无

---

### 1.3 关闭全屏地图

```javascript
function closeFullMap()
```

关闭全屏地图页面。

**返回值**: 无

---

### 1.4 定位到当前位置

```javascript
function locatePosition()
```

将全屏地图中心定位到当前位置。

**返回值**: 无

---

### 1.5 地图缩放

```javascript
function zoomIn()   // 放大地图
function zoomOut()  // 缩小地图
```

**返回值**: 无

---

## 2. 定位API

### 2.1 开始定位追踪

```javascript
function startLocationTracking()
```

启动GPS定位追踪，持续更新用户位置。

**返回值**: 无

---

### 2.2 位置更新回调

```javascript
function onLocationUpdate(result)
```

位置更新时的回调函数。

**参数**:
- `result` (Object) - 定位结果对象
  - `position.lng` (Number) - 经度
  - `position.lat` (Number) - 纬度

**返回值**: 无

---

### 2.3 保存用户位置

```javascript
function saveUserLocation(lng, lat)
```

保存用户当前位置到数据库。

**参数**:
- `lng` (Number) - 经度
- `lat` (Number) - 纬度

**返回值**: 无

---

## 3. 搜索API

### 3.1 搜索道路

```javascript
function searchRoad()
```

根据输入关键词搜索道路。

**返回值**: 无

**说明**: 搜索结果会显示在列表和地图中。

---

### 3.2 选择搜索到的道路

```javascript
function selectSearchedRoad(poi)
```

选择搜索到的道路。

**参数**:
- `poi` (Object) - 高德地图POI对象
  - `name` (String) - 道路名称
  - `location` (Array) - 经纬度坐标 [lng, lat]
  - `address` (String) - 地址

**返回值**: 无

---

## 4. 相机API

### 4.1 打开相机

```javascript
function openCamera()
```

打开拍照模态框并启动相机。

**返回值**: 无

---

### 4.2 拍照

```javascript
function capturePhoto()
```

拍摄照片。

**返回值**: 无

---

### 4.3 重拍

```javascript
function retakePhoto()
```

重新拍照。

**返回值**: 无

---

## 5. 语音API

### 5.1 初始化语音识别

```javascript
function initSpeechRecognition()
```

初始化Web Speech API。

**返回值**: 无

---

### 5.2 切换语音输入

```javascript
function toggleVoiceInput()
```

切换病害描述的语音输入状态。

**返回值**: 无

---

### 5.3 切换反馈语音输入

```javascript
function toggleFeedbackVoice()
```

切换反馈内容的语音输入状态。

**返回值**: 无

---

## 6. 存储API

### 6.1 数据存储键名

| 键名 | 数据类型 | 说明 |
|------|----------|------|
| `inspectionRecords` | Array | 巡检记录列表 |
| `userDatabase` | Array | 用户数据库 |
| `currentUser` | Object | 当前登录用户 |
| `currentRoad` | Object | 当前选中道路 |
| `feedbacks` | Array | 反馈意见列表 |

---

### 6.2 更新统计

```javascript
function updateStats()
```

更新首页统计数据。

**返回值**: 无

---

### 6.3 渲染记录列表

```javascript
function renderRecentRecords()
```

渲染最近巡检记录列表。

**返回值**: 无

---

## 全局变量

| 变量名 | 类型 | 说明 |
|--------|------|------|
| `currentUser` | Object | 当前登录用户 |
| `currentRoad` | Object | 当前选中道路 |
| `inspectionRecords` | Array | 巡检记录数组 |
| `userDatabase` | Array | 用户数据库 |
| `selectedDiseaseTypes` | Array | 选中的病害类型 |
| `currentPosition` | Array | 当前位置坐标 [lng, lat] |
| `homeMap` | Object | 首页地图实例 |
| `fullMap` | Object | 全屏地图实例 |
| `searchResultMap` | Object | 搜索结果地图实例 |

---

*API文档结束*
