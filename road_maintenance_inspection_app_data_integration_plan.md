# 道路养护智能巡检APP数据集成与GIS对接方案

## 文档信息
- **项目名称**: 道路养护智能巡检APP
- **文档版本**: V1.0
- **编制日期**: 2025年
- **文档类型**: 技术设计方案

---

## 目录

1. [项目概述](#1-项目概述)
2. [数据源对接方案](#2-数据源对接方案)
3. [天地图API集成方案](#3-天地图api集成方案)
4. [市政平台数据对接方案](#4-市政平台数据对接方案)
5. [定位与桩号换算算法](#5-定位与桩号换算算法)
6. [道路数据模型设计](#6-道路数据模型设计)
7. [数据库Schema设计](#7-数据库schema设计)
8. [数据同步与缓存策略](#8-数据同步与缓存策略)
9. [数据安全与权限控制](#9-数据安全与权限控制)
10. [三省具体对接建议](#10-三省具体对接建议)

---

## 1. 项目概述

### 1.1 项目背景

根据《中华人民共和国测绘法》和《地图管理条例》要求，以及国家"一路一档"信息化建设要求（2025年10月前完成普通国省道上图），需要开发一款道路养护智能巡检APP，实现道路基础信息和病害数据的快速获取与管理。

### 1.2 核心功能需求

| 功能模块 | 功能描述 | 优先级 |
|---------|---------|--------|
| 实时定位 | 获取当前位置的道路信息 | P0 |
| 桩号换算 | 经纬度→线路编码+桩号 | P0 |
| 手动查询 | 输入经纬度查询道路信息 | P1 |
| 档案查询 | 获取道路完整技术档案 | P0 |
| 病害上报 | 记录和上报道路病害 | P1 |

### 1.3 数据源清单

| 数据源 | 数据类型 | 更新频率 | 数据量级 |
|--------|---------|---------|---------|
| 天地图各省节点 | 道路矢量数据、影像数据 | 季度更新 | TB级 |
| 城市市政设施综合管理平台 | 市政道路路段ID、养护单位 | 实时 | GB级 |
| 公路事业发展中心数据库 | 国省干线档案 | 月度更新 | GB级 |
| 市政设施管理局 | 市政道路档案 | 季度更新 | GB级 |

---

## 2. 数据源对接方案

### 2.1 天地图各省节点对接方案

#### 2.1.1 天地图服务架构

```
┌─────────────────────────────────────────────────────────────┐
│                    天地图服务架构                            │
├─────────────────────────────────────────────────────────────┤
│  国家级节点 (www.tianditu.gov.cn)                            │
│  ├── 矢量地图服务 (vec)                                      │
│  ├── 影像地图服务 (img)                                      │
│  ├── 地形服务 (ter)                                          │
│  └── 地名注记服务 (cva/eva)                                  │
├─────────────────────────────────────────────────────────────┤
│  省级节点 (32个)                                             │
│  ├── 山东: sd.tianditu.gov.cn                               │
│  ├── 江苏: js.tianditu.gov.cn                               │
│  ├── 广东: gd.tianditu.gov.cn                               │
│  ├── 上海: sh.tianditu.gov.cn                               │
│  ├── 安徽: ah.tianditu.gov.cn                               │
│  └── ...                                                    │
└─────────────────────────────────────────────────────────────┘
```

#### 2.1.2 天地图API接口规范

**基础服务地址**

| 服务类型 | 服务地址模板 | 说明 |
|---------|-------------|------|
| 矢量底图 | `https://t{s}.tianditu.gov.cn/vec_w/wmts` | 全国矢量地图 |
| 矢量注记 | `https://t{s}.tianditu.gov.cn/cva_w/wmts` | 矢量地图注记 |
| 影像底图 | `https://t{s}.tianditu.gov.cn/img_w/wmts` | 卫星影像 |
| 影像注记 | `https://t{s}.tianditu.gov.cn/cia_w/wmts` | 影像地图注记 |
| 地形底图 | `https://t{s}.tianditu.gov.cn/ter_w/wmts` | 地形晕渲 |
| 地形注记 | `https://t{s}.tianditu.gov.cn/cta_w/wmts` | 地形注记 |

**注**: `{s}`为服务器编号，取值范围0-7

**WMTS服务参数**

```
请求示例:
https://t0.tianditu.gov.cn/vec_w/wmts?
    SERVICE=WMTS
    &REQUEST=GetTile
    &VERSION=1.0.0
    &LAYER=vec
    &STYLE=default
    &TILEMATRIXSET=w
    &FORMAT=tiles
    &TILEMATRIX={z}
    &TILEROW={y}
    &TILECOL={x}
    &tk={API_KEY}
```

**API认证方式**

| 认证方式 | 说明 | 适用场景 |
|---------|------|---------|
| 开发者密钥 (tk) | 申请开发者账号获取 | 开发测试 |
| 服务器端密钥 | 服务端调用 | 生产环境 |
| 企业密钥 | 企业级服务 | 大规模应用 |

**天地图开发者账号申请流程**

```
1. 访问 https://console.tianditu.gov.cn/
2. 注册开发者账号
3. 创建应用获取AppKey
4. 申请所需服务权限
5. 配置服务器白名单
```

#### 2.1.3 道路矢量数据服务

**WFS服务接口**

```http
GET /geoserver/wfs HTTP/1.1
Host: {province}.tianditu.gov.cn

请求参数:
{
    "service": "WFS",
    "version": "2.0.0",
    "request": "GetFeature",
    "typeName": "road:road_network",
    "outputFormat": "application/json",
    "srsName": "EPSG:4326",
    "bbox": "116.3,39.9,116.5,40.1",
    "tk": "{API_KEY}"
}
```

**返回数据格式**

```json
{
    "type": "FeatureCollection",
    "features": [
        {
            "type": "Feature",
            "geometry": {
                "type": "LineString",
                "coordinates": [
                    [116.397428, 39.90923],
                    [116.398529, 39.910331]
                ]
            },
            "properties": {
                "road_code": "G104",
                "road_name": "京福线",
                "road_level": "国道",
                "road_class": "一级公路",
                "pavement_type": "沥青混凝土",
                "lane_count": 4,
                "design_speed": 80,
                "start_mileage": 0.0,
                "end_mileage": 125.6,
                "admin_dept": "XX市公路事业发展中心",
                "maintain_unit": "XX养护公司"
            }
        }
    ]
}
```

### 2.2 城市市政设施综合管理平台对接方案

#### 2.2.1 平台接入架构

```
┌─────────────────────────────────────────────────────────────┐
│              市政设施综合管理平台接入架构                      │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│   ┌──────────────┐    ┌──────────────┐    ┌──────────────┐  │
│   │  统一接入网关  │    │  数据交换平台  │    │  安全认证中心  │  │
│   │   (API GW)   │    │   (ESB)      │    │   (IAM)      │  │
│   └──────┬───────┘    └──────┬───────┘    └──────┬───────┘  │
│          │                   │                   │          │
│          └───────────────────┼───────────────────┘          │
│                              │                              │
│   ┌──────────────────────────┴──────────────────────────┐   │
│   │              市政设施数据服务层                       │   │
│   │  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐  │   │
│   │  │道路管理  │  │桥梁管理  │  │隧道管理  │  │管网管理  │  │   │
│   │  │  服务   │  │  服务   │  │  服务   │  │  服务   │  │   │
│   │  └─────────┘  └─────────┘  └─────────┘  └─────────┘  │   │
│   └────────────────────────────────────────────────────────┘   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

#### 2.2.2 数据接口规范

**RESTful API接口设计**

| 接口名称 | 请求方式 | 接口路径 | 说明 |
|---------|---------|---------|------|
| 获取道路列表 | GET | `/api/v1/roads` | 分页查询道路 |
| 获取道路详情 | GET | `/api/v1/roads/{id}` | 查询单条道路 |
| 获取路段信息 | GET | `/api/v1/roads/{id}/sections` | 查询道路路段 |
| 获取养护单位 | GET | `/api/v1/maintain-units` | 查询养护单位 |
| 获取道路档案 | GET | `/api/v1/roads/{id}/archive` | 查询道路档案 |

**请求/响应格式**

```http
GET /api/v1/roads?page=1&size=20&district=浦东新区 HTTP/1.1
Host: szgl.sh.gov.cn
Authorization: Bearer {access_token}
X-Request-ID: {uuid}

响应:
{
    "code": 200,
    "message": "success",
    "data": {
        "total": 1256,
        "page": 1,
        "size": 20,
        "list": [
            {
                "road_id": "SH_PD_001",
                "road_name": "世纪大道",
                "road_code": "市政001",
                "district": "浦东新区",
                "start_point": "陆家嘴环路",
                "end_point": "杨高南路",
                "length": 5.2,
                "lane_count": 8,
                "pavement_type": "沥青混凝土",
                "build_date": "1999-09-01",
                "maintain_unit": {
                    "unit_id": "MU_001",
                    "unit_name": "浦东新区市政养护公司",
                    "contact": "张三",
                    "phone": "021-12345678"
                },
                "geometry": {
                    "type": "LineString",
                    "coordinates": [[121.5, 31.2], [121.6, 31.3]]
                }
            }
        ]
    }
}
```

#### 2.2.3 认证与授权

**OAuth2.0认证流程**

```
┌──────────┐                                    ┌─────────────┐
│   APP    │                                    │  认证服务器  │
└────┬─────┘                                    └──────┬──────┘
     │                                                │
     │ 1. 申请授权码                                   │
     │ GET /oauth/authorize?client_id={id}&...        │
     │────────────────────────────────────────────────>│
     │                                                │
     │ 2. 返回授权码                                   │
     │ <────────────────────────────────────────────────│
     │                                                │
     │ 3. 申请访问令牌                                 │
     │ POST /oauth/token                              │
     │────────────────────────────────────────────────>│
     │                                                │
     │ 4. 返回访问令牌                                 │
     │ <────────────────────────────────────────────────│
     │                                                │
     │ 5. 使用令牌访问API                              │
     │ GET /api/v1/roads                              │
     │ Authorization: Bearer {token}                  │
     │────────────────────────────────────────────────>│
```

### 2.3 公路事业发展中心数据库对接方案

#### 2.3.1 数据交换模式

```
┌─────────────────────────────────────────────────────────────┐
│              公路事业发展中心数据交换架构                      │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│   ┌──────────────────────────────────────────────────────┐  │
│   │                   省级公路数据中心                      │  │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │  │
│   │  │  国省干线数据库 │  │  农村公路数据库 │  │  桥隧数据库   │ │  │
│   │  └──────────────┘  └──────────────┘  └──────────────┘ │  │
│   └────────────────────────┬─────────────────────────────┘  │
│                            │                                 │
│   ┌────────────────────────┴─────────────────────────────┐  │
│   │                   数据交换平台                          │  │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │  │
│   │  │  前置机交换   │  │  服务接口交换  │  │  文件交换    │ │  │
│   │  └──────────────┘  └──────────────┘  └──────────────┘ │  │
│   └────────────────────────┬─────────────────────────────┘  │
│                            │                                 │
│   ┌────────────────────────┴─────────────────────────────┐  │
│   │                   道路养护APP                          │  │
│   └──────────────────────────────────────────────────────┘  │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

#### 2.3.2 数据交换接口

**WebService接口规范**

```xml
<!-- 请求示例 -->
<soap:Envelope xmlns:soap="http://www.w3.org/2003/05/soap-envelope">
    <soap:Header>
        <auth:AuthHeader xmlns:auth="http://highway.gov.cn/auth">
            <auth:AppId>APP_001</auth:AppId>
            <auth:Timestamp>2025-01-15T10:30:00Z</auth:Timestamp>
            <auth:Signature>{HMAC_SHA256签名}</auth:Signature>
        </auth:AuthHeader>
    </soap:Header>
    <soap:Body>
        <hwy:GetRoadArchiveRequest xmlns:hwy="http://highway.gov.cn/road">
            <hwy:RoadCode>G104</hwy:RoadCode>
            <hwy:StartMileage>100.0</hwy:StartMileage>
            <hwy:EndMileage>150.0</hwy:EndMileage>
        </hwy:GetRoadArchiveRequest>
    </soap:Body>
</soap:Envelope>
```

**道路档案数据结构**

```json
{
    "road_code": "G104",
    "road_name": "京福线",
    "road_level": "国道",
    "admin_province": "江苏省",
    "admin_city": "南京市",
    "sections": [
        {
            "section_id": "SEC_001",
            "start_mileage": 100.0,
            "end_mileage": 150.0,
            "length": 50.0,
            "build_info": {
                "build_date": "2010-06-01",
                "build_unit": "XX建设集团",
                "design_unit": "XX设计院",
                "supervision_unit": "XX监理公司"
            },
            "pavement_info": {
                "structure_type": "沥青混凝土",
                "surface_layer": "4cm AC-13",
                "middle_layer": "6cm AC-20",
                "bottom_layer": "8cm AC-25",
                "base_course": "36cm 水泥稳定碎石",
                "subbase": "20cm 级配碎石"
            },
            "technical_params": {
                "design_speed": 80,
                "lane_count": 4,
                "lane_width": 3.75,
                "shoulder_width": 2.5,
                "design_axle_load": "BZZ-100"
            },
            "maintain_history": [
                {
                    "date": "2023-05-15",
                    "type": "罩面",
                    "content": "4cm AC-13罩面",
                    "unit": "XX养护公司",
                    "cost": 2500000
                }
            ]
        }
    ]
}
```

### 2.4 市政设施管理局对接方案

#### 2.4.1 数据接入方式

| 接入方式 | 适用场景 | 技术方案 | 更新频率 |
|---------|---------|---------|---------|
| 数据库直连 | 内网环境 | JDBC/ODBC连接 | 实时 |
| 前置机交换 | 跨网段 | 中间库同步 | 小时级 |
| API接口 | 互联网 | RESTful API | 实时 |
| 文件交换 | 批量数据 | FTP/SFTP | 日级 |

#### 2.4.2 市政道路档案数据结构

```json
{
    "road_id": "市政_001",
    "road_name": "中山北路",
    "road_alias": ["中山路"],
    "district": "鼓楼区",
    "street": "湖南路街道",
    "road_class": "城市主干路",
    "technical_grade": "I级",
    "start_intersection": "鼓楼广场",
    "end_intersection": "新模范马路",
    "length": 3.2,
    "width": 40,
    "lane_count": 6,
    "pavement_type": "沥青混凝土",
    "construction": {
        "build_date": "2005-08-20",
        "rebuild_date": "2018-06-15",
        "build_unit": "XX市政建设公司",
        "design_unit": "XX市政设计院"
    },
    "maintain": {
        "maintain_dept": "鼓楼区市政设施管理局",
        "maintain_unit": "XX市政养护公司",
        "contact_person": "李四",
        "contact_phone": "025-12345678",
        "emergency_phone": "025-87654321"
    },
    "facilities": {
        "manhole_count": 156,
        "drainage_length": 3200,
        "street_light_count": 89,
        "traffic_sign_count": 45
    },
    "geometry": {
        "type": "LineString",
        "coordinates": [[118.78, 32.06], [118.79, 32.07]]
    }
}
```

---

## 3. 天地图API集成方案

### 3.1 各省节点差异分析

#### 3.1.1 省级节点服务地址

| 省份 | 省级节点地址 | 服务版本 | 特色服务 |
|------|-------------|---------|---------|
| 上海 | sh.tianditu.gov.cn | 2024版 | 三维建筑、历史影像 |
| 江苏 | js.tianditu.gov.cn | 2026版 | 高精度路网、BIM融合 |
| 山东 | sd.tianditu.gov.cn | 2024版 | 海洋服务、港口数据 |
| 广东 | gd.tianditu.gov.cn | 2024版 | 港澳数据、跨境服务 |
| 安徽 | ah.tianditu.gov.cn | 2024版 | 江淮数据、水利专题 |

#### 3.1.2 省级节点差异处理策略

```javascript
// 省级节点配置管理器
class TiandituProvinceManager {
    constructor() {
        this.provinceConfigs = {
            'shanghai': {
                baseUrl: 'https://sh.tianditu.gov.cn',
                version: '2024',
                supports3D: true,
                supportsHistoricalImagery: true,
                roadDataLevel: 'detailed',
                coordinateSystem: 'GCJ-02',
                additionalServices: ['building3d', 'historical']
            },
            'jiangsu': {
                baseUrl: 'https://js.tianditu.gov.cn',
                version: '2026',
                supports3D: true,
                supportsBIM: true,
                roadDataLevel: 'very_detailed',
                coordinateSystem: 'GCJ-02',
                additionalServices: ['bim', 'road_detail', 'bridge_tunnel']
            },
            'shandong': {
                baseUrl: 'https://sd.tianditu.gov.cn',
                version: '2024',
                supports3D: false,
                supportsMarine: true,
                roadDataLevel: 'standard',
                coordinateSystem: 'GCJ-02',
                additionalServices: ['marine', 'port']
            },
            'guangdong': {
                baseUrl: 'https://gd.tianditu.gov.cn',
                version: '2024',
                supports3D: true,
                supportsCrossBorder: true,
                roadDataLevel: 'detailed',
                coordinateSystem: 'GCJ-02',
                additionalServices: ['crossborder', 'hk_macau']
            },
            'anhui': {
                baseUrl: 'https://ah.tianditu.gov.cn',
                version: '2024',
                supports3D: false,
                supportsWater: true,
                roadDataLevel: 'standard',
                coordinateSystem: 'GCJ-02',
                additionalServices: ['water', 'river']
            }
        };
    }

    // 根据位置获取对应省级节点配置
    getConfigByLocation(lng, lat) {
        const province = this.getProvinceByCoordinate(lng, lat);
        return this.provinceConfigs[province] || this.provinceConfigs['default'];
    }

    // 坐标转省份
    getProvinceByCoordinate(lng, lat) {
        // 使用行政区划边界数据进行判断
        // 实际实现需要调用行政区划服务
        const provinceBoundaries = {
            'shanghai': { minLng: 120.85, maxLng: 122.2, minLat: 30.66, maxLat: 31.88 },
            'jiangsu': { minLng: 116.37, maxLng: 121.95, minLat: 30.75, maxLat: 35.2 },
            'shandong': { minLng: 114.8, maxLng: 122.7, minLat: 34.37, maxLat: 38.4 },
            'guangdong': { minLng: 109.66, maxLng: 117.33, minLat: 20.13, maxLat: 25.52 },
            'anhui': { minLng: 114.87, maxLng: 119.63, minLat: 29.41, maxLat: 34.65 }
        };
        
        for (const [province, bounds] of Object.entries(provinceBoundaries)) {
            if (lng >= bounds.minLng && lng <= bounds.maxLng &&
                lat >= bounds.minLat && lat <= bounds.maxLat) {
                return province;
            }
        }
        return 'default';
    }
}
```

### 3.2 天地图SDK集成

#### 3.2.1 移动端SDK集成

**Android集成**

```java
// build.gradle
dependencies {
    implementation 'com.tianditu:android-sdk:4.0.0'
}

// 初始化
public class MyApplication extends Application {
    @Override
    public void onCreate() {
        super.onCreate();
        // 初始化天地图SDK
        TMapInitializer.initialize(this);
        TMapInitializer.setApiKey("YOUR_API_KEY");
    }
}

// 地图使用
public class MapActivity extends AppCompatActivity {
    private TMapView mapView;
    
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_map);
        
        mapView = findViewById(R.id.map_view);
        
        // 设置地图类型
        mapView.setMapType(TMapView.MAP_TYPE_VEC);
        
        // 添加道路图层
        TRoadOverlay roadOverlay = new TRoadOverlay();
        roadOverlay.setRoadLevel(TRoadOverlay.LEVEL_ALL);
        mapView.addOverlay(roadOverlay);
        
        // 定位到当前位置
        mapView.setMyLocationEnabled(true);
    }
}
```

**iOS集成**

```swift
// Podfile
pod 'TiandituSDK', '~> 4.0'

// AppDelegate.swift
import TiandituSDK

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, 
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // 初始化天地图SDK
        TMapServices.shared().apiKey = "YOUR_API_KEY"
        return true
    }
}

// 地图使用
import TiandituSDK

class MapViewController: UIViewController {
    var mapView: TMapView!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // 初始化地图
        mapView = TMapView(frame: view.bounds)
        view.addSubview(mapView)
        
        // 设置地图类型
        mapView.mapType = .vector
        
        // 启用定位
        mapView.isShowsUserLocation = true
        
        // 添加道路图层
        let roadOverlay = TRoadOverlay()
        roadOverlay.roadLevel = .all
        mapView.add(roadOverlay)
    }
}
```

#### 3.2.2 Web端集成

```javascript
// 天地图Web API集成
class TiandituMapService {
    constructor(apiKey) {
        this.apiKey = apiKey;
        this.map = null;
        this.roadLayer = null;
    }

    // 初始化地图
    initMap(containerId, options = {}) {
        // 加载天地图脚本
        const script = document.createElement('script');
        script.src = `https://api.tianditu.gov.cn/api?v=4.0&tk=${this.apiKey}`;
        script.onload = () => {
            this.map = new T.Map(containerId, {
                center: new T.LngLat(options.lng || 116.4074, options.lat || 39.9042),
                zoom: options.zoom || 12,
                layers: [new T.TileLayer({
                    url: `https://t{s}.tianditu.gov.cn/vec_w/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&LAYER=vec&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&tk=${this.apiKey}`
                })]
            });
            
            // 添加道路标注图层
            this.addRoadLabelLayer();
        };
        document.head.appendChild(script);
    }

    // 添加道路标注图层
    addRoadLabelLayer() {
        const labelLayer = new T.TileLayer({
            url: `https://t{s}.tianditu.gov.cn/cva_w/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&LAYER=cva&STYLE=default&TILEMATRIXSET=w&FORMAT=tiles&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&tk=${this.apiKey}`
        });
        this.map.addLayer(labelLayer);
    }

    // 查询道路信息
    async queryRoadInfo(lng, lat, radius = 50) {
        const url = `https://api.tianditu.gov.cn/geocoder?type=geocode&postStr={"lon":${lng},"lat":${lat},"ver":1}&tk=${this.apiKey}`;
        
        try {
            const response = await fetch(url);
            const data = await response.json();
            
            if (data.status === '0') {
                return {
                    address: data.result.formatted_address,
                    roadName: data.result.addressComponent.street,
                    district: data.result.addressComponent.district,
                    city: data.result.addressComponent.city
                };
            }
        } catch (error) {
            console.error('查询道路信息失败:', error);
        }
        return null;
    }
}
```

### 3.3 坐标系统转换

#### 3.3.1 坐标系统说明

| 坐标系统 | 坐标系名称 | 使用场景 | 转换需求 |
|---------|-----------|---------|---------|
| WGS-84 | 全球定位系统 | GPS原始数据 | 需要转换 |
| GCJ-02 | 国测局坐标 | 天地图、高德 | 中国标准 |
| BD-09 | 百度坐标 | 百度地图 | 需要转换 |
| CGCS2000 | 国家大地坐标 | 国土测绘 | 官方标准 |

#### 3.3.2 坐标转换实现

```javascript
// 坐标转换工具类
class CoordinateTransform {
    static PI = 3.1415926535897932384626;
    static X_PI = 3.1415926535897932384626 * 3000.0 / 180.0;
    static A = 6378245.0;
    static EE = 0.00669342162296594323;

    // WGS-84 转 GCJ-02
    static wgs84ToGcj02(lng, lat) {
        if (this.outOfChina(lng, lat)) {
            return { lng, lat };
        }
        
        let dlat = this.transformLat(lng - 105.0, lat - 35.0);
        let dlng = this.transformLng(lng - 105.0, lat - 35.0);
        const radlat = lat / 180.0 * this.PI;
        let magic = Math.sin(radlat);
        magic = 1 - this.EE * magic * magic;
        const sqrtmagic = Math.sqrt(magic);
        dlat = (dlat * 180.0) / ((this.A * (1 - this.EE)) / (magic * sqrtmagic) * this.PI);
        dlng = (dlng * 180.0) / (this.A / sqrtmagic * Math.cos(radlat) * this.PI);
        
        return {
            lat: lat + dlat,
            lng: lng + dlng
        };
    }

    // GCJ-02 转 WGS-84
    static gcj02ToWgs84(lng, lat) {
        if (this.outOfChina(lng, lat)) {
            return { lng, lat };
        }
        
        let dlat = this.transformLat(lng - 105.0, lat - 35.0);
        let dlng = this.transformLng(lng - 105.0, lat - 35.0);
        const radlat = lat / 180.0 * this.PI;
        let magic = Math.sin(radlat);
        magic = 1 - this.EE * magic * magic;
        const sqrtmagic = Math.sqrt(magic);
        dlat = (dlat * 180.0) / ((this.A * (1 - this.EE)) / (magic * sqrtmagic) * this.PI);
        dlng = (dlng * 180.0) / (this.A / sqrtmagic * Math.cos(radlat) * this.PI);
        
        return {
            lat: lat * 2 - (lat + dlat),
            lng: lng * 2 - (lng + dlng)
        };
    }

    // 判断是否在中国境外
    static outOfChina(lng, lat) {
        return (lng < 72.004 || lng > 137.8347) || 
               (lat < 0.8293 || lat > 55.8271);
    }

    static transformLat(lng, lat) {
        let ret = -100.0 + 2.0 * lng + 3.0 * lat + 0.2 * lat * lat + 
                  0.1 * lng * lat + 0.2 * Math.sqrt(Math.abs(lng));
        ret += (20.0 * Math.sin(6.0 * lng * this.PI) + 
                20.0 * Math.sin(2.0 * lng * this.PI)) * 2.0 / 3.0;
        ret += (20.0 * Math.sin(lat * this.PI) + 
                40.0 * Math.sin(lat / 3.0 * this.PI)) * 2.0 / 3.0;
        ret += (160.0 * Math.sin(lat / 12.0 * this.PI) + 
                320 * Math.sin(lat * this.PI / 30.0)) * 2.0 / 3.0;
        return ret;
    }

    static transformLng(lng, lat) {
        let ret = 300.0 + lng + 2.0 * lat + 0.1 * lng * lng + 
                  0.1 * lng * lat + 0.1 * Math.sqrt(Math.abs(lng));
        ret += (20.0 * Math.sin(6.0 * lng * this.PI) + 
                20.0 * Math.sin(2.0 * lng * this.PI)) * 2.0 / 3.0;
        ret += (20.0 * Math.sin(lng * this.PI) + 
                40.0 * Math.sin(lng / 3.0 * this.PI)) * 2.0 / 3.0;
        ret += (150.0 * Math.sin(lng / 12.0 * this.PI) + 
                300.0 * Math.sin(lng / 30.0 * this.PI)) * 2.0 / 3.0;
        return ret;
    }
}
```



---

## 4. 市政平台数据对接方案

### 4.1 各地平台差异分析

#### 4.1.1 平台架构差异

| 地区 | 平台架构 | 技术栈 | 数据格式 | 认证方式 |
|------|---------|--------|---------|---------|
| 上海 | 微服务架构 | Spring Cloud | JSON/REST | OAuth2.0 + JWT |
| 江苏 | SOA架构 | .NET Core | XML/SOAP | 数字证书 |
| 浙江 | 微服务架构 | Spring Boot | JSON/REST | OAuth2.0 |
| 山东 | 单体架构 | Java EE | XML/SOAP | 用户名密码 + IP白名单 |
| 广东 | 微服务架构 | Spring Cloud | JSON/REST | OAuth2.0 + API Key |
| 安徽 | SOA架构 | .NET Framework | XML/SOAP | 数字证书 |

#### 4.1.2 统一适配器设计

```java
// 市政平台适配器接口
public interface MunicipalPlatformAdapter {
    // 认证
    AuthResult authenticate(AuthRequest request);
    
    // 获取道路列表
    List<RoadInfo> getRoadList(RoadQueryRequest request);
    
    // 获取道路详情
    RoadDetail getRoadDetail(String roadId);
    
    // 获取路段信息
    List<RoadSection> getRoadSections(String roadId);
    
    // 获取养护单位
    MaintainUnit getMaintainUnit(String roadId);
    
    // 获取道路档案
    RoadArchive getRoadArchive(String roadId);
}

// 上海适配器实现
@Component("shanghaiAdapter")
public class ShanghaiMunicipalAdapter implements MunicipalPlatformAdapter {
    @Autowired
    private RestTemplate restTemplate;
    
    @Value("${municipal.shanghai.baseUrl}")
    private String baseUrl;
    
    @Override
    public AuthResult authenticate(AuthRequest request) {
        String url = baseUrl + "/oauth/token";
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_FORM_URLENCODED);
        
        MultiValueMap<String, String> params = new LinkedMultiValueMap<>();
        params.add("grant_type", "client_credentials");
        params.add("client_id", request.getAppId());
        params.add("client_secret", request.getAppSecret());
        
        HttpEntity<MultiValueMap<String, String>> entity = 
            new HttpEntity<>(params, headers);
        
        ResponseEntity<ShanghaiTokenResponse> response = 
            restTemplate.postForEntity(url, entity, ShanghaiTokenResponse.class);
        
        return convertToAuthResult(response.getBody());
    }
    
    @Override
    public List<RoadInfo> getRoadList(RoadQueryRequest request) {
        String url = baseUrl + "/api/v1/roads";
        UriComponentsBuilder builder = UriComponentsBuilder.fromHttpUrl(url)
            .queryParam("page", request.getPage())
            .queryParam("size", request.getSize())
            .queryParam("district", request.getDistrict());
        
        HttpHeaders headers = new HttpHeaders();
        headers.setBearerAuth(request.getAccessToken());
        HttpEntity<?> entity = new HttpEntity<>(headers);
        
        ResponseEntity<ShanghaiRoadListResponse> response = 
            restTemplate.exchange(builder.toUriString(), HttpMethod.GET, entity, 
                ShanghaiRoadListResponse.class);
        
        return convertToRoadInfoList(response.getBody());
    }
    
    // ... 其他方法实现
}

// 江苏适配器实现
@Component("jiangsuAdapter")
public class JiangsuMunicipalAdapter implements MunicipalPlatformAdapter {
    @Autowired
    private WebServiceTemplate webServiceTemplate;
    
    @Value("${municipal.jiangsu.wsUrl}")
    private String wsUrl;
    
    @Override
    public AuthResult authenticate(AuthRequest request) {
        // 使用数字证书认证
        GetRoadListRequest wsRequest = new GetRoadListRequest();
        wsRequest.setAppId(request.getAppId());
        wsRequest.setSignature(generateSignature(request));
        
        GetRoadListResponse response = (GetRoadListResponse) 
            webServiceTemplate.marshalSendAndReceive(wsUrl, wsRequest);
        
        return convertToAuthResult(response);
    }
    
    // ... 其他方法实现
}

// 适配器工厂
@Component
public class MunicipalAdapterFactory {
    @Autowired
    private Map<String, MunicipalPlatformAdapter> adapters;
    
    public MunicipalPlatformAdapter getAdapter(String province) {
        String adapterName = province.toLowerCase() + "Adapter";
        MunicipalPlatformAdapter adapter = adapters.get(adapterName);
        if (adapter == null) {
            throw new UnsupportedOperationException("不支持的省份: " + province);
        }
        return adapter;
    }
}
```

### 4.2 数据标准化处理

#### 4.2.1 统一数据模型

```java
// 统一道路信息模型
@Data
public class UnifiedRoadInfo {
    private String roadId;              // 道路ID
    private String roadCode;            // 道路编码
    private String roadName;            // 道路名称
    private String roadAlias;           // 道路别名
    private RoadType roadType;          // 道路类型
    private RoadLevel roadLevel;        // 道路等级
    private String adminProvince;       // 所属省份
    private String adminCity;           // 所属城市
    private String adminDistrict;       // 所属区县
    private String startPoint;          // 起点
    private String endPoint;            // 终点
    private Double length;              // 长度(公里)
    private Integer laneCount;          // 车道数
    private Double designSpeed;         // 设计速度
    private String pavementType;        // 路面类型
    private Geometry geometry;          // 几何信息
    private MaintainInfo maintainInfo;  // 养护信息
    private LocalDate buildDate;        // 建成日期
    private LocalDate rebuildDate;      // 改建日期
}

// 统一路段信息模型
@Data
public class UnifiedRoadSection {
    private String sectionId;           // 路段ID
    private String roadId;              // 所属道路ID
    private Double startMileage;        // 起点桩号
    private Double endMileage;          // 终点桩号
    private Double length;              // 长度
    private String direction;           // 方向(上行/下行)
    private Integer laneCount;          // 车道数
    private String pavementStructure;   // 路面结构
    private Geometry geometry;          // 几何信息
}

// 统一养护信息模型
@Data
public class UnifiedMaintainInfo {
    private String maintainDept;        // 养护管理部门
    private String maintainUnit;        // 养护单位
    private String contactPerson;       // 联系人
    private String contactPhone;        // 联系电话
    private String emergencyPhone;      // 应急电话
    private String maintainLevel;       // 养护等级
}

// 统一道路档案模型
@Data
public class UnifiedRoadArchive {
    private String roadId;              // 道路ID
    private ConstructionInfo construction;  // 建设信息
    private DesignInfo design;          // 设计信息
    private PavementInfo pavement;      // 路面信息
    private List<MaintainRecord> maintainHistory;  // 养护历史
    private List<TrafficRecord> trafficHistory;    // 交通量历史
}
```

#### 4.2.2 数据转换器

```java
// 上海数据转换器
@Component
public class ShanghaiDataConverter {
    
    public UnifiedRoadInfo convertRoadInfo(ShanghaiRoadInfo shanghai) {
        UnifiedRoadInfo unified = new UnifiedRoadInfo();
        unified.setRoadId(shanghai.getRoadId());
        unified.setRoadCode(shanghai.getRoadCode());
        unified.setRoadName(shanghai.getRoadName());
        unified.setRoadType(RoadType.MUNICIPAL);
        unified.setRoadLevel(convertRoadLevel(shanghai.getRoadClass()));
        unified.setAdminDistrict(shanghai.getDistrict());
        unified.setStartPoint(shanghai.getStartIntersection());
        unified.setEndPoint(shanghai.getEndIntersection());
        unified.setLength(shanghai.getLength());
        unified.setLaneCount(shanghai.getLaneCount());
        unified.setPavementType(shanghai.getPavementType());
        unified.setBuildDate(parseDate(shanghai.getBuildDate()));
        unified.setMaintainInfo(convertMaintainInfo(shanghai.getMaintain()));
        unified.setGeometry(convertGeometry(shanghai.getGeometry()));
        return unified;
    }
    
    private RoadLevel convertRoadLevel(String roadClass) {
        switch (roadClass) {
            case "城市快速路": return RoadLevel.EXPRESSWAY;
            case "城市主干路": return RoadLevel.ARTERIAL;
            case "城市次干路": return RoadLevel.COLLECTOR;
            case "城市支路": return RoadLevel.LOCAL;
            default: return RoadLevel.OTHER;
        }
    }
    
    // ... 其他转换方法
}

// 江苏数据转换器
@Component
public class JiangsuDataConverter {
    
    public UnifiedRoadInfo convertRoadInfo(JiangsuRoadInfo jiangsu) {
        UnifiedRoadInfo unified = new UnifiedRoadInfo();
        unified.setRoadId(jiangsu.getRoadBm());
        unified.setRoadCode(jiangsu.getRoadBh());
        unified.setRoadName(jiangsu.getRoadMc());
        unified.setRoadType(RoadType.MUNICIPAL);
        unified.setRoadLevel(convertRoadLevel(jiangsu.getDj()));
        unified.setAdminDistrict(jiangsu.getXzqy());
        unified.setStartPoint(jiangsu.getQdmc());
        unified.setEndPoint(jiangsu.getZdmc());
        unified.setLength(jiangsu.getLc());
        unified.setLaneCount(jiangsu.getCds());
        unified.setPavementType(jiangsu.getLmlx());
        unified.setGeometry(convertGeometry(jiangsu.getGeom()));
        return unified;
    }
    
    // ... 其他转换方法
}
```

### 4.3 数据缓存与同步

```java
// 市政数据缓存服务
@Service
public class MunicipalDataCacheService {
    @Autowired
    private RedisTemplate<String, Object> redisTemplate;
    
    @Autowired
    private MunicipalAdapterFactory adapterFactory;
    
    private static final String CACHE_PREFIX = "municipal:";
    private static final long CACHE_TTL = 3600; // 1小时
    
    // 获取道路列表（带缓存）
    public List<UnifiedRoadInfo> getRoadListWithCache(String province, RoadQueryRequest request) {
        String cacheKey = CACHE_PREFIX + province + ":roads:" + generateCacheKey(request);
        
        // 尝试从缓存获取
        List<UnifiedRoadInfo> cached = (List<UnifiedRoadInfo>) redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            return cached;
        }
        
        // 从数据源获取
        MunicipalPlatformAdapter adapter = adapterFactory.getAdapter(province);
        List<UnifiedRoadInfo> roads = adapter.getRoadList(request);
        
        // 写入缓存
        redisTemplate.opsForValue().set(cacheKey, roads, CACHE_TTL, TimeUnit.SECONDS);
        
        return roads;
    }
    
    // 获取道路详情（带缓存）
    public UnifiedRoadInfo getRoadDetailWithCache(String province, String roadId) {
        String cacheKey = CACHE_PREFIX + province + ":road:" + roadId;
        
        UnifiedRoadInfo cached = (UnifiedRoadInfo) redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            return cached;
        }
        
        MunicipalPlatformAdapter adapter = adapterFactory.getAdapter(province);
        UnifiedRoadInfo road = adapter.getRoadDetail(roadId);
        
        redisTemplate.opsForValue().set(cacheKey, road, CACHE_TTL, TimeUnit.SECONDS);
        
        return road;
    }
    
    // 清除缓存
    public void clearCache(String province, String roadId) {
        String cacheKey = CACHE_PREFIX + province + ":road:" + roadId;
        redisTemplate.delete(cacheKey);
    }
    
    // 批量清除缓存
    public void clearCacheByPattern(String pattern) {
        Set<String> keys = redisTemplate.keys(CACHE_PREFIX + pattern);
        if (keys != null && !keys.isEmpty()) {
            redisTemplate.delete(keys);
        }
    }
}
```

---

## 5. 定位与桩号换算算法

### 5.1 算法原理

#### 5.1.1 核心问题分析

```
问题描述:
给定一个经纬度坐标点 P(lng, lat)，需要找到最近的道路，
并计算该点在道路上的桩号位置。

输入:  P(lng, lat) - 待查询点坐标
输出:  (road_code, mileage, direction) - 道路编码、桩号、方向

核心步骤:
1. 空间索引查询 - 快速定位候选路段
2. 最近路段计算 - 计算点到各路段的距离
3. 桩号插值计算 - 根据投影位置计算桩号
```

#### 5.1.2 算法流程图

```
┌─────────────────────────────────────────────────────────────┐
│                    经纬度转桩号算法流程                       │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  输入: 经纬度坐标 P(lng, lat)                                │
│                      │                                       │
│                      ▼                                       │
│  ┌─────────────────────────────────────┐                    │
│  │ 1. 空间索引查询                      │                    │
│  │    - 计算查询范围(半径R)              │                    │
│  │    - 使用R-tree索引查询候选路段       │                    │
│  │    - 返回N个最近路段                  │                    │
│  └─────────────────────────────────────┘                    │
│                      │                                       │
│                      ▼                                       │
│  ┌─────────────────────────────────────┐                    │
│  │ 2. 最近路段计算                      │                    │
│  │    - 计算点到各路段的最短距离         │                    │
│  │    - 使用海伦公式计算垂足位置         │                    │
│  │    - 确定最近路段和投影点             │                    │
│  └─────────────────────────────────────┘                    │
│                      │                                       │
│                      ▼                                       │
│  ┌─────────────────────────────────────┐                    │
│  │ 3. 桩号插值计算                      │                    │
│  │    - 计算投影点在线段上的比例         │                    │
│  │    - 根据比例插值计算桩号             │                    │
│  │    - 判断行驶方向(上行/下行)          │                    │
│  └─────────────────────────────────────┘                    │
│                      │                                       │
│                      ▼                                       │
│  输出: (road_code, mileage, direction, offset)               │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### 5.2 核心算法实现

#### 5.2.1 空间索引查询

```java
// 空间索引服务
@Service
public class SpatialIndexService {
    @Autowired
    private JdbcTemplate jdbcTemplate;
    
    private STRtree spatialIndex;
    private boolean indexBuilt = false;
    
    // 构建空间索引
    @PostConstruct
    public void buildIndex() {
        spatialIndex = new STRtree();
        
        String sql = "SELECT section_id, road_code, start_mileage, end_mileage, " +
                     "ST_AsText(geometry) as wkt FROM road_sections";
        
        List<RoadSectionIndex> sections = jdbcTemplate.query(sql, (rs, rowNum) -> {
            RoadSectionIndex section = new RoadSectionIndex();
            section.setSectionId(rs.getString("section_id"));
            section.setRoadCode(rs.getString("road_code"));
            section.setStartMileage(rs.getDouble("start_mileage"));
            section.setEndMileage(rs.getDouble("end_mileage"));
            section.setGeometry(parseWKT(rs.getString("wkt")));
            return section;
        });
        
        for (RoadSectionIndex section : sections) {
            Envelope envelope = section.getGeometry().getEnvelopeInternal();
            spatialIndex.insert(envelope, section);
        }
        
        spatialIndex.build();
        indexBuilt = true;
    }
    
    // 查询候选路段
    public List<RoadSectionIndex> queryCandidateSections(double lng, double lat, double radius) {
        if (!indexBuilt) {
            throw new IllegalStateException("空间索引未构建完成");
        }
        
        // 计算查询范围
        double[] bbox = calculateBoundingBox(lng, lat, radius);
        Envelope queryEnv = new Envelope(bbox[0], bbox[2], bbox[1], bbox[3]);
        
        @SuppressWarnings("unchecked")
        List<RoadSectionIndex> candidates = spatialIndex.query(queryEnv);
        
        return candidates;
    }
    
    // 计算经纬度范围
    private double[] calculateBoundingBox(double lng, double lat, double radius) {
        // 1度纬度约等于111195米
        double latDelta = radius / 111195.0;
        // 1度经度约等于111195 * cos(lat)米
        double lngDelta = radius / (111195.0 * Math.cos(Math.toRadians(lat)));
        
        return new double[] {
            lng - lngDelta,  // minLng
            lat - latDelta,  // minLat
            lng + lngDelta,  // maxLng
            lat + latDelta   // maxLat
        };
    }
}
```

#### 5.2.2 最近路段计算

```java
// 最近路段计算服务
@Service
public class NearestSectionService {
    
    private static final GeometryFactory geometryFactory = new GeometryFactory();
    
    // 计算最近路段
    public NearestSectionResult findNearestSection(double lng, double lat, 
            List<RoadSectionIndex> candidates) {
        
        Point queryPoint = geometryFactory.createPoint(new Coordinate(lng, lat));
        NearestSectionResult nearest = null;
        double minDistance = Double.MAX_VALUE;
        
        for (RoadSectionIndex section : candidates) {
            LineString line = (LineString) section.getGeometry();
            
            // 计算点到线段的距离
            double distance = queryPoint.distance(line);
            
            if (distance < minDistance) {
                minDistance = distance;
                
                // 计算投影点
                Coordinate projection = calculateProjection(queryPoint.getCoordinate(), line);
                
                nearest = new NearestSectionResult();
                nearest.setSection(section);
                nearest.setDistance(distance);
                nearest.setProjection(projection);
                nearest.setProjectionPoint(geometryFactory.createPoint(projection));
            }
        }
        
        return nearest;
    }
    
    // 计算点在直线上的投影
    private Coordinate calculateProjection(Coordinate point, LineString line) {
        Coordinate[] coords = line.getCoordinates();
        
        double minDist = Double.MAX_VALUE;
        Coordinate bestProjection = null;
        
        // 遍历所有线段
        for (int i = 0; i < coords.length - 1; i++) {
            Coordinate a = coords[i];
            Coordinate b = coords[i + 1];
            
            Coordinate projection = projectPointToSegment(point, a, b);
            double dist = point.distance(projection);
            
            if (dist < minDist) {
                minDist = dist;
                bestProjection = projection;
            }
        }
        
        return bestProjection;
    }
    
    // 点到线段的投影
    private Coordinate projectPointToSegment(Coordinate p, Coordinate a, Coordinate b) {
        double abx = b.x - a.x;
        double aby = b.y - a.y;
        double apx = p.x - a.x;
        double apy = p.y - a.y;
        
        double ab2 = abx * abx + aby * aby;
        
        if (ab2 == 0) {
            return a; // a和b重合
        }
        
        double t = (apx * abx + apy * aby) / ab2;
        
        if (t < 0) {
            return a; // 投影在线段起点外
        } else if (t > 1) {
            return b; // 投影在线段终点外
        }
        
        return new Coordinate(a.x + t * abx, a.y + t * aby);
    }
}
```

#### 5.2.3 桩号插值计算

```java
// 桩号计算服务
@Service
public class MileageCalculationService {
    
    private static final GeometryFactory geometryFactory = new GeometryFactory();
    
    // 计算桩号
    public MileageResult calculateMileage(NearestSectionResult nearest) {
        RoadSectionIndex section = nearest.getSection();
        Coordinate projection = nearest.getProjection();
        LineString line = (LineString) section.getGeometry();
        
        // 计算投影点在线路上的累积距离比例
        double ratio = calculateDistanceRatio(line, projection);
        
        // 插值计算桩号
        double mileage = section.getStartMileage() + 
            ratio * (section.getEndMileage() - section.getStartMileage());
        
        // 判断方向
        String direction = determineDirection(line, projection);
        
        // 计算横向偏移距离
        double offset = calculateOffset(line, projection);
        
        MileageResult result = new MileageResult();
        result.setRoadCode(section.getRoadCode());
        result.setMileage(mileage);
        result.setFormattedMileage(formatMileage(mileage));
        result.setDirection(direction);
        result.setOffset(offset);
        result.setSectionId(section.getSectionId());
        
        return result;
    }
    
    // 计算距离比例
    private double calculateDistanceRatio(LineString line, Coordinate projection) {
        Coordinate[] coords = line.getCoordinates();
        
        double totalLength = 0;
        double projectionLength = 0;
        boolean found = false;
        
        for (int i = 0; i < coords.length - 1; i++) {
            Coordinate a = coords[i];
            Coordinate b = coords[i + 1];
            double segmentLength = a.distance(b);
            
            if (!found) {
                // 检查投影点是否在当前线段上
                Coordinate proj = projectPointToSegment(projection, a, b);
                if (proj.equals(projection) || proj.distance(projection) < 1e-10) {
                    projectionLength += a.distance(proj);
                    found = true;
                } else {
                    projectionLength += segmentLength;
                }
            }
            
            totalLength += segmentLength;
        }
        
        return totalLength > 0 ? projectionLength / totalLength : 0;
    }
    
    // 判断方向
    private String determineDirection(LineString line, Coordinate projection) {
        Coordinate[] coords = line.getCoordinates();
        
        // 找到投影点所在的线段
        for (int i = 0; i < coords.length - 1; i++) {
            Coordinate a = coords[i];
            Coordinate b = coords[i + 1];
            Coordinate proj = projectPointToSegment(projection, a, b);
            
            if (proj.equals(projection) || proj.distance(projection) < 1e-10) {
                // 根据经纬度变化判断方向
                double deltaLng = b.x - a.x;
                double deltaLat = b.y - a.y;
                
                // 假设经度增加为下行方向
                if (deltaLng > 0) {
                    return "下行";
                } else {
                    return "上行";
                }
            }
        }
        
        return "未知";
    }
    
    // 计算横向偏移
    private double calculateOffset(LineString line, Coordinate projection) {
        Point projPoint = geometryFactory.createPoint(projection);
        return projPoint.distance(line);
    }
    
    // 格式化桩号
    private String formatMileage(double mileage) {
        int km = (int) mileage;
        int m = (int) ((mileage - km) * 1000);
        return String.format("K%d+%03d", km, m);
    }
    
    private Coordinate projectPointToSegment(Coordinate p, Coordinate a, Coordinate b) {
        double abx = b.x - a.x;
        double aby = b.y - a.y;
        double apx = p.x - a.x;
        double apy = p.y - a.y;
        
        double ab2 = abx * abx + aby * aby;
        
        if (ab2 == 0) {
            return a;
        }
        
        double t = (apx * abx + apy * aby) / ab2;
        
        if (t < 0) {
            return a;
        } else if (t > 1) {
            return b;
        }
        
        return new Coordinate(a.x + t * abx, a.y + t * aby);
    }
}
```

### 5.3 完整服务接口

```java
// 桩号换算服务
@Service
public class CoordinateToMileageService {
    @Autowired
    private SpatialIndexService spatialIndexService;
    
    @Autowired
    private NearestSectionService nearestSectionService;
    
    @Autowired
    private MileageCalculationService mileageCalculationService;
    
    // 搜索半径(米)
    private static final double SEARCH_RADIUS = 100;
    
    /**
     * 经纬度转桩号
     * @param lng 经度
     * @param lat 纬度
     * @return 桩号结果
     */
    public MileageResult convert(double lng, double lat) {
        // 1. 查询候选路段
        List<RoadSectionIndex> candidates = 
            spatialIndexService.queryCandidateSections(lng, lat, SEARCH_RADIUS);
        
        if (candidates.isEmpty()) {
            throw new NotFoundException("未找到附近的道路");
        }
        
        // 2. 计算最近路段
        NearestSectionResult nearest = 
            nearestSectionService.findNearestSection(lng, lat, candidates);
        
        if (nearest == null) {
            throw new NotFoundException("未找到最近路段");
        }
        
        // 3. 计算桩号
        return mileageCalculationService.calculateMileage(nearest);
    }
    
    /**
     * 批量转换
     */
    public List<MileageResult> convertBatch(List<Coordinate> coordinates) {
        return coordinates.stream()
            .map(c -> convert(c.x, c.y))
            .collect(Collectors.toList());
    }
}

// 桩号转经纬度服务
@Service
public class MileageToCoordinateService {
    @Autowired
    private JdbcTemplate jdbcTemplate;
    
    /**
     * 桩号转经纬度
     * @param roadCode 道路编码
     * @param mileage 桩号
     * @return 经纬度坐标
     */
    public Coordinate convert(String roadCode, double mileage) {
        // 查询包含该桩号的路段
        String sql = "SELECT section_id, start_mileage, end_mileage, " +
                     "ST_AsText(geometry) as wkt FROM road_sections " +
                     "WHERE road_code = ? AND start_mileage <= ? AND end_mileage >= ?";
        
        RoadSectionIndex section = jdbcTemplate.queryForObject(sql, 
            new Object[]{roadCode, mileage, mileage},
            (rs, rowNum) -> {
                RoadSectionIndex s = new RoadSectionIndex();
                s.setSectionId(rs.getString("section_id"));
                s.setStartMileage(rs.getDouble("start_mileage"));
                s.setEndMileage(rs.getDouble("end_mileage"));
                s.setGeometry(parseWKT(rs.getString("wkt")));
                return s;
            });
        
        if (section == null) {
            throw new NotFoundException("未找到对应路段");
        }
        
        // 计算比例
        double ratio = (mileage - section.getStartMileage()) / 
            (section.getEndMileage() - section.getStartMileage());
        
        // 在线路上插值
        return interpolateOnLine((LineString) section.getGeometry(), ratio);
    }
    
    private Coordinate interpolateOnLine(LineString line, double ratio) {
        Coordinate[] coords = line.getCoordinates();
        
        // 计算总长度
        double totalLength = 0;
        double[] segmentLengths = new double[coords.length - 1];
        for (int i = 0; i < coords.length - 1; i++) {
            segmentLengths[i] = coords[i].distance(coords[i + 1]);
            totalLength += segmentLengths[i];
        }
        
        // 计算目标长度
        double targetLength = totalLength * ratio;
        
        // 找到目标点所在的线段
        double currentLength = 0;
        for (int i = 0; i < coords.length - 1; i++) {
            if (currentLength + segmentLengths[i] >= targetLength) {
                // 在该线段上插值
                double segmentRatio = (targetLength - currentLength) / segmentLengths[i];
                double x = coords[i].x + segmentRatio * (coords[i + 1].x - coords[i].x);
                double y = coords[i].y + segmentRatio * (coords[i + 1].y - coords[i].y);
                return new Coordinate(x, y);
            }
            currentLength += segmentLengths[i];
        }
        
        return coords[coords.length - 1];
    }
}
```

### 5.4 算法性能优化

```java
// 性能优化配置
@Configuration
public class SpatialIndexConfig {
    
    // 空间索引更新定时任务
    @Scheduled(cron = "0 0 2 * * ?") // 每天凌晨2点更新
    public void rebuildSpatialIndex() {
        // 重建空间索引
    }
    
    // 缓存配置
    @Bean
    public CacheManager cacheManager() {
        CaffeineCacheManager cacheManager = new CaffeineCacheManager();
        cacheManager.setCaffeine(Caffeine.newBuilder()
            .maximumSize(10000)
            .expireAfterWrite(1, TimeUnit.HOURS));
        return cacheManager;
    }
}

// 性能监控
@Component
public class MileageServiceMetrics {
    private final MeterRegistry meterRegistry;
    private final Counter requestCounter;
    private final Timer responseTimer;
    
    public MileageServiceMetrics(MeterRegistry meterRegistry) {
        this.meterRegistry = meterRegistry;
        this.requestCounter = Counter.builder("mileage.requests")
            .description("桩号换算请求次数")
            .register(meterRegistry);
        this.responseTimer = Timer.builder("mileage.response.time")
            .description("桩号换算响应时间")
            .register(meterRegistry);
    }
    
    public void recordRequest() {
        requestCounter.increment();
    }
    
    public void recordResponseTime(long millis) {
        responseTimer.record(millis, TimeUnit.MILLISECONDS);
    }
}
```



---

## 6. 道路数据模型设计

### 6.1 实体关系图

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           道路数据模型ER图                                   │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│   ┌──────────────┐         ┌──────────────┐         ┌──────────────┐       │
│   │   道路主表    │         │   道路路段表  │         │   道路档案表  │       │
│   │   road       │1      * │ road_section │1      1 │road_archive  │       │
│   │──────────────│◄────────│──────────────│◄────────│──────────────│       │
│   │ road_id (PK) │         │section_id(PK)│         │archive_id(PK)│       │
│   │ road_code    │         │ road_id (FK) │         │ road_id (FK) │       │
│   │ road_name    │         │start_mileage │         │ build_date   │       │
│   │ road_type    │         │ end_mileage  │         │design_params │       │
│   │ admin_dept   │         │ direction    │         │ pavement_info│       │
│   │ geometry     │         │ lane_count   │         │ maintain_hist│       │
│   └──────────────┘         │ geometry     │         └──────────────┘       │
│                            └──────────────┘                                 │
│                                   │                                          │
│                                   │ 1                                         │
│                                   │                                           │
│                                   ▼ *                                        │
│                            ┌──────────────┐                                 │
│                            │   病害记录表  │                                 │
│                            │   disease    │                                 │
│                            │──────────────│                                 │
│                            │disease_id(PK)│                                 │
│                            │section_id(FK)│                                 │
│                            │ disease_type │                                 │
│                            │  severity    │                                 │
│                            │   location   │                                 │
│                            │   photos     │                                 │
│                            └──────────────┘                                 │
│                                                                              │
│   ┌──────────────┐         ┌──────────────┐         ┌──────────────┐       │
│   │   养护单位表  │         │   检测记录表  │         │   交通量表    │       │
│   │maintain_unit │         │  inspection  │         │   traffic    │       │
│   │──────────────│         │──────────────│         │──────────────│       │
│   │ unit_id (PK) │         │inspect_id(PK)│         │traffic_id(PK)│       │
│   │ unit_name    │         │ road_id (FK) │         │ road_id (FK) │       │
│   │ contact_info │         │ inspect_date │         │ record_date  │       │
│   │ 资质等级     │         │   pci/rqi    │         │  vehicle_count│      │
│   └──────────────┘         └──────────────┘         └──────────────┘       │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 6.2 实体详细设计

#### 6.2.1 道路主表 (road)

```java
@Entity
@Table(name = "road", indexes = {
    @Index(name = "idx_road_code", columnList = "road_code"),
    @Index(name = "idx_road_type", columnList = "road_type"),
    @Index(name = "idx_admin_dept", columnList = "admin_dept")
})
@Data
public class Road {
    
    @Id
    @Column(name = "road_id", length = 32)
    private String roadId;
    
    @Column(name = "road_code", length = 20, nullable = false)
    private String roadCode;
    
    @Column(name = "road_name", length = 100, nullable = false)
    private String roadName;
    
    @Column(name = "road_alias", length = 200)
    private String roadAlias;
    
    @Enumerated(EnumType.STRING)
    @Column(name = "road_type", length = 20, nullable = false)
    private RoadType roadType;
    
    @Enumerated(EnumType.STRING)
    @Column(name = "road_level", length = 20)
    private RoadLevel roadLevel;
    
    @Column(name = "admin_province", length = 50)
    private String adminProvince;
    
    @Column(name = "admin_city", length = 50)
    private String adminCity;
    
    @Column(name = "admin_district", length = 50)
    private String adminDistrict;
    
    @Column(name = "admin_dept", length = 100)
    private String adminDept;
    
    @Column(name = "start_point", length = 100)
    private String startPoint;
    
    @Column(name = "end_point", length = 100)
    private String endPoint;
    
    @Column(name = "total_length", precision = 10, scale = 3)
    private BigDecimal totalLength;
    
    @Column(name = "design_speed")
    private Integer designSpeed;
    
    @Column(name = "lane_count")
    private Integer laneCount;
    
    @Column(name = "pavement_type", length = 50)
    private String pavementType;
    
    @Column(name = "build_date")
    private LocalDate buildDate;
    
    @Column(name = "rebuild_date")
    private LocalDate rebuildDate;
    
    @Column(name = "status", length = 20)
    private String status;
    
    @Column(name = "data_source", length = 50)
    private String dataSource;
    
    @Column(name = "create_time")
    private LocalDateTime createTime;
    
    @Column(name = "update_time")
    private LocalDateTime updateTime;
    
    // 空间字段 - 道路中心线
    @Column(name = "geometry", columnDefinition = "geometry(LineString, 4326)")
    private LineString geometry;
}

// 道路类型枚举
public enum RoadType {
    NATIONAL_HIGHWAY("国省干线"),
    MUNICIPAL("市政道路"),
    RURAL("农村公路"),
    EXPRESSWAY("高速公路"),
    OTHER("其他");
    
    private final String description;
    
    RoadType(String description) {
        this.description = description;
    }
}

// 道路等级枚举
public enum RoadLevel {
    EXPRESSWAY("快速路"),
    ARTERIAL("主干路"),
    COLLECTOR("次干路"),
    LOCAL("支路"),
    HIGHWAY_CLASS1("一级公路"),
    HIGHWAY_CLASS2("二级公路"),
    HIGHWAY_CLASS3("三级公路"),
    HIGHWAY_CLASS4("四级公路");
    
    private final String description;
    
    RoadLevel(String description) {
        this.description = description;
    }
}
```

#### 6.2.2 道路路段表 (road_section)

```java
@Entity
@Table(name = "road_section", indexes = {
    @Index(name = "idx_section_road", columnList = "road_id"),
    @Index(name = "idx_section_mileage", columnList = "road_id, start_mileage, end_mileage"),
    @Index(name = "idx_section_geom", columnList = "geometry")
})
@Data
public class RoadSection {
    
    @Id
    @Column(name = "section_id", length = 32)
    private String sectionId;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "road_id", nullable = false)
    private Road road;
    
    @Column(name = "section_code", length = 32)
    private String sectionCode;
    
    @Column(name = "section_name", length = 100)
    private String sectionName;
    
    @Column(name = "start_mileage", precision = 10, scale = 3, nullable = false)
    private BigDecimal startMileage;
    
    @Column(name = "end_mileage", precision = 10, scale = 3, nullable = false)
    private BigDecimal endMileage;
    
    @Column(name = "length", precision = 10, scale = 3)
    private BigDecimal length;
    
    @Column(name = "direction", length = 10)
    private String direction;
    
    @Column(name = "lane_count")
    private Integer laneCount;
    
    @Column(name = "lane_width", precision = 5, scale = 2)
    private BigDecimal laneWidth;
    
    @Column(name = "shoulder_width", precision = 5, scale = 2)
    private BigDecimal shoulderWidth;
    
    @Column(name = "median_width", precision = 5, scale = 2)
    private BigDecimal medianWidth;
    
    @Column(name = "pavement_structure", length = 200)
    private String pavementStructure;
    
    @Column(name = "surface_layer", length = 50)
    private String surfaceLayer;
    
    @Column(name = "middle_layer", length = 50)
    private String middleLayer;
    
    @Column(name = "bottom_layer", length = 50)
    private String bottomLayer;
    
    @Column(name = "base_course", length = 50)
    private String baseCourse;
    
    @Column(name = "subbase", length = 50)
    private String subbase;
    
    @Column(name = "build_date")
    private LocalDate buildDate;
    
    @Column(name = "last_maintain_date")
    private LocalDate lastMaintainDate;
    
    @Column(name = "pci", precision = 5, scale = 2)
    private BigDecimal pci; // 路面状况指数
    
    @Column(name = "rqi", precision = 5, scale = 2)
    private BigDecimal rqi; // 行驶质量指数
    
    @Column(name = "rdi", precision = 5, scale = 2)
    private BigDecimal rdi; // 车辙深度指数
    
    @Column(name = "pssi", precision = 5, scale = 2)
    private BigDecimal pssi; // 结构强度指数
    
    @Column(name = "status", length = 20)
    private String status;
    
    @Column(name = "create_time")
    private LocalDateTime createTime;
    
    @Column(name = "update_time")
    private LocalDateTime updateTime;
    
    // 空间字段 - 路段几何
    @Column(name = "geometry", columnDefinition = "geometry(LineString, 4326)")
    private LineString geometry;
}
```

#### 6.2.3 道路档案表 (road_archive)

```java
@Entity
@Table(name = "road_archive")
@Data
public class RoadArchive {
    
    @Id
    @Column(name = "archive_id", length = 32)
    private String archiveId;
    
    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "road_id", nullable = false)
    private Road road;
    
    // 建设信息
    @Embedded
    private ConstructionInfo construction;
    
    // 设计信息
    @Embedded
    private DesignInfo design;
    
    // 路面信息
    @Embedded
    private PavementInfo pavement;
    
    // 养护历史
    @OneToMany(mappedBy = "archive", cascade = CascadeType.ALL, fetch = FetchType.LAZY)
    @OrderBy("maintainDate DESC")
    private List<MaintainRecord> maintainHistory;
    
    // 交通量历史
    @OneToMany(mappedBy = "archive", cascade = CascadeType.ALL, fetch = FetchType.LAZY)
    @OrderBy("recordDate DESC")
    private List<TrafficRecord> trafficHistory;
    
    @Column(name = "create_time")
    private LocalDateTime createTime;
    
    @Column(name = "update_time")
    private LocalDateTime updateTime;
}

@Embeddable
@Data
public class ConstructionInfo {
    
    @Column(name = "build_date")
    private LocalDate buildDate;
    
    @Column(name = "build_unit", length = 100)
    private String buildUnit;
    
    @Column(name = "design_unit", length = 100)
    private String designUnit;
    
    @Column(name = "construction_unit", length = 100)
    private String constructionUnit;
    
    @Column(name = "supervision_unit", length = 100)
    private String supervisionUnit;
    
    @Column(name = "investment", precision = 15, scale = 2)
    private BigDecimal investment;
    
    @Column(name = "contract_period")
    private Integer contractPeriod;
    
    @Column(name = "actual_period")
    private Integer actualPeriod;
    
    @Column(name = "quality_grade", length = 20)
    private String qualityGrade;
}

@Embeddable
@Data
public class DesignInfo {
    
    @Column(name = "design_speed")
    private Integer designSpeed;
    
    @Column(name = "design_axle_load", length = 20)
    private String designAxleLoad;
    
    @Column(name = "design_traffic_volume")
    private Integer designTrafficVolume;
    
    @Column(name = "lane_count")
    private Integer laneCount;
    
    @Column(name = "lane_width", precision = 5, scale = 2)
    private BigDecimal laneWidth;
    
    @Column(name = "cross_slope", precision = 5, scale = 2)
    private BigDecimal crossSlope;
    
    @Column(name = "longitudinal_slope", precision = 5, scale = 2)
    private BigDecimal longitudinalSlope;
    
    @Column(name = "min_curve_radius", precision = 10, scale = 2)
    private BigDecimal minCurveRadius;
    
    @Column(name = "max_longitudinal_slope", precision = 5, scale = 2)
    private BigDecimal maxLongitudinalSlope;
}

@Embeddable
@Data
public class PavementInfo {
    
    @Column(name = "structure_type", length = 50)
    private String structureType;
    
    @Column(name = "surface_layer", length = 50)
    private String surfaceLayer;
    
    @Column(name = "surface_thickness", precision = 5, scale = 1)
    private BigDecimal surfaceThickness;
    
    @Column(name = "middle_layer", length = 50)
    private String middleLayer;
    
    @Column(name = "middle_thickness", precision = 5, scale = 1)
    private BigDecimal middleThickness;
    
    @Column(name = "bottom_layer", length = 50)
    private String bottomLayer;
    
    @Column(name = "bottom_thickness", precision = 5, scale = 1)
    private BigDecimal bottomThickness;
    
    @Column(name = "base_course", length = 50)
    private String baseCourse;
    
    @Column(name = "base_thickness", precision = 5, scale = 1)
    private BigDecimal baseThickness;
    
    @Column(name = "subbase", length = 50)
    private String subbase;
    
    @Column(name = "subbase_thickness", precision = 5, scale = 1)
    private BigDecimal subbaseThickness;
}
```

#### 6.2.4 病害记录表 (disease)

```java
@Entity
@Table(name = "disease", indexes = {
    @Index(name = "idx_disease_section", columnList = "section_id"),
    @Index(name = "idx_disease_type", columnList = "disease_type"),
    @Index(name = "idx_disease_date", columnList = "discover_date"),
    @Index(name = "idx_disease_status", columnList = "status")
})
@Data
public class Disease {
    
    @Id
    @Column(name = "disease_id", length = 32)
    private String diseaseId;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "section_id", nullable = false)
    private RoadSection section;
    
    @Column(name = "disease_code", length = 32)
    private String diseaseCode;
    
    @Enumerated(EnumType.STRING)
    @Column(name = "disease_type", length = 30, nullable = false)
    private DiseaseType diseaseType;
    
    @Column(name = "disease_name", length = 50)
    private String diseaseName;
    
    @Enumerated(EnumType.STRING)
    @Column(name = "severity", length = 10)
    private SeverityLevel severity;
    
    @Column(name = "start_mileage", precision = 10, scale = 3)
    private BigDecimal startMileage;
    
    @Column(name = "end_mileage", precision = 10, scale = 3)
    private BigDecimal endMileage;
    
    @Column(name = "lane_position", length = 20)
    private String lanePosition;
    
    @Column(name = "area", precision = 10, scale = 2)
    private BigDecimal area;
    
    @Column(name = "length", precision = 10, scale = 2)
    private BigDecimal length;
    
    @Column(name = "width", precision = 5, scale = 2)
    private BigDecimal width;
    
    @Column(name = "depth", precision = 5, scale = 2)
    private BigDecimal depth;
    
    @Column(name = "quantity", precision = 10, scale = 2)
    private BigDecimal quantity;
    
    @Column(name = "unit", length = 10)
    private String unit;
    
    @Column(name = "discover_date")
    private LocalDate discoverDate;
    
    @Column(name = "discoverer", length = 50)
    private String discoverer;
    
    @Column(name = "discover_method", length = 20)
    private String discoverMethod;
    
    @Column(name = "description", length = 500)
    private String description;
    
    @Column(name = "cause_analysis", length = 500)
    private String causeAnalysis;
    
    @Column(name = "suggestion", length = 500)
    private String suggestion;
    
    @Enumerated(EnumType.STRING)
    @Column(name = "status", length = 20)
    private DiseaseStatus status;
    
    @Column(name = "repair_date")
    private LocalDate repairDate;
    
    @Column(name = "repair_method", length = 100)
    private String repairMethod;
    
    @Column(name = "repair_cost", precision = 12, scale = 2)
    private BigDecimal repairCost;
    
    @Column(name = "repair_unit", length = 100)
    private String repairUnit;
    
    @Column(name = "longitude", precision = 12, scale = 8)
    private BigDecimal longitude;
    
    @Column(name = "latitude", precision = 12, scale = 8)
    private BigDecimal latitude;
    
    @Column(name = "photos", length = 1000)
    private String photos; // JSON数组存储图片URL
    
    @Column(name = "create_time")
    private LocalDateTime createTime;
    
    @Column(name = "update_time")
    private LocalDateTime updateTime;
    
    // 空间字段 - 病害位置
    @Column(name = "geometry", columnDefinition = "geometry(Point, 4326)")
    private Point geometry;
}

// 病害类型枚举
public enum DiseaseType {
    CRACK_ALLIGATOR("龟裂"),
    CRACK_BLOCK("块状裂缝"),
    CRACK_LONGITUDINAL("纵向裂缝"),
    CRACK_TRANSVERSE("横向裂缝"),
    DEFORMATION_RUTTING("车辙"),
    DEFORMATION_WAVE("波浪拥包"),
    DEFORMATION_SINKING("沉陷"),
    SURFACE_LOOSENING("松散"),
    SURFACE_POTHOLE("坑槽"),
    SURFACE_BLEEDING("泛油"),
    SURFACE_POLISHING("磨光"),
    SURFACE_PATCHING("修补损坏"),
    OTHER("其他");
    
    private final String description;
    
    DiseaseType(String description) {
        this.description = description;
    }
}

// 严重程度枚举
public enum SeverityLevel {
    LIGHT("轻度"),
    MEDIUM("中度"),
    SEVERE("重度");
    
    private final String description;
    
    SeverityLevel(String description) {
        this.description = description;
    }
}

// 病害状态枚举
public enum DiseaseStatus {
    DISCOVERED("已发现"),
    REPORTED("已上报"),
    ASSIGNED("已分派"),
    PROCESSING("处理中"),
    REPAIRED("已修复"),
    VERIFIED("已验收"),
    CLOSED("已关闭");
    
    private final String description;
    
    DiseaseStatus(String description) {
        this.description = description;
    }
}
```

#### 6.2.5 养护记录表 (maintain_record)

```java
@Entity
@Table(name = "maintain_record")
@Data
public class MaintainRecord {
    
    @Id
    @Column(name = "record_id", length = 32)
    private String recordId;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "archive_id")
    private RoadArchive archive;
    
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "section_id")
    private RoadSection section;
    
    @Column(name = "maintain_date")
    private LocalDate maintainDate;
    
    @Enumerated(EnumType.STRING)
    @Column(name = "maintain_type", length = 30)
    private MaintainType maintainType;
    
    @Column(name = "maintain_content", length = 500)
    private String maintainContent;
    
    @Column(name = "start_mileage", precision = 10, scale = 3)
    private BigDecimal startMileage;
    
    @Column(name = "end_mileage", precision = 10, scale = 3)
    private BigDecimal endMileage;
    
    @Column(name = "length", precision = 10, scale = 3)
    private BigDecimal length;
    
    @Column(name = "area", precision = 10, scale = 2)
    private BigDecimal area;
    
    @Column(name = "maintain_unit", length = 100)
    private String maintainUnit;
    
    @Column(name = "cost", precision = 12, scale = 2)
    private BigDecimal cost;
    
    @Column(name = "supervision_unit", length = 100)
    private String supervisionUnit;
    
    @Column(name = "quality_grade", length = 20)
    private String qualityGrade;
    
    @Column(name = "before_pci", precision = 5, scale = 2)
    private BigDecimal beforePci;
    
    @Column(name = "after_pci", precision = 5, scale = 2)
    private BigDecimal afterPci;
    
    @Column(name = "photos", length = 1000)
    private String photos;
    
    @Column(name = "remark", length = 500)
    private String remark;
    
    @Column(name = "create_time")
    private LocalDateTime createTime;
}

// 养护类型枚举
public enum MaintainType {
    DAILY("日常养护"),
    MINOR_REPAIR("小修保养"),
    MEDIUM_REPAIR("中修工程"),
    MAJOR_REPAIR("大修工程"),
    REHABILITATION("改建工程"),
    PREVENTIVE("预防性养护"),
    EMERGENCY("应急抢险");
    
    private final String description;
    
    MaintainType(String description) {
        this.description = description;
    }
}
```



---

## 7. 数据库Schema设计

### 7.1 PostgreSQL + PostGIS 数据库设计

#### 7.1.1 数据库初始化脚本

```sql
-- ============================================================
-- 道路养护智能巡检APP数据库Schema
-- 数据库: PostgreSQL 14+ with PostGIS 3.0+
-- ============================================================

-- 创建数据库
CREATE DATABASE road_maintenance_db 
    WITH ENCODING = 'UTF8' 
    LC_COLLATE = 'zh_CN.UTF-8' 
    LC_CTYPE = 'zh_CN.UTF-8';

-- 连接数据库
\c road_maintenance_db;

-- 启用PostGIS扩展
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;
CREATE EXTENSION IF NOT EXISTS pg_trgm;  -- 用于模糊搜索

-- 创建schema
CREATE SCHEMA IF NOT EXISTS road_data;
SET search_path TO road_data, public;

-- ============================================================
-- 1. 道路主表
-- ============================================================
CREATE TABLE road (
    road_id VARCHAR(32) PRIMARY KEY,
    road_code VARCHAR(20) NOT NULL,
    road_name VARCHAR(100) NOT NULL,
    road_alias VARCHAR(200),
    road_type VARCHAR(20) NOT NULL CHECK (road_type IN ('NATIONAL_HIGHWAY', 'MUNICIPAL', 'RURAL', 'EXPRESSWAY', 'OTHER')),
    road_level VARCHAR(20) CHECK (road_level IN ('EXPRESSWAY', 'ARTERIAL', 'COLLECTOR', 'LOCAL', 'HIGHWAY_CLASS1', 'HIGHWAY_CLASS2', 'HIGHWAY_CLASS3', 'HIGHWAY_CLASS4')),
    admin_province VARCHAR(50),
    admin_city VARCHAR(50),
    admin_district VARCHAR(50),
    admin_dept VARCHAR(100),
    start_point VARCHAR(100),
    end_point VARCHAR(100),
    total_length DECIMAL(10, 3),
    design_speed INTEGER,
    lane_count INTEGER,
    pavement_type VARCHAR(50),
    build_date DATE,
    rebuild_date DATE,
    status VARCHAR(20) DEFAULT 'ACTIVE',
    data_source VARCHAR(50),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    geometry GEOMETRY(LINESTRING, 4326),
    
    CONSTRAINT uk_road_code UNIQUE (road_code)
);

-- 创建索引
CREATE INDEX idx_road_code ON road(road_code);
CREATE INDEX idx_road_type ON road(road_type);
CREATE INDEX idx_road_level ON road(road_level);
CREATE INDEX idx_road_admin_dept ON road(admin_dept);
CREATE INDEX idx_road_admin_district ON road(admin_district);
CREATE INDEX idx_road_geometry ON road USING GIST(geometry);
CREATE INDEX idx_road_name_trgm ON road USING GIN(road_name gin_trgm_ops);

-- 添加注释
COMMENT ON TABLE road IS '道路主表';
COMMENT ON COLUMN road.road_id IS '道路ID，主键';
COMMENT ON COLUMN road.road_code IS '道路编码，如G104、S123等';
COMMENT ON COLUMN road.road_name IS '道路名称';
COMMENT ON COLUMN road.road_type IS '道路类型：国省干线/市政道路/农村公路/高速公路';
COMMENT ON COLUMN road.road_level IS '道路等级';
COMMENT ON COLUMN road.total_length IS '总长度(公里)';
COMMENT ON COLUMN road.geometry IS '道路中心线几何';

-- ============================================================
-- 2. 道路路段表
-- ============================================================
CREATE TABLE road_section (
    section_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id) ON DELETE CASCADE,
    section_code VARCHAR(32),
    section_name VARCHAR(100),
    start_mileage DECIMAL(10, 3) NOT NULL,
    end_mileage DECIMAL(10, 3) NOT NULL,
    length DECIMAL(10, 3),
    direction VARCHAR(10) CHECK (direction IN ('上行', '下行', '双向')),
    lane_count INTEGER,
    lane_width DECIMAL(5, 2),
    shoulder_width DECIMAL(5, 2),
    median_width DECIMAL(5, 2),
    pavement_structure VARCHAR(200),
    surface_layer VARCHAR(50),
    middle_layer VARCHAR(50),
    bottom_layer VARCHAR(50),
    base_course VARCHAR(50),
    subbase VARCHAR(50),
    build_date DATE,
    last_maintain_date DATE,
    pci DECIMAL(5, 2),
    rqi DECIMAL(5, 2),
    rdi DECIMAL(5, 2),
    pssi DECIMAL(5, 2),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    geometry GEOMETRY(LINESTRING, 4326),
    
    CONSTRAINT chk_mileage CHECK (end_mileage > start_mileage)
);

-- 创建索引
CREATE INDEX idx_section_road ON road_section(road_id);
CREATE INDEX idx_section_code ON road_section(section_code);
CREATE INDEX idx_section_mileage ON road_section(road_id, start_mileage, end_mileage);
CREATE INDEX idx_section_status ON road_section(status);
CREATE INDEX idx_section_geometry ON road_section USING GIST(geometry);

-- 创建空间索引用于快速桩号查询
CREATE INDEX idx_section_geom_gist ON road_section USING GIST(geometry);

-- 添加注释
COMMENT ON TABLE road_section IS '道路路段表';
COMMENT ON COLUMN road_section.section_id IS '路段ID，主键';
COMMENT ON COLUMN road_section.road_id IS '所属道路ID';
COMMENT ON COLUMN road_section.start_mileage IS '起点桩号';
COMMENT ON COLUMN road_section.end_mileage IS '终点桩号';
COMMENT ON COLUMN road_section.pci IS '路面状况指数(0-100)';
COMMENT ON COLUMN road_section.rqi IS '行驶质量指数(0-100)';
COMMENT ON COLUMN road_section.rdi IS '车辙深度指数(0-100)';
COMMENT ON COLUMN road_section.pssi IS '结构强度指数(0-100)';

-- ============================================================
-- 3. 道路档案表
-- ============================================================
CREATE TABLE road_archive (
    archive_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id) ON DELETE CASCADE,
    
    -- 建设信息
    build_date DATE,
    build_unit VARCHAR(100),
    design_unit VARCHAR(100),
    construction_unit VARCHAR(100),
    supervision_unit VARCHAR(100),
    investment DECIMAL(15, 2),
    contract_period INTEGER,
    actual_period INTEGER,
    quality_grade VARCHAR(20),
    
    -- 设计信息
    design_speed INTEGER,
    design_axle_load VARCHAR(20),
    design_traffic_volume INTEGER,
    lane_count INTEGER,
    lane_width DECIMAL(5, 2),
    cross_slope DECIMAL(5, 2),
    longitudinal_slope DECIMAL(5, 2),
    min_curve_radius DECIMAL(10, 2),
    max_longitudinal_slope DECIMAL(5, 2),
    
    -- 路面信息
    structure_type VARCHAR(50),
    surface_layer VARCHAR(50),
    surface_thickness DECIMAL(5, 1),
    middle_layer VARCHAR(50),
    middle_thickness DECIMAL(5, 1),
    bottom_layer VARCHAR(50),
    bottom_thickness DECIMAL(5, 1),
    base_course VARCHAR(50),
    base_thickness DECIMAL(5, 1),
    subbase VARCHAR(50),
    subbase_thickness DECIMAL(5, 1),
    
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT uk_archive_road UNIQUE (road_id)
);

-- 创建索引
CREATE INDEX idx_archive_road ON road_archive(road_id);
CREATE INDEX idx_archive_build_date ON road_archive(build_date);

-- 添加注释
COMMENT ON TABLE road_archive IS '道路档案表';

-- ============================================================
-- 4. 养护记录表
-- ============================================================
CREATE TABLE maintain_record (
    record_id VARCHAR(32) PRIMARY KEY,
    archive_id VARCHAR(32) REFERENCES road_archive(archive_id),
    section_id VARCHAR(32) REFERENCES road_section(section_id),
    maintain_date DATE NOT NULL,
    maintain_type VARCHAR(30) CHECK (maintain_type IN ('DAILY', 'MINOR_REPAIR', 'MEDIUM_REPAIR', 'MAJOR_REPAIR', 'REHABILITATION', 'PREVENTIVE', 'EMERGENCY')),
    maintain_content VARCHAR(500),
    start_mileage DECIMAL(10, 3),
    end_mileage DECIMAL(10, 3),
    length DECIMAL(10, 3),
    area DECIMAL(10, 2),
    maintain_unit VARCHAR(100),
    cost DECIMAL(12, 2),
    supervision_unit VARCHAR(100),
    quality_grade VARCHAR(20),
    before_pci DECIMAL(5, 2),
    after_pci DECIMAL(5, 2),
    photos TEXT,
    remark VARCHAR(500),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_maintain_archive ON maintain_record(archive_id);
CREATE INDEX idx_maintain_section ON maintain_record(section_id);
CREATE INDEX idx_maintain_date ON maintain_record(maintain_date);
CREATE INDEX idx_maintain_type ON maintain_record(maintain_type);

-- 添加注释
COMMENT ON TABLE maintain_record IS '养护记录表';

-- ============================================================
-- 5. 病害记录表
-- ============================================================
CREATE TABLE disease (
    disease_id VARCHAR(32) PRIMARY KEY,
    section_id VARCHAR(32) NOT NULL REFERENCES road_section(section_id),
    disease_code VARCHAR(32),
    disease_type VARCHAR(30) NOT NULL CHECK (disease_type IN ('CRACK_ALLIGATOR', 'CRACK_BLOCK', 'CRACK_LONGITUDINAL', 'CRACK_TRANSVERSE', 'DEFORMATION_RUTTING', 'DEFORMATION_WAVE', 'DEFORMATION_SINKING', 'SURFACE_LOOSENING', 'SURFACE_POTHOLE', 'SURFACE_BLEEDING', 'SURFACE_POLISHING', 'SURFACE_PATCHING', 'OTHER')),
    disease_name VARCHAR(50),
    severity VARCHAR(10) CHECK (severity IN ('LIGHT', 'MEDIUM', 'SEVERE')),
    start_mileage DECIMAL(10, 3),
    end_mileage DECIMAL(10, 3),
    lane_position VARCHAR(20),
    area DECIMAL(10, 2),
    length DECIMAL(10, 2),
    width DECIMAL(5, 2),
    depth DECIMAL(5, 2),
    quantity DECIMAL(10, 2),
    unit VARCHAR(10),
    discover_date DATE NOT NULL,
    discoverer VARCHAR(50),
    discover_method VARCHAR(20),
    description VARCHAR(500),
    cause_analysis VARCHAR(500),
    suggestion VARCHAR(500),
    status VARCHAR(20) DEFAULT 'DISCOVERED' CHECK (status IN ('DISCOVERED', 'REPORTED', 'ASSIGNED', 'PROCESSING', 'REPAIRED', 'VERIFIED', 'CLOSED')),
    repair_date DATE,
    repair_method VARCHAR(100),
    repair_cost DECIMAL(12, 2),
    repair_unit VARCHAR(100),
    longitude DECIMAL(12, 8),
    latitude DECIMAL(12, 8),
    photos TEXT,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    geometry GEOMETRY(POINT, 4326)
);

-- 创建索引
CREATE INDEX idx_disease_section ON disease(section_id);
CREATE INDEX idx_disease_type ON disease(disease_type);
CREATE INDEX idx_disease_severity ON disease(severity);
CREATE INDEX idx_disease_discover_date ON disease(discover_date);
CREATE INDEX idx_disease_status ON disease(status);
CREATE INDEX idx_disease_geometry ON disease USING GIST(geometry);

-- 添加注释
COMMENT ON TABLE disease IS '病害记录表';
COMMENT ON COLUMN disease.disease_type IS '病害类型';
COMMENT ON COLUMN disease.severity IS '严重程度：轻度/中度/重度';
COMMENT ON COLUMN disease.status IS '状态：已发现/已上报/已分派/处理中/已修复/已验收/已关闭';

-- ============================================================
-- 6. 养护单位表
-- ============================================================
CREATE TABLE maintain_unit (
    unit_id VARCHAR(32) PRIMARY KEY,
    unit_code VARCHAR(32),
    unit_name VARCHAR(100) NOT NULL,
    unit_type VARCHAR(20) CHECK (unit_type IN ('ADMIN', 'MAINTAIN', 'SUPERVISION', 'CONSTRUCTION')),
    province VARCHAR(50),
    city VARCHAR(50),
    district VARCHAR(50),
    address VARCHAR(200),
    contact_person VARCHAR(50),
    contact_phone VARCHAR(20),
    emergency_phone VARCHAR(20),
    email VARCHAR(100),
    qualification_level VARCHAR(20),
    business_scope VARCHAR(500),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_unit_type ON maintain_unit(unit_type);
CREATE INDEX idx_unit_district ON maintain_unit(province, city, district);

-- 添加注释
COMMENT ON TABLE maintain_unit IS '养护单位表';

-- ============================================================
-- 7. 道路与养护单位关联表
-- ============================================================
CREATE TABLE road_maintain_unit (
    id SERIAL PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id) ON DELETE CASCADE,
    unit_id VARCHAR(32) NOT NULL REFERENCES maintain_unit(unit_id),
    unit_role VARCHAR(20) NOT NULL CHECK (unit_role IN ('ADMIN', 'MAINTAIN', 'SUPERVISION')),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20) DEFAULT 'ACTIVE',
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT uk_road_unit_role UNIQUE (road_id, unit_id, unit_role)
);

-- 创建索引
CREATE INDEX idx_rmu_road ON road_maintain_unit(road_id);
CREATE INDEX idx_rmu_unit ON road_maintain_unit(unit_id);

-- ============================================================
-- 8. 交通量记录表
-- ============================================================
CREATE TABLE traffic_record (
    record_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id),
    section_id VARCHAR(32) REFERENCES road_section(section_id),
    record_date DATE NOT NULL,
    station_name VARCHAR(100),
    station_mileage DECIMAL(10, 3),
    vehicle_count INTEGER,
    small_car_count INTEGER,
    medium_car_count INTEGER,
    large_car_count INTEGER,
    heavy_truck_count INTEGER,
    adt DECIMAL(10, 2),  -- 年平均日交通量
    aadt DECIMAL(10, 2), -- 调整年平均日交通量
    growth_rate DECIMAL(5, 2),
    congestion_index DECIMAL(5, 2),
    data_source VARCHAR(50),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_traffic_road ON traffic_record(road_id);
CREATE INDEX idx_traffic_section ON traffic_record(section_id);
CREATE INDEX idx_traffic_date ON traffic_record(record_date);

-- 添加注释
COMMENT ON TABLE traffic_record IS '交通量记录表';

-- ============================================================
-- 9. 检测记录表
-- ============================================================
CREATE TABLE inspection_record (
    record_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id),
    section_id VARCHAR(32) REFERENCES road_section(section_id),
    inspect_date DATE NOT NULL,
    inspect_type VARCHAR(20) CHECK (inspect_type IN ('ROUTINE', 'SPECIAL', 'EMERGENCY')),
    inspect_unit VARCHAR(100),
    inspect_method VARCHAR(50),
    pci DECIMAL(5, 2),
    rqi DECIMAL(5, 2),
    rdi DECIMAL(5, 2),
    pssi DECIMAL(5, 2),
    sri DECIMAL(5, 2),  -- 抗滑性能指数
    pbi DECIMAL(5, 2),  -- 路面跳车指数
    sci DECIMAL(5, 2),  -- 路基技术状况指数
    tci DECIMAL(5, 2),  -- 桥隧构造物技术状况指数
    mqi DECIMAL(5, 2),  -- 公路技术状况指数
    overall_grade VARCHAR(10),
    report_file VARCHAR(200),
    remark VARCHAR(500),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_inspection_road ON inspection_record(road_id);
CREATE INDEX idx_inspection_section ON inspection_record(section_id);
CREATE INDEX idx_inspection_date ON inspection_record(inspect_date);

-- 添加注释
COMMENT ON TABLE inspection_record IS '检测记录表';
COMMENT ON COLUMN inspection_record.mqi IS '公路技术状况指数(0-100)';

-- ============================================================
-- 10. 用户表
-- ============================================================
CREATE TABLE app_user (
    user_id VARCHAR(32) PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(100) NOT NULL,
    real_name VARCHAR(50),
    phone VARCHAR(20),
    email VARCHAR(100),
    id_card VARCHAR(18),
    department VARCHAR(100),
    unit_id VARCHAR(32) REFERENCES maintain_unit(unit_id),
    role VARCHAR(20) CHECK (role IN ('ADMIN', 'INSPECTOR', 'MAINTAINER', 'SUPERVISOR', 'VIEWER')),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    last_login_time TIMESTAMP,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_user_unit ON app_user(unit_id);
CREATE INDEX idx_user_role ON app_user(role);

-- ============================================================
-- 11. 操作日志表
-- ============================================================
CREATE TABLE operation_log (
    log_id BIGSERIAL PRIMARY KEY,
    user_id VARCHAR(32) REFERENCES app_user(user_id),
    operation_type VARCHAR(50) NOT NULL,
    operation_desc VARCHAR(200),
    target_table VARCHAR(50),
    target_id VARCHAR(32),
    old_value TEXT,
    new_value TEXT,
    ip_address VARCHAR(50),
    device_info VARCHAR(200),
    operation_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 创建索引
CREATE INDEX idx_log_user ON operation_log(user_id);
CREATE INDEX idx_log_type ON operation_log(operation_type);
CREATE INDEX idx_log_time ON operation_log(operation_time);

-- ============================================================
-- 创建触发器函数：自动更新update_time
-- ============================================================
CREATE OR REPLACE FUNCTION update_update_time()
RETURNS TRIGGER AS $$
BEGIN
    NEW.update_time = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 为需要自动更新update_time的表创建触发器
CREATE TRIGGER trg_road_update_time BEFORE UPDATE ON road
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_road_section_update_time BEFORE UPDATE ON road_section
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_road_archive_update_time BEFORE UPDATE ON road_archive
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_disease_update_time BEFORE UPDATE ON disease
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_maintain_unit_update_time BEFORE UPDATE ON maintain_unit
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_app_user_update_time BEFORE UPDATE ON app_user
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

-- ============================================================
-- 创建空间查询函数
-- ============================================================

-- 函数：根据经纬度查询最近路段
CREATE OR REPLACE FUNCTION find_nearest_section(
    p_lng DECIMAL(12, 8),
    p_lat DECIMAL(12, 8),
    p_radius INTEGER DEFAULT 100
)
RETURNS TABLE (
    section_id VARCHAR,
    road_id VARCHAR,
    road_code VARCHAR,
    road_name VARCHAR,
    start_mileage DECIMAL,
    end_mileage DECIMAL,
    direction VARCHAR,
    distance DECIMAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.section_id,
        s.road_id,
        r.road_code,
        r.road_name,
        s.start_mileage,
        s.end_mileage,
        s.direction,
        ST_Distance(
            s.geometry::geography,
            ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography
        )::DECIMAL as distance
    FROM road_section s
    JOIN road r ON s.road_id = r.road_id
    WHERE ST_DWithin(
        s.geometry::geography,
        ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography,
        p_radius
    )
    ORDER BY distance
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- 函数：根据桩号查询位置
CREATE OR REPLACE FUNCTION get_location_by_mileage(
    p_road_code VARCHAR,
    p_mileage DECIMAL
)
RETURNS TABLE (
    longitude DECIMAL,
    latitude DECIMAL,
    section_id VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ST_X(ST_LineInterpolatePoint(s.geometry, 
            (p_mileage - s.start_mileage) / (s.end_mileage - s.start_mileage)
        ))::DECIMAL,
        ST_Y(ST_LineInterpolatePoint(s.geometry, 
            (p_mileage - s.start_mileage) / (s.end_mileage - s.start_mileage)
        ))::DECIMAL,
        s.section_id
    FROM road_section s
    JOIN road r ON s.road_id = r.road_id
    WHERE r.road_code = p_road_code
      AND s.start_mileage <= p_mileage
      AND s.end_mileage >= p_mileage
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- 插入测试数据
-- ============================================================

-- 插入测试道路
INSERT INTO road (road_id, road_code, road_name, road_type, road_level, admin_province, admin_city, admin_district, total_length, lane_count, design_speed, status)
VALUES 
('R001', 'G104', '京福线', 'NATIONAL_HIGHWAY', 'HIGHWAY_CLASS1', '江苏省', '南京市', '鼓楼区', 125.6, 4, 80, 'ACTIVE'),
('R002', 'S001', '南京绕城公路', 'NATIONAL_HIGHWAY', 'HIGHWAY_CLASS1', '江苏省', '南京市', '栖霞区', 80.5, 6, 100, 'ACTIVE'),
('R003', '市政001', '中山北路', 'MUNICIPAL', 'ARTERIAL', '江苏省', '南京市', '鼓楼区', 3.2, 6, 60, 'ACTIVE');

-- 插入测试路段
INSERT INTO road_section (section_id, road_id, section_code, section_name, start_mileage, end_mileage, length, direction, lane_count, pci, rqi, status)
VALUES 
('S001', 'R001', 'SEC001', 'G104南京段K0-K10', 0, 10, 10, '上行', 4, 85.5, 88.2, 'ACTIVE'),
('S002', 'R001', 'SEC002', 'G104南京段K10-K20', 10, 20, 10, '上行', 4, 82.3, 85.6, 'ACTIVE'),
('S003', 'R003', 'SEC003', '中山北路鼓楼段', 0, 3.2, 3.2, '双向', 6, 90.1, 92.5, 'ACTIVE');

-- 插入测试养护单位
INSERT INTO maintain_unit (unit_id, unit_code, unit_name, unit_type, province, city, district, contact_person, contact_phone)
VALUES 
('U001', 'UNIT001', '南京市公路事业发展中心', 'ADMIN', '江苏省', '南京市', '鼓楼区', '张三', '025-12345678'),
('U002', 'UNIT002', '南京市市政设施管理局', 'ADMIN', '江苏省', '南京市', '玄武区', '李四', '025-87654321'),
('U003', 'UNIT003', 'XX养护工程有限公司', 'MAINTAIN', '江苏省', '南京市', '建邺区', '王五', '025-11223344');

-- 插入测试用户
INSERT INTO app_user (user_id, username, password, real_name, phone, department, unit_id, role, status)
VALUES 
('USER001', 'inspector1', '$2a$10$...', '巡检员张三', '13800138001', '养护科', 'U001', 'INSPECTOR', 'ACTIVE'),
('USER002', 'admin1', '$2a$10$...', '管理员李四', '13800138002', '信息科', 'U001', 'ADMIN', 'ACTIVE');

-- ============================================================
-- 权限设置
-- ============================================================

-- 创建只读角色
CREATE ROLE road_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA road_data TO road_readonly;

-- 创建读写角色
CREATE ROLE road_readwrite;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA road_data TO road_readwrite;

-- 创建管理员角色
CREATE ROLE road_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA road_data TO road_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA road_data TO road_admin;

```

### 7.2 数据库性能优化

```sql
-- ============================================================
-- 数据库性能优化配置
-- ============================================================

-- 1. 分区表设计（针对大数据量表）
-- 病害表按年分区
CREATE TABLE disease_2024 PARTITION OF disease
    FOR VALUES FROM ('2024-01-01') TO ('2025-01-01');

CREATE TABLE disease_2025 PARTITION OF disease
    FOR VALUES FROM ('2025-01-01') TO ('2026-01-01');

-- 2. 物化视图（用于报表统计）
CREATE MATERIALIZED VIEW mv_road_statistics AS
SELECT 
    r.road_id,
    r.road_code,
    r.road_name,
    r.admin_district,
    COUNT(DISTINCT s.section_id) as section_count,
    SUM(s.length) as total_length,
    AVG(s.pci) as avg_pci,
    AVG(s.rqi) as avg_rqi,
    COUNT(DISTINCT d.disease_id) as disease_count
FROM road r
LEFT JOIN road_section s ON r.road_id = s.road_id
LEFT JOIN disease d ON s.section_id = d.section_id AND d.status != 'CLOSED'
GROUP BY r.road_id, r.road_code, r.road_name, r.admin_district;

-- 创建物化视图索引
CREATE INDEX idx_mv_road_stats_district ON mv_road_statistics(admin_district);

-- 刷新物化视图
REFRESH MATERIALIZED VIEW mv_road_statistics;

-- 3. 查询优化统计信息
ANALYZE road;
ANALYZE road_section;
ANALYZE disease;

-- 4. 配置参数优化
-- 在postgresql.conf中设置
-- shared_buffers = 4GB
-- effective_cache_size = 12GB
-- work_mem = 256MB
-- maintenance_work_mem = 1GB
-- max_connections = 200
```



---

## 8. 数据同步与缓存策略

### 8.1 数据同步架构

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           数据同步架构图                                     │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│   ┌──────────────────────────────────────────────────────────────────┐     │
│   │                        数据源层                                   │     │
│   │  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐        │     │
│   │  │ 天地图   │  │市政平台  │  │公路中心  │  │市政局    │        │     │
│   │  │ 各省节点 │  │ 各地平台 │  │ 数据库   │  │ 数据库   │        │     │
│   │  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘        │     │
│   └───────┼─────────────┼─────────────┼─────────────┼──────────────┘     │
│           │             │             │             │                      │
│           └─────────────┴─────────────┴─────────────┘                      │
│                         │                                                  │
│   ┌─────────────────────┴──────────────────────────────────────────┐      │
│   │                      数据集成层                                 │      │
│   │  ┌────────────────────────────────────────────────────────┐   │      │
│   │  │                    ETL引擎                              │   │      │
│   │  │  ┌──────────┐  ┌──────────┐  ┌──────────┐             │   │      │
│   │  │  │ 数据抽取  │  │ 数据转换  │  │ 数据加载  │             │   │      │
│   │  │  │ (Extract)│  │(Transform)│  │  (Load)  │             │   │      │
│   │  │  └──────────┘  └──────────┘  └──────────┘             │   │      │
│   │  └────────────────────────────────────────────────────────┘   │      │
│   │  ┌────────────────────────────────────────────────────────┐   │      │
│   │  │                  消息队列 (Kafka)                      │   │      │
│   │  │    用于实时数据同步和异步处理                          │   │      │
│   │  └────────────────────────────────────────────────────────┘   │      │
│   └────────────────────────────────────────────────────────────────┘      │
│                                    │                                       │
│   ┌────────────────────────────────┴──────────────────────────────┐       │
│   │                      数据存储层                                │       │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐        │       │
│   │  │ PostgreSQL   │  │    Redis     │  │ Elasticsearch│        │       │
│   │  │  (主数据库)   │  │   (缓存层)   │  │  (搜索引擎)   │        │       │
│   │  └──────────────┘  └──────────────┘  └──────────────┘        │       │
│   └────────────────────────────────────────────────────────────────┘       │
│                                    │                                       │
│   ┌────────────────────────────────┴──────────────────────────────┐       │
│   │                      应用服务层                                │       │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐        │       │
│   │  │   REST API   │  │  GraphQL API │  │  WebSocket   │        │       │
│   │  └──────────────┘  └──────────────┘  └──────────────┘        │       │
│   └────────────────────────────────────────────────────────────────┘       │
│                                    │                                       │
│   ┌────────────────────────────────┴──────────────────────────────┐       │
│   │                      客户端层                                  │       │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐        │       │
│   │  │  Android APP │  │   iOS APP    │  │   Web APP    │        │       │
│   │  └──────────────┘  └──────────────┘  └──────────────┘        │       │
│   └────────────────────────────────────────────────────────────────┘       │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 8.2 数据同步策略

#### 8.2.1 同步模式选择

| 数据源 | 同步模式 | 同步频率 | 技术方案 |
|--------|---------|---------|---------|
| 天地图 | 增量同步 | 季度 | API定时拉取 + 版本比对 |
| 市政平台 | 实时同步 | 准实时 | Webhook回调 + 消息队列 |
| 公路中心 | 增量同步 | 月度 | 数据库CDC + ETL |
| 市政局 | 增量同步 | 季度 | API定时拉取 + 文件交换 |

#### 8.2.2 增量同步实现

```java
// 增量同步服务
@Service
public class IncrementalSyncService {
    
    @Autowired
    private JdbcTemplate jdbcTemplate;
    
    @Autowired
    private RedisTemplate<String, Object> redisTemplate;
    
    // 同步状态key前缀
    private static final String SYNC_STATE_KEY = "sync:state:";
    
    /**
     * 执行增量同步
     * @param dataSource 数据源名称
     * @param lastSyncTime 上次同步时间
     */
    public SyncResult syncIncremental(String dataSource, LocalDateTime lastSyncTime) {
        SyncResult result = new SyncResult();
        
        try {
            // 1. 获取数据适配器
            DataSourceAdapter adapter = getAdapter(dataSource);
            
            // 2. 获取增量数据
            List<DataRecord> incrementalData = adapter.fetchIncrementalData(lastSyncTime);
            
            // 3. 数据转换
            List<DataRecord> transformedData = transformData(incrementalData, dataSource);
            
            // 4. 数据加载
            int inserted = 0;
            int updated = 0;
            
            for (DataRecord record : transformedData) {
                if (record.isNew()) {
                    insertRecord(record);
                    inserted++;
                } else {
                    updateRecord(record);
                    updated++;
                }
            }
            
            // 5. 更新同步状态
            updateSyncState(dataSource, LocalDateTime.now());
            
            result.setSuccess(true);
            result.setInserted(inserted);
            result.setUpdated(updated);
            
        } catch (Exception e) {
            result.setSuccess(false);
            result.setErrorMessage(e.getMessage());
            log.error("增量同步失败: {}", dataSource, e);
        }
        
        return result;
    }
    
    /**
     * 获取上次同步时间
     */
    public LocalDateTime getLastSyncTime(String dataSource) {
        String key = SYNC_STATE_KEY + dataSource;
        String lastSync = (String) redisTemplate.opsForValue().get(key);
        
        if (lastSync == null) {
            // 从数据库查询
            String sql = "SELECT MAX(sync_time) FROM sync_log WHERE data_source = ?";
            Timestamp timestamp = jdbcTemplate.queryForObject(sql, Timestamp.class, dataSource);
            return timestamp != null ? timestamp.toLocalDateTime() : LocalDateTime.MIN;
        }
        
        return LocalDateTime.parse(lastSync);
    }
    
    /**
     * 更新同步状态
     */
    private void updateSyncState(String dataSource, LocalDateTime syncTime) {
        String key = SYNC_STATE_KEY + dataSource;
        redisTemplate.opsForValue().set(key, syncTime.toString());
        
        // 同时记录到数据库
        String sql = "INSERT INTO sync_log (data_source, sync_time, status) VALUES (?, ?, ?)";
        jdbcTemplate.update(sql, dataSource, Timestamp.valueOf(syncTime), "SUCCESS");
    }
}

// 同步日志表
/*
CREATE TABLE sync_log (
    log_id BIGSERIAL PRIMARY KEY,
    data_source VARCHAR(50) NOT NULL,
    sync_time TIMESTAMP NOT NULL,
    status VARCHAR(20),
    inserted_count INTEGER DEFAULT 0,
    updated_count INTEGER DEFAULT 0,
    error_message TEXT,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
*/
```

#### 8.2.3 定时同步任务

```java
// 同步任务调度器
@Component
public class SyncJobScheduler {
    
    @Autowired
    private IncrementalSyncService syncService;
    
    /**
     * 天地图数据同步 - 每季度执行
     */
    @Scheduled(cron = "0 0 2 1 1,4,7,10 ?") // 每季度第一天凌晨2点
    public void syncTiandituData() {
        log.info("开始执行天地图数据同步任务");
        
        String[] provinces = {"shanghai", "jiangsu", "shandong", "guangdong", "anhui"};
        
        for (String province : provinces) {
            LocalDateTime lastSync = syncService.getLastSyncTime("tianditu_" + province);
            SyncResult result = syncService.syncIncremental("tianditu_" + province, lastSync);
            
            log.info("天地图{}数据同步完成: 插入{}条, 更新{}条", 
                province, result.getInserted(), result.getUpdated());
        }
    }
    
    /**
     * 市政平台数据同步 - 每小时执行
     */
    @Scheduled(cron = "0 0 * * * ?") // 每小时执行
    public void syncMunicipalData() {
        log.info("开始执行市政平台数据同步任务");
        
        // 获取需要同步的城市列表
        List<String> cities = getActiveCities();
        
        for (String city : cities) {
            LocalDateTime lastSync = syncService.getLastSyncTime("municipal_" + city);
            SyncResult result = syncService.syncIncremental("municipal_" + city, lastSync);
            
            log.info("市政平台{}数据同步完成: 插入{}条, 更新{}条", 
                city, result.getInserted(), result.getUpdated());
        }
    }
    
    /**
     * 公路中心数据同步 - 每月执行
     */
    @Scheduled(cron = "0 0 2 1 * ?") // 每月1号凌晨2点
    public void syncHighwayData() {
        log.info("开始执行公路中心数据同步任务");
        
        LocalDateTime lastSync = syncService.getLastSyncTime("highway_center");
        SyncResult result = syncService.syncIncremental("highway_center", lastSync);
        
        log.info("公路中心数据同步完成: 插入{}条, 更新{}条", 
            result.getInserted(), result.getUpdated());
    }
}
```

### 8.3 缓存策略

#### 8.3.1 多级缓存架构

```
┌─────────────────────────────────────────────────────────────────┐
│                      多级缓存架构                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │                    L1 - 本地缓存                         │   │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │   │
│   │  │  Caffeine   │  │   Guava     │  │  Ehcache    │  │   │
│   │  │  (应用内)   │  │  (应用内)   │  │  (应用内)   │  │   │
│   │  └──────────────┘  └──────────────┘  └──────────────┘  │   │
│   │  特点: 访问速度最快, 数据量小, 无网络开销               │   │
│   │  适用: 热点数据, 配置信息, 字典数据                     │   │
│   └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│   ┌──────────────────────────┴──────────────────────────────┐   │
│   │                    L2 - 分布式缓存                        │   │
│   │  ┌─────────────────────────────────────────────────────┐ │   │
│   │  │                    Redis Cluster                     │ │   │
│   │  │  ┌──────────┐  ┌──────────┐  ┌──────────┐          │ │   │
│   │  │  │ Master 1 │  │ Master 2 │  │ Master 3 │          │ │   │
│   │  │  │ Slave 1  │  │ Slave 2  │  │ Slave 3  │          │ │   │
│   │  │  └──────────┘  └──────────┘  └──────────┘          │ │   │
│   │  └─────────────────────────────────────────────────────┘ │   │
│   │  特点: 访问速度快, 数据量大, 支持分布式                  │   │
│   │  适用: 道路信息, 用户会话, 热点查询结果                  │   │
│   └──────────────────────────────────────────────────────────┘   │
│                              │                                   │
│   ┌──────────────────────────┴──────────────────────────────┐   │
│   │                    L3 - 数据库                            │   │
│   │  ┌─────────────────────────────────────────────────────┐ │   │
│   │  │              PostgreSQL + PostGIS                    │ │   │
│   │  └─────────────────────────────────────────────────────┘ │   │
│   │  特点: 数据持久化, 容量大, 支持复杂查询                  │   │
│   │  适用: 全量数据存储, 复杂统计分析                        │   │
│   └──────────────────────────────────────────────────────────┘   │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
```

#### 8.3.2 缓存配置

```java
// 缓存配置类
@Configuration
@EnableCaching
public class CacheConfig {
    
    /**
     * Caffeine本地缓存配置
     */
    @Bean
    public CacheManager localCacheManager() {
        CaffeineCacheManager cacheManager = new CaffeineCacheManager();
        cacheManager.setCaffeine(Caffeine.newBuilder()
            .maximumSize(1000)
            .expireAfterWrite(10, TimeUnit.MINUTES)
            .recordStats());
        return cacheManager;
    }
    
    /**
     * Redis缓存配置
     */
    @Bean
    public CacheManager redisCacheManager(RedisConnectionFactory connectionFactory) {
        RedisCacheConfiguration config = RedisCacheConfiguration.defaultCacheConfig()
            .entryTtl(Duration.ofHours(1))
            .serializeKeysWith(RedisSerializationContext.SerializationPair
                .fromSerializer(new StringRedisSerializer()))
            .serializeValuesWith(RedisSerializationContext.SerializationPair
                .fromSerializer(new GenericJackson2JsonRedisSerializer()));
        
        return RedisCacheManager.builder(connectionFactory)
            .cacheDefaults(config)
            .withCacheConfiguration("road", 
                config.entryTtl(Duration.ofHours(2)))
            .withCacheConfiguration("roadSection", 
                config.entryTtl(Duration.ofHours(1)))
            .withCacheConfiguration("disease", 
                config.entryTtl(Duration.ofMinutes(30)))
            .build();
    }
    
    /**
     * 组合缓存管理器
     */
    @Primary
    @Bean
    public CacheManager compositeCacheManager(
            @Qualifier("localCacheManager") CacheManager localCacheManager,
            @Qualifier("redisCacheManager") CacheManager redisCacheManager) {
        
        CompositeCacheManager compositeCacheManager = new CompositeCacheManager();
        compositeCacheManager.setCacheManagers(Arrays.asList(localCacheManager, redisCacheManager));
        compositeCacheManager.setFallbackToNoOpCache(false);
        return compositeCacheManager;
    }
}

// 缓存使用示例
@Service
public class RoadCacheService {
    
    @Autowired
    private RoadRepository roadRepository;
    
    /**
     * 查询道路信息（带缓存）
     */
    @Cacheable(value = "road", key = "#roadId")
    public Road getRoadById(String roadId) {
        return roadRepository.findById(roadId).orElse(null);
    }
    
    /**
     * 更新道路信息（清除缓存）
     */
    @CacheEvict(value = "road", key = "#road.roadId")
    public Road updateRoad(Road road) {
        return roadRepository.save(road);
    }
    
    /**
     * 查询道路列表（带缓存）
     */
    @Cacheable(value = "roadList", key = "#district + '_' + #page + '_' + #size")
    public Page<Road> getRoadList(String district, int page, int size) {
        return roadRepository.findByAdminDistrict(district, PageRequest.of(page, size));
    }
}
```

#### 8.3.3 缓存更新策略

```java
// 缓存更新服务
@Service
public class CacheUpdateService {
    
    @Autowired
    private CacheManager cacheManager;
    
    @Autowired
    private StringRedisTemplate redisTemplate;
    
    /**
     * 清除指定缓存
     */
    public void clearCache(String cacheName) {
        Cache cache = cacheManager.getCache(cacheName);
        if (cache != null) {
            cache.clear();
        }
    }
    
    /**
     * 清除指定key的缓存
     */
    public void evictCache(String cacheName, String key) {
        Cache cache = cacheManager.getCache(cacheName);
        if (cache != null) {
            cache.evict(key);
        }
    }
    
    /**
     * 批量清除缓存（按模式）
     */
    public void clearCacheByPattern(String pattern) {
        Set<String> keys = redisTemplate.keys(pattern);
        if (keys != null && !keys.isEmpty()) {
            redisTemplate.delete(keys);
        }
    }
    
    /**
     * 数据变更时更新缓存
     */
    @EventListener
    public void onDataChange(DataChangeEvent event) {
        String entityType = event.getEntityType();
        String entityId = event.getEntityId();
        
        switch (entityType) {
            case "ROAD":
                evictCache("road", entityId);
                clearCacheByPattern("roadList:*");
                break;
            case "ROAD_SECTION":
                evictCache("roadSection", entityId);
                break;
            case "DISEASE":
                evictCache("disease", entityId);
                clearCacheByPattern("diseaseList:*");
                break;
        }
    }
}
```

---

## 9. 数据安全与权限控制

### 9.1 安全架构

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           数据安全架构                                       │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│   ┌──────────────────────────────────────────────────────────────────┐     │
│   │                        传输层安全                                 │     │
│   │  ┌──────────────────────────────────────────────────────────┐   │     │
│   │  │  TLS 1.3 / HTTPS                                          │   │     │
│   │  │  SSL证书 pinning (移动端)                                  │   │     │
│   │  │  证书双向认证 (服务端)                                     │   │     │
│   │  └──────────────────────────────────────────────────────────┘   │     │
│   └──────────────────────────────────────────────────────────────────┘     │
│                                    │                                        │
│   ┌────────────────────────────────┴──────────────────────────────────┐    │
│   │                        认证层                                     │    │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐            │    │
│   │  │  OAuth 2.0   │  │    JWT       │  │  数字证书    │            │    │
│   │  │  + OpenID    │  │   Token      │  │   (CA认证)   │            │    │
│   │  └──────────────┘  └──────────────┘  └──────────────┘            │    │
│   └───────────────────────────────────────────────────────────────────┘    │
│                                    │                                        │
│   ┌────────────────────────────────┴──────────────────────────────────┐    │
│   │                        授权层                                     │    │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐            │    │
│   │  │   RBAC       │  │    ABAC      │  │  数据权限    │            │    │
│   │  │ 角色权限控制  │  │ 属性权限控制  │  │  行/列级别   │            │    │
│   │  └──────────────┘  └──────────────┘  └──────────────┘            │    │
│   └───────────────────────────────────────────────────────────────────┘    │
│                                    │                                        │
│   ┌────────────────────────────────┴──────────────────────────────────┐    │
│   │                        数据层安全                                 │    │
│   │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐            │    │
│   │  │  数据加密    │  │  数据脱敏    │  │  审计日志    │            │    │
│   │  │ (AES-256)   │  │ (敏感字段)   │  │  (操作记录)  │            │    │
│   │  └──────────────┘  └──────────────┘  └──────────────┘            │    │
│   └───────────────────────────────────────────────────────────────────┘    │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 9.2 认证与授权

#### 9.2.1 JWT认证实现

```java
// JWT配置
@Configuration
@ConfigurationProperties(prefix = "jwt")
@Data
public class JwtConfig {
    private String secret;
    private long expiration = 86400000; // 24小时
    private long refreshExpiration = 604800000; // 7天
}

// JWT工具类
@Component
public class JwtUtil {
    
    @Autowired
    private JwtConfig jwtConfig;
    
    private Key getSigningKey() {
        return Keys.hmacShaKeyFor(jwtConfig.getSecret().getBytes());
    }
    
    /**
     * 生成JWT Token
     */
    public String generateToken(UserDetails userDetails) {
        Map<String, Object> claims = new HashMap<>();
        claims.put("roles", userDetails.getAuthorities().stream()
            .map(GrantedAuthority::getAuthority)
            .collect(Collectors.toList()));
        
        return Jwts.builder()
            .setClaims(claims)
            .setSubject(userDetails.getUsername())
            .setIssuedAt(new Date())
            .setExpiration(new Date(System.currentTimeMillis() + jwtConfig.getExpiration()))
            .signWith(getSigningKey(), SignatureAlgorithm.HS256)
            .compact();
    }
    
    /**
     * 验证Token
     */
    public boolean validateToken(String token, UserDetails userDetails) {
        final String username = extractUsername(token);
        return username.equals(userDetails.getUsername()) && !isTokenExpired(token);
    }
    
    /**
     * 从Token中提取用户名
     */
    public String extractUsername(String token) {
        return extractClaim(token, Claims::getSubject);
    }
    
    /**
     * 检查Token是否过期
     */
    public boolean isTokenExpired(String token) {
        return extractExpiration(token).before(new Date());
    }
    
    private Date extractExpiration(String token) {
        return extractClaim(token, Claims::getExpiration);
    }
    
    private <T> T extractClaim(String token, Function<Claims, T> claimsResolver) {
        final Claims claims = extractAllClaims(token);
        return claimsResolver.apply(claims);
    }
    
    private Claims extractAllClaims(String token) {
        return Jwts.parserBuilder()
            .setSigningKey(getSigningKey())
            .build()
            .parseClaimsJws(token)
            .getBody();
    }
}

// JWT认证过滤器
@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {
    
    @Autowired
    private JwtUtil jwtUtil;
    
    @Autowired
    private UserDetailsService userDetailsService;
    
    @Override
    protected void doFilterInternal(HttpServletRequest request, 
                                    HttpServletResponse response, 
                                    FilterChain filterChain) throws ServletException, IOException {
        
        final String authHeader = request.getHeader("Authorization");
        
        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            filterChain.doFilter(request, response);
            return;
        }
        
        final String jwt = authHeader.substring(7);
        final String username = jwtUtil.extractUsername(jwt);
        
        if (username != null && SecurityContextHolder.getContext().getAuthentication() == null) {
            UserDetails userDetails = this.userDetailsService.loadUserByUsername(username);
            
            if (jwtUtil.validateToken(jwt, userDetails)) {
                UsernamePasswordAuthenticationToken authToken = 
                    new UsernamePasswordAuthenticationToken(
                        userDetails, null, userDetails.getAuthorities());
                authToken.setDetails(new WebAuthenticationDetailsSource().buildDetails(request));
                SecurityContextHolder.getContext().setAuthentication(authToken);
            }
        }
        
        filterChain.doFilter(request, response);
    }
}
```

#### 9.2.2 RBAC权限控制

```java
// 角色定义
public enum Role {
    ADMIN("系统管理员", Arrays.asList(Permission.values())),
    INSPECTOR("巡检员", Arrays.asList(
        Permission.ROAD_VIEW,
        Permission.DISEASE_CREATE,
        Permission.DISEASE_VIEW,
        Permission.DISEASE_UPDATE
    )),
    MAINTAINER("养护人员", Arrays.asList(
        Permission.ROAD_VIEW,
        Permission.DISEASE_VIEW,
        Permission.DISEASE_REPAIR,
        Permission.MAINTAIN_CREATE
    )),
    SUPERVISOR("监理人员", Arrays.asList(
        Permission.ROAD_VIEW,
        Permission.DISEASE_VIEW,
        Permission.DISEASE_VERIFY
    )),
    VIEWER("查看人员", Arrays.asList(
        Permission.ROAD_VIEW,
        Permission.DISEASE_VIEW
    ));
    
    private final String description;
    private final List<Permission> permissions;
    
    Role(String description, List<Permission> permissions) {
        this.description = description;
        this.permissions = permissions;
    }
}

// 权限定义
public enum Permission {
    // 道路权限
    ROAD_VIEW("road:view", "查看道路信息"),
    ROAD_CREATE("road:create", "创建道路信息"),
    ROAD_UPDATE("road:update", "更新道路信息"),
    ROAD_DELETE("road:delete", "删除道路信息"),
    
    // 病害权限
    DISEASE_VIEW("disease:view", "查看病害信息"),
    DISEASE_CREATE("disease:create", "上报病害"),
    DISEASE_UPDATE("disease:update", "更新病害"),
    DISEASE_DELETE("disease:delete", "删除病害"),
    DISEASE_REPAIR("disease:repair", "修复病害"),
    DISEASE_VERIFY("disease:verify", "验收病害"),
    
    // 养护权限
    MAINTAIN_VIEW("maintain:view", "查看养护记录"),
    MAINTAIN_CREATE("maintain:create", "创建养护记录"),
    MAINTAIN_UPDATE("maintain:update", "更新养护记录"),
    
    // 系统权限
    USER_MANAGE("user:manage", "用户管理"),
    SYSTEM_CONFIG("system:config", "系统配置");
    
    private final String code;
    private final String description;
    
    Permission(String code, String description) {
        this.code = code;
        this.description = description;
    }
}

// 方法级权限控制
@RestController
@RequestMapping("/api/v1/diseases")
public class DiseaseController {
    
    @Autowired
    private DiseaseService diseaseService;
    
    @GetMapping("/{id}")
    @PreAuthorize("hasAuthority('disease:view')")
    public ResponseEntity<Disease> getDisease(@PathVariable String id) {
        return ResponseEntity.ok(diseaseService.getById(id));
    }
    
    @PostMapping
    @PreAuthorize("hasAuthority('disease:create')")
    public ResponseEntity<Disease> createDisease(@RequestBody @Valid DiseaseDTO dto) {
        return ResponseEntity.ok(diseaseService.create(dto));
    }
    
    @PutMapping("/{id}")
    @PreAuthorize("hasAuthority('disease:update')")
    public ResponseEntity<Disease> updateDisease(@PathVariable String id, 
                                                  @RequestBody @Valid DiseaseDTO dto) {
        return ResponseEntity.ok(diseaseService.update(id, dto));
    }
    
    @PostMapping("/{id}/repair")
    @PreAuthorize("hasAuthority('disease:repair')")
    public ResponseEntity<Void> repairDisease(@PathVariable String id, 
                                               @RequestBody RepairDTO dto) {
        diseaseService.repair(id, dto);
        return ResponseEntity.ok().build();
    }
    
    @PostMapping("/{id}/verify")
    @PreAuthorize("hasAuthority('disease:verify')")
    public ResponseEntity<Void> verifyDisease(@PathVariable String id, 
                                               @RequestBody VerifyDTO dto) {
        diseaseService.verify(id, dto);
        return ResponseEntity.ok().build();
    }
}
```

#### 9.2.3 数据权限控制

```java
// 数据权限注解
@Target({ElementType.METHOD, ElementType.TYPE})
@Retention(RetentionPolicy.RUNTIME)
public @interface DataPermission {
    String field() default "district";
    DataPermissionType type() default DataPermissionType.OWN;
}

public enum DataPermissionType {
    OWN,      // 只能查看自己的数据
    DEPT,     // 只能查看本部门数据
    DISTRICT, // 只能查看本区县数据
    CITY,     // 只能查看本市数据
    ALL       // 可以查看所有数据
}

// 数据权限切面
@Aspect
@Component
public class DataPermissionAspect {
    
    @Autowired
    private HttpServletRequest request;
    
    @Around("@annotation(dataPermission)")
    public Object around(ProceedingJoinPoint point, DataPermission dataPermission) throws Throwable {
        // 获取当前用户
        User currentUser = getCurrentUser();
        
        // 获取数据权限类型
        DataPermissionType permissionType = getUserDataPermission(currentUser);
        
        // 构建数据过滤条件
        Object[] args = point.getArgs();
        if (args.length > 0 && args[0] instanceof QueryRequest) {
            QueryRequest queryRequest = (QueryRequest) args[0];
            
            switch (permissionType) {
                case OWN:
                    queryRequest.setFilterField("create_by", currentUser.getUserId());
                    break;
                case DEPT:
                    queryRequest.setFilterField("dept_id", currentUser.getDeptId());
                    break;
                case DISTRICT:
                    queryRequest.setFilterField("admin_district", currentUser.getDistrict());
                    break;
                case CITY:
                    queryRequest.setFilterField("admin_city", currentUser.getCity());
                    break;
                case ALL:
                    // 不需要过滤
                    break;
            }
        }
        
        return point.proceed(args);
    }
}
```

### 9.3 数据加密与脱敏

```java
// 敏感数据加密
@Component
public class DataEncryptionService {
    
    @Value("${encryption.key}")
    private String encryptionKey;
    
    private static final String ALGORITHM = "AES/GCM/NoPadding";
    private static final int GCM_IV_LENGTH = 12;
    private static final int GCM_TAG_LENGTH = 128;
    
    /**
     * 加密敏感数据
     */
    public String encrypt(String plaintext) throws Exception {
        byte[] iv = new byte[GCM_IV_LENGTH];
        SecureRandom random = new SecureRandom();
        random.nextBytes(iv);
        
        Cipher cipher = Cipher.getInstance(ALGORITHM);
        GCMParameterSpec parameterSpec = new GCMParameterSpec(GCM_TAG_LENGTH, iv);
        cipher.init(Cipher.ENCRYPT_MODE, getSecretKey(), parameterSpec);
        
        byte[] ciphertext = cipher.doFinal(plaintext.getBytes(StandardCharsets.UTF_8));
        
        // 将IV和密文拼接
        ByteBuffer byteBuffer = ByteBuffer.allocate(iv.length + ciphertext.length);
        byteBuffer.put(iv);
        byteBuffer.put(ciphertext);
        
        return Base64.getEncoder().encodeToString(byteBuffer.array());
    }
    
    /**
     * 解密敏感数据
     */
    public String decrypt(String encrypted) throws Exception {
        byte[] decoded = Base64.getDecoder().decode(encrypted);
        
        ByteBuffer byteBuffer = ByteBuffer.wrap(decoded);
        byte[] iv = new byte[GCM_IV_LENGTH];
        byteBuffer.get(iv);
        byte[] ciphertext = new byte[byteBuffer.remaining()];
        byteBuffer.get(ciphertext);
        
        Cipher cipher = Cipher.getInstance(ALGORITHM);
        GCMParameterSpec parameterSpec = new GCMParameterSpec(GCM_TAG_LENGTH, iv);
        cipher.init(Cipher.DECRYPT_MODE, getSecretKey(), parameterSpec);
        
        byte[] plaintext = cipher.doFinal(ciphertext);
        return new String(plaintext, StandardCharsets.UTF_8);
    }
    
    private SecretKey getSecretKey() {
        return new SecretKeySpec(encryptionKey.getBytes(StandardCharsets.UTF_8), "AES");
    }
}

// 数据脱敏
@Component
public class DataMaskingService {
    
    /**
     * 手机号脱敏
     */
    public String maskPhone(String phone) {
        if (phone == null || phone.length() != 11) {
            return phone;
        }
        return phone.substring(0, 3) + "****" + phone.substring(7);
    }
    
    /**
     * 身份证号脱敏
     */
    public String maskIdCard(String idCard) {
        if (idCard == null || idCard.length() != 18) {
            return idCard;
        }
        return idCard.substring(0, 6) + "********" + idCard.substring(14);
    }
    
    /**
     * 姓名脱敏
     */
    public String maskName(String name) {
        if (name == null || name.length() < 2) {
            return name;
        }
        return name.charAt(0) + "*" + (name.length() > 2 ? name.substring(2) : "");
    }
    
    /**
     * 脱敏对象中的敏感字段
     */
    public <T> T maskSensitiveFields(T object) {
        if (object == null) {
            return null;
        }
        
        try {
            for (Field field : object.getClass().getDeclaredFields()) {
                field.setAccessible(true);
                
                // 手机号脱敏
                if (field.isAnnotationPresent(MaskPhone.class)) {
                    String value = (String) field.get(object);
                    field.set(object, maskPhone(value));
                }
                
                // 身份证号脱敏
                if (field.isAnnotationPresent(MaskIdCard.class)) {
                    String value = (String) field.get(object);
                    field.set(object, maskIdCard(value));
                }
                
                // 姓名脱敏
                if (field.isAnnotationPresent(MaskName.class)) {
                    String value = (String) field.get(object);
                    field.set(object, maskName(value));
                }
            }
        } catch (IllegalAccessException e) {
            log.error("脱敏失败", e);
        }
        
        return object;
    }
}

// 脱敏注解
@Target(ElementType.FIELD)
@Retention(RetentionPolicy.RUNTIME)
public @interface MaskPhone {}

@Target(ElementType.FIELD)
@Retention(RetentionPolicy.RUNTIME)
public @interface MaskIdCard {}

@Target(ElementType.FIELD)
@Retention(RetentionPolicy.RUNTIME)
public @interface MaskName {}
```

### 9.4 审计日志

```java
// 审计日志注解
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
public @interface AuditLog {
    String operation();
    String description() default "";
    boolean recordParams() default true;
    boolean recordResult() default false;
}

// 审计日志切面
@Aspect
@Component
public class AuditLogAspect {
    
    @Autowired
    private OperationLogRepository logRepository;
    
    @Around("@annotation(auditLog)")
    public Object around(ProceedingJoinPoint point, AuditLog auditLog) throws Throwable {
        long startTime = System.currentTimeMillis();
        
        // 获取当前用户
        User currentUser = SecurityUtils.getCurrentUser();
        
        // 获取请求信息
        HttpServletRequest request = ((ServletRequestAttributes) 
            RequestContextHolder.getRequestAttributes()).getRequest();
        
        // 记录操作前数据
        String oldValue = null;
        if (auditLog.operation().contains("UPDATE") || auditLog.operation().contains("DELETE")) {
            oldValue = getOldValue(point);
        }
        
        // 执行方法
        Object result = point.proceed();
        
        // 记录操作日志
        OperationLog log = new OperationLog();
        log.setUserId(currentUser != null ? currentUser.getUserId() : "anonymous");
        log.setOperationType(auditLog.operation());
        log.setOperationDesc(auditLog.description());
        log.setTargetTable(getTargetTable(point));
        log.setTargetId(getTargetId(point));
        log.setOldValue(oldValue);
        log.setNewValue(auditLog.recordResult() ? JSON.toJSONString(result) : null);
        log.setIpAddress(getClientIp(request));
        log.setDeviceInfo(request.getHeader("User-Agent"));
        log.setOperationTime(LocalDateTime.now());
        log.setDuration(System.currentTimeMillis() - startTime);
        
        logRepository.save(log);
        
        return result;
    }
    
    private String getClientIp(HttpServletRequest request) {
        String ip = request.getHeader("X-Forwarded-For");
        if (ip == null || ip.isEmpty()) {
            ip = request.getHeader("X-Real-IP");
        }
        if (ip == null || ip.isEmpty()) {
            ip = request.getRemoteAddr();
        }
        return ip;
    }
}
```

---

## 10. 三省具体对接建议

### 10.1 上海市对接方案

#### 10.1.1 上海市数据源分析

| 数据源 | 主管单位 | 数据内容 | 对接方式 |
|--------|---------|---------|---------|
| 天地图·上海 | 上海市测绘院 | 道路矢量、影像 | WMTS/WFS服务 |
| 上海市住建委 | 上海市住房和城乡建设管理委员会 | 市政道路档案 | REST API |
| 上海市道路运输管理局 | 市交通委 | 道路养护信息 | WebService |
| 上海市路政局 | 市交通委 | 道路技术状况 | 数据库对接 |

#### 10.1.2 上海市对接配置

```yaml
# 上海市数据源配置
shanghai:
  tianditu:
    baseUrl: https://sh.tianditu.gov.cn
    apiKey: ${SH_TIANDITU_KEY}
    services:
      - name: vec
        url: /vec_w/wmts
      - name: img
        url: /img_w/wmts
      - name: road
        url: /geoserver/wfs
        
  municipal:
    baseUrl: https://szgl.sh.gov.cn
    auth:
      type: oauth2
      clientId: ${SH_CLIENT_ID}
      clientSecret: ${SH_CLIENT_SECRET}
      tokenUrl: /oauth/token
    apis:
      roadList: /api/v1/roads
      roadDetail: /api/v1/roads/{id}
      roadArchive: /api/v1/roads/{id}/archive
      
  highway:
    wsUrl: https://highway.sh.gov.cn/services/RoadService
    auth:
      type: certificate
      certPath: /certs/sh_highway.p12
      certPassword: ${SH_CERT_PASSWORD}
```

#### 10.1.3 上海市特色处理

```java
// 上海市适配器
@Component("shanghaiAdapter")
public class ShanghaiMunicipalAdapter implements MunicipalPlatformAdapter {
    
    // 上海特有的道路等级映射
    private static final Map<String, RoadLevel> SH_ROAD_LEVEL_MAP = new HashMap<>() {{
        put("城市快速路", RoadLevel.EXPRESSWAY);
        put("城市主干路", RoadLevel.ARTERIAL);
        put("城市次干路", RoadLevel.COLLECTOR);
        put("城市支路", RoadLevel.LOCAL);
        put("街坊路", RoadLevel.LOCAL);
    }};
    
    // 上海特有的行政区划代码映射
    private static final Map<String, String> SH_DISTRICT_MAP = new HashMap<>() {{
        put("310101", "黄浦区");
        put("310104", "徐汇区");
        put("310105", "长宁区");
        put("310106", "静安区");
        put("310107", "普陀区");
        put("310109", "虹口区");
        put("310110", "杨浦区");
        put("310112", "闵行区");
        put("310113", "宝山区");
        put("310114", "嘉定区");
        put("310115", "浦东新区");
        put("310116", "金山区");
        put("310117", "松江区");
        put("310118", "青浦区");
        put("310120", "奉贤区");
        put("310151", "崇明区");
    }};
    
    @Override
    public List<UnifiedRoadInfo> getRoadList(RoadQueryRequest request) {
        // 上海特有的查询参数处理
        ShanghaiRoadQueryRequest shRequest = new ShanghaiRoadQueryRequest();
        shRequest.setXzqy(convertDistrictCode(request.getDistrict()));
        shRequest.setDllx(convertRoadType(request.getRoadType()));
        shRequest.setPage(request.getPage());
        shRequest.setSize(request.getSize());
        
        // 调用上海API
        ShanghaiRoadListResponse response = callShanghaiApi(shRequest);
        
        // 转换为统一格式
        return response.getData().stream()
            .map(this::convertToUnified)
            .collect(Collectors.toList());
    }
    
    private String convertDistrictCode(String districtName) {
        return SH_DISTRICT_MAP.entrySet().stream()
            .filter(e -> e.getValue().equals(districtName))
            .map(Map.Entry::getKey)
            .findFirst()
            .orElse(null);
    }
}
```

### 10.2 江苏省对接方案

#### 10.2.1 江苏省数据源分析

| 数据源 | 主管单位 | 数据内容 | 对接方式 |
|--------|---------|---------|---------|
| 天地图·江苏 | 江苏省测绘地理信息局 | 道路矢量、影像 | WMTS/WFS服务 |
| 江苏省住建厅 | 省住房和城乡建设厅 | 市政道路档案 | REST API |
| 江苏省交通运输厅公路事业发展中心 | 省交通运输厅 | 国省干线档案 | WebService/数据库 |
| 各地市住建局 | 各地市住建局 | 市政道路数据 | REST API |

#### 10.2.2 江苏省对接配置

```yaml
# 江苏省数据源配置
jiangsu:
  tianditu:
    baseUrl: https://js.tianditu.gov.cn
    apiKey: ${JS_TIANDITU_KEY}
    version: "2026"
    supportsBIM: true
    
  municipal:
    # 各地市配置
    nanjing:
      baseUrl: https://szgl.nanjing.gov.cn
      auth:
        type: oauth2
    suzhou:
      baseUrl: https://szgl.suzhou.gov.cn
      auth:
        type: oauth2
    wuxi:
      baseUrl: https://szgl.wuxi.gov.cn
      auth:
        type: oauth2
        
  highway:
    wsUrl: https://highway.jiangsu.gov.cn/services/RoadService
    auth:
      type: certificate
    # 江苏省公路中心特有的数据字段映射
    fieldMapping:
      roadBh: road_code
      roadMc: road_name
      xzqy: admin_district
      qdzh: start_mileage
      zdzh: end_mileage
      lc: length
      cds: lane_count
      lmlx: pavement_type
```

#### 10.2.3 江苏省特色处理

```java
// 江苏省适配器
@Component("jiangsuAdapter")
public class JiangsuMunicipalAdapter implements MunicipalPlatformAdapter {
    
    // 江苏省特有的道路编码规则
    private static final Pattern JS_ROAD_CODE_PATTERN = 
        Pattern.compile("^(G|S|X|Y|C|Z)\\d{1,4}$");
    
    // 江苏省特有的桩号格式
    private static final Pattern JS_MILEAGE_PATTERN = 
        Pattern.compile("^(K?)(\\d+)\\+(\\d{3})$");
    
    @Override
    public List<UnifiedRoadInfo> getRoadList(RoadQueryRequest request) {
        // 江苏省各地市分别查询
        List<UnifiedRoadInfo> allRoads = new ArrayList<>();
        
        String[] cities = {"nanjing", "suzhou", "wuxi", "changzhou", "zhenjiang",
            "yangzhou", "taizhou", "nantong", "yancheng", "huaian",
            "suqian", "xuzhou", "lianyungang"};
        
        for (String city : cities) {
            if (request.getCity() == null || request.getCity().equals(city)) {
                MunicipalPlatformAdapter cityAdapter = getCityAdapter(city);
                List<UnifiedRoadInfo> cityRoads = cityAdapter.getRoadList(request);
                allRoads.addAll(cityRoads);
            }
        }
        
        return allRoads;
    }
    
    /**
     * 解析江苏省桩号格式
     */
    public double parseMileage(String mileageStr) {
        Matcher matcher = JS_MILEAGE_PATTERN.matcher(mileageStr);
        if (matcher.matches()) {
            int km = Integer.parseInt(matcher.group(2));
            int m = Integer.parseInt(matcher.group(3));
            return km + m / 1000.0;
        }
        throw new IllegalArgumentException("无效的桩号格式: " + mileageStr);
    }
    
    /**
     * 格式化江苏省桩号
     */
    public String formatMileage(double mileage) {
        int km = (int) mileage;
        int m = (int) ((mileage - km) * 1000);
        return String.format("K%d+%03d", km, m);
    }
}
```

### 10.3 安徽省对接方案

#### 10.3.1 安徽省数据源分析

| 数据源 | 主管单位 | 数据内容 | 对接方式 |
|--------|---------|---------|---------|
| 天地图·安徽 | 安徽省测绘局 | 道路矢量、影像 | WMTS/WFS服务 |
| 安徽省住建厅 | 省住房和城乡建设厅 | 市政道路档案 | REST API |
| 安徽省公路管理服务中心 | 省交通运输厅 | 国省干线档案 | WebService |
| 各地市住建局 | 各地市住建局 | 市政道路数据 | REST API |

#### 10.3.2 安徽省对接配置

```yaml
# 安徽省数据源配置
anhui:
  tianditu:
    baseUrl: https://ah.tianditu.gov.cn
    apiKey: ${AH_TIANDITU_KEY}
    
  municipal:
    hefei:
      baseUrl: https://szgl.hefei.gov.cn
      auth:
        type: oauth2
    wuhu:
      baseUrl: https://szgl.wuhu.gov.cn
      auth:
        type: oauth2
    bangbu:
      baseUrl: https://szgl.bangbu.gov.cn
      auth:
        type: oauth2
        
  highway:
    wsUrl: https://highway.ah.gov.cn/services/RoadService
    auth:
      type: certificate
```

#### 10.3.3 安徽省特色处理

```java
// 安徽省适配器
@Component("anhuiAdapter")
public class AnhuiMunicipalAdapter implements MunicipalPlatformAdapter {
    
    // 安徽省特有的道路类型映射
    private static final Map<String, RoadType> AH_ROAD_TYPE_MAP = new HashMap<>() {{
        put("国道", RoadType.NATIONAL_HIGHWAY);
        put("省道", RoadType.NATIONAL_HIGHWAY);
        put("县道", RoadType.RURAL);
        put("乡道", RoadType.RURAL);
        put("村道", RoadType.RURAL);
        put("市政道路", RoadType.MUNICIPAL);
    }};
    
    @Override
    public List<UnifiedRoadInfo> getRoadList(RoadQueryRequest request) {
        // 安徽省各地市分别查询
        List<UnifiedRoadInfo> allRoads = new ArrayList<>();
        
        String[] cities = {"hefei", "wuhu", "bangbu", "huainan", "maanshan",
            "huaibei", "tongling", "anqing", "huangshan", "chuzhou",
            "fuyang", "suzhou", "liuan", "bozhou", "chizhou", "xuancheng"};
        
        for (String city : cities) {
            if (request.getCity() == null || request.getCity().equals(city)) {
                try {
                    MunicipalPlatformAdapter cityAdapter = getCityAdapter(city);
                    List<UnifiedRoadInfo> cityRoads = cityAdapter.getRoadList(request);
                    allRoads.addAll(cityRoads);
                } catch (Exception e) {
                    log.warn("获取{}市道路数据失败: {}", city, e.getMessage());
                }
            }
        }
        
        return allRoads;
    }
}
```

### 10.4 三省对接对比

| 对比项 | 上海 | 江苏 | 安徽 |
|--------|------|------|------|
| 天地图版本 | 2024版 | 2026版 | 2024版 |
| 市政平台架构 | 微服务 | 微服务+SOA | SOA为主 |
| 公路中心接口 | WebService | WebService | WebService |
| 认证方式 | OAuth2.0 | OAuth2.0/证书 | OAuth2.0/证书 |
| 数据格式 | JSON | JSON/XML | JSON/XML |
| 地市数量 | 16区 | 13市 | 16市 |
| 特色服务 | 三维建筑 | BIM融合 | 水利专题 |
| 坐标系统 | GCJ-02 | GCJ-02 | GCJ-02 |

---

## 附录

### A. 接口汇总表

| 接口类别 | 接口名称 | 请求方式 | 接口路径 | 说明 |
|---------|---------|---------|---------|------|
| 道路查询 | 获取道路列表 | GET | /api/v1/roads | 分页查询 |
| 道路查询 | 获取道路详情 | GET | /api/v1/roads/{id} | 根据ID查询 |
| 道路查询 | 根据编码查询 | GET | /api/v1/roads/code/{code} | 根据道路编码 |
| 桩号换算 | 经纬度转桩号 | POST | /api/v1/mileage/convert | 坐标转桩号 |
| 桩号换算 | 桩号转经纬度 | GET | /api/v1/mileage/location | 桩号转坐标 |
| 病害管理 | 上报病害 | POST | /api/v1/diseases | 创建病害 |
| 病害管理 | 查询病害 | GET | /api/v1/diseases | 分页查询 |
| 病害管理 | 更新病害 | PUT | /api/v1/diseases/{id} | 更新病害 |
| 档案查询 | 获取道路档案 | GET | /api/v1/archives/{roadId} | 查询档案 |

### B. 错误码定义

| 错误码 | 错误信息 | 说明 |
|--------|---------|------|
| 200 | Success | 成功 |
| 400 | Bad Request | 请求参数错误 |
| 401 | Unauthorized | 未认证 |
| 403 | Forbidden | 无权限 |
| 404 | Not Found | 资源不存在 |
| 500 | Internal Server Error | 服务器内部错误 |
| 1001 | Road Not Found | 道路不存在 |
| 1002 | Section Not Found | 路段不存在 |
| 1003 | Invalid Coordinate | 无效坐标 |
| 1004 | Mileage Out Of Range | 桩号超出范围 |

### C. 参考资料

1. 《国家地理信息公共服务平台（天地图）API文档》
2. 《公路技术状况评定标准》(JTG 5210-2018)
3. 《城市道路养护技术规范》(CJJ 36-2016)
4. 《地下市政基础设施综合管理信息平台建设技术规范》
5. 《智慧高速公路养护管理系统技术规范》

---

**文档结束**

