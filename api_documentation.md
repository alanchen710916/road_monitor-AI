# 道路养护智能巡检APP API接口文档

## 文档信息
- **版本**: V1.0
- **基础URL**: `https://api.road-maintenance.com`
- **协议**: HTTPS
- **数据格式**: JSON
- **字符编码**: UTF-8

---

## 通用说明

### 请求格式

所有请求参数传递方式：
- GET请求：URL参数
- POST/PUT请求：JSON Body
- 文件上传：multipart/form-data

### 响应格式

```json
{
    "code": 200,
    "message": "success",
    "data": {},
    "timestamp": 1640995200000
}
```

### 错误码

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

---

## 认证接口

### 1. 用户登录

**接口地址**: `POST /api/v1/auth/login`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| username | string | 是 | 用户名 |
| password | string | 是 | 密码 |

**请求示例**:

```json
{
    "username": "inspector1",
    "password": "123456"
}
```

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "accessToken": "eyJhbGciOiJIUzI1NiIs...",
        "refreshToken": "eyJhbGciOiJIUzI1NiIs...",
        "expiresIn": 86400,
        "tokenType": "Bearer",
        "user": {
            "userId": "USER001",
            "username": "inspector1",
            "realName": "巡检员张三",
            "role": "INSPECTOR",
            "department": "养护科",
            "unitName": "南京市公路事业发展中心"
        }
    }
}
```

### 2. 刷新Token

**接口地址**: `POST /api/v1/auth/refresh`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| refreshToken | string | 是 | 刷新令牌 |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "accessToken": "eyJhbGciOiJIUzI1NiIs...",
        "expiresIn": 86400
    }
}
```

### 3. 用户登出

**接口地址**: `POST /api/v1/auth/logout`

**请求头**: `Authorization: Bearer {accessToken}`

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": null
}
```

---

## 道路接口

### 1. 获取道路列表

**接口地址**: `GET /api/v1/roads`

**请求头**: `Authorization: Bearer {accessToken}`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| page | int | 否 | 页码，默认1 |
| size | int | 否 | 每页数量，默认20 |
| keyword | string | 否 | 关键字搜索(道路名称/编码) |
| roadType | string | 否 | 道路类型 |
| province | string | 否 | 省份 |
| city | string | 否 | 城市 |
| district | string | 否 | 区县 |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "total": 1256,
        "page": 1,
        "size": 20,
        "list": [
            {
                "roadId": "R001",
                "roadCode": "G104",
                "roadName": "京福线",
                "roadType": "NATIONAL_HIGHWAY",
                "roadLevel": "HIGHWAY_CLASS1",
                "adminProvince": "江苏省",
                "adminCity": "南京市",
                "adminDistrict": "鼓楼区",
                "totalLength": 125.6,
                "laneCount": 4,
                "designSpeed": 80,
                "status": "ACTIVE",
                "createTime": "2024-01-01T00:00:00"
            }
        ]
    }
}
```

### 2. 获取道路详情

**接口地址**: `GET /api/v1/roads/{roadId}`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| roadId | string | 是 | 道路ID |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "roadId": "R001",
        "roadCode": "G104",
        "roadName": "京福线",
        "roadAlias": "京福国道",
        "roadType": "NATIONAL_HIGHWAY",
        "roadLevel": "HIGHWAY_CLASS1",
        "adminProvince": "江苏省",
        "adminCity": "南京市",
        "adminDistrict": "鼓楼区",
        "adminDept": "南京市公路事业发展中心",
        "startPoint": "南京市鼓楼区",
        "endPoint": "镇江市句容市",
        "totalLength": 125.6,
        "designSpeed": 80,
        "laneCount": 4,
        "pavementType": "沥青混凝土",
        "buildDate": "2010-06-01",
        "status": "ACTIVE",
        "geometry": {
            "type": "LineString",
            "coordinates": [[118.78, 32.06], [118.79, 32.07]]
        },
        "maintainUnit": {
            "unitId": "U001",
            "unitName": "南京市公路事业发展中心",
            "contactPerson": "张三",
            "contactPhone": "025-12345678"
        }
    }
}
```

### 3. 根据道路编码查询

**接口地址**: `GET /api/v1/roads/code/{roadCode}`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| roadCode | string | 是 | 道路编码，如G104 |

**响应示例**: 同获取道路详情

### 4. 获取道路路段列表

**接口地址**: `GET /api/v1/roads/{roadId}/sections`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| roadId | string | 是 | 道路ID |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": [
        {
            "sectionId": "S001",
            "sectionCode": "SEC001",
            "sectionName": "G104南京段K0-K10",
            "startMileage": 0,
            "endMileage": 10,
            "length": 10,
            "direction": "上行",
            "laneCount": 4,
            "pci": 85.5,
            "rqi": 88.2,
            "rdi": 92.1,
            "pssi": 88.5,
            "status": "ACTIVE"
        }
    ]
}
```

---

## 桩号换算接口

### 1. 经纬度转桩号

**接口地址**: `POST /api/v1/mileage/convert`

**请求头**: `Authorization: Bearer {accessToken}`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| longitude | decimal | 是 | 经度 |
| latitude | decimal | 是 | 纬度 |
| radius | int | 否 | 搜索半径(米)，默认100 |

**请求示例**:

```json
{
    "longitude": 118.796877,
    "latitude": 32.060255,
    "radius": 100
}
```

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "roadCode": "G104",
        "roadName": "京福线",
        "mileage": 12.345,
        "formattedMileage": "K12+345",
        "direction": "上行",
        "offset": 5.2,
        "sectionId": "S001",
        "distance": 3.5,
        "location": {
            "longitude": 118.796877,
            "latitude": 32.060255
        }
    }
}
```

### 2. 桩号转经纬度

**接口地址**: `GET /api/v1/mileage/location`

**请求头**: `Authorization: Bearer {accessToken}`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| roadCode | string | 是 | 道路编码 |
| mileage | decimal | 是 | 桩号(公里) |

**请求示例**:

```
GET /api/v1/mileage/location?roadCode=G104&mileage=12.345
```

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "roadCode": "G104",
        "mileage": 12.345,
        "formattedMileage": "K12+345",
        "longitude": 118.796877,
        "latitude": 32.060255,
        "sectionId": "S001"
    }
}
```

### 3. 批量经纬度转桩号

**接口地址**: `POST /api/v1/mileage/convert/batch`

**请求头**: `Authorization: Bearer {accessToken}`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| coordinates | array | 是 | 坐标数组 |
| radius | int | 否 | 搜索半径(米)，默认100 |

**请求示例**:

```json
{
    "coordinates": [
        {"longitude": 118.796877, "latitude": 32.060255},
        {"longitude": 118.800000, "latitude": 32.070000}
    ],
    "radius": 100
}
```

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": [
        {
            "roadCode": "G104",
            "mileage": 12.345,
            "formattedMileage": "K12+345",
            "direction": "上行"
        },
        {
            "roadCode": "G104",
            "mileage": 15.678,
            "formattedMileage": "K15+678",
            "direction": "上行"
        }
    ]
}
```

---

## 病害接口

### 1. 上报病害

**接口地址**: `POST /api/v1/diseases`

**请求头**: `Authorization: Bearer {accessToken}`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| sectionId | string | 是 | 路段ID |
| diseaseType | string | 是 | 病害类型 |
| severity | string | 是 | 严重程度 |
| longitude | decimal | 是 | 经度 |
| latitude | decimal | 是 | 纬度 |
| mileage | decimal | 否 | 桩号 |
| lanePosition | string | 否 | 车道位置 |
| area | decimal | 否 | 面积(m²) |
| length | decimal | 否 | 长度(m) |
| width | decimal | 否 | 宽度(m) |
| description | string | 否 | 描述 |
| photos | array | 否 | 照片URL数组 |

**请求示例**:

```json
{
    "sectionId": "S001",
    "diseaseType": "CRACK_LONGITUDINAL",
    "severity": "MEDIUM",
    "longitude": 118.796877,
    "latitude": 32.060255,
    "mileage": 12.345,
    "lanePosition": "第一车道",
    "length": 5.5,
    "width": 0.3,
    "description": "纵向裂缝，长度约5.5米",
    "photos": ["https://xxx.com/photo1.jpg", "https://xxx.com/photo2.jpg"]
}
```

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "diseaseId": "D001",
        "diseaseCode": "DS202501010001",
        "status": "DISCOVERED",
        "createTime": "2025-01-01T10:30:00"
    }
}
```

### 2. 获取病害列表

**接口地址**: `GET /api/v1/diseases`

**请求头**: `Authorization: Bearer {accessToken}`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| page | int | 否 | 页码，默认1 |
| size | int | 否 | 每页数量，默认20 |
| roadId | string | 否 | 道路ID |
| sectionId | string | 否 | 路段ID |
| diseaseType | string | 否 | 病害类型 |
| severity | string | 否 | 严重程度 |
| status | string | 否 | 状态 |
| startDate | string | 否 | 开始日期(yyyy-MM-dd) |
| endDate | string | 否 | 结束日期(yyyy-MM-dd) |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "total": 156,
        "page": 1,
        "size": 20,
        "list": [
            {
                "diseaseId": "D001",
                "diseaseCode": "DS202501010001",
                "diseaseType": "CRACK_LONGITUDINAL",
                "diseaseName": "纵向裂缝",
                "severity": "MEDIUM",
                "roadCode": "G104",
                "roadName": "京福线",
                "mileage": 12.345,
                "formattedMileage": "K12+345",
                "lanePosition": "第一车道",
                "status": "DISCOVERED",
                "discoverDate": "2025-01-01",
                "discoverer": "巡检员张三",
                "longitude": 118.796877,
                "latitude": 32.060255,
                "photos": ["https://xxx.com/photo1.jpg"]
            }
        ]
    }
}
```

### 3. 获取病害详情

**接口地址**: `GET /api/v1/diseases/{diseaseId}`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| diseaseId | string | 是 | 病害ID |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "diseaseId": "D001",
        "diseaseCode": "DS202501010001",
        "diseaseType": "CRACK_LONGITUDINAL",
        "diseaseName": "纵向裂缝",
        "severity": "MEDIUM",
        "sectionId": "S001",
        "roadCode": "G104",
        "roadName": "京福线",
        "mileage": 12.345,
        "formattedMileage": "K12+345",
        "lanePosition": "第一车道",
        "length": 5.5,
        "width": 0.3,
        "area": 1.65,
        "description": "纵向裂缝，长度约5.5米",
        "causeAnalysis": null,
        "suggestion": "建议采用灌缝处理",
        "status": "DISCOVERED",
        "discoverDate": "2025-01-01",
        "discoverer": "巡检员张三",
        "discoverMethod": "APP巡检",
        "longitude": 118.796877,
        "latitude": 32.060255,
        "photos": ["https://xxx.com/photo1.jpg", "https://xxx.com/photo2.jpg"],
        "createTime": "2025-01-01T10:30:00",
        "updateTime": "2025-01-01T10:30:00"
    }
}
```

### 4. 更新病害

**接口地址**: `PUT /api/v1/diseases/{diseaseId}`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| diseaseId | string | 是 | 病害ID |

**请求参数**: 同上报病害

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "diseaseId": "D001",
        "updateTime": "2025-01-01T11:00:00"
    }
}
```

### 5. 病害修复

**接口地址**: `POST /api/v1/diseases/{diseaseId}/repair`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| diseaseId | string | 是 | 病害ID |

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| repairMethod | string | 是 | 修复方法 |
| repairCost | decimal | 否 | 修复费用 |
| repairUnit | string | 是 | 修复单位 |
| photos | array | 否 | 修复后照片 |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "diseaseId": "D001",
        "status": "REPAIRED",
        "repairDate": "2025-01-05"
    }
}
```

### 6. 病害验收

**接口地址**: `POST /api/v1/diseases/{diseaseId}/verify`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| diseaseId | string | 是 | 病害ID |

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| verifyResult | string | 是 | 验收结果：PASS/REJECT |
| verifyComment | string | 否 | 验收意见 |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "diseaseId": "D001",
        "status": "VERIFIED"
    }
}
```

---

## 档案接口

### 1. 获取道路档案

**接口地址**: `GET /api/v1/archives/{roadId}`

**请求头**: `Authorization: Bearer {accessToken}`

**路径参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| roadId | string | 是 | 道路ID |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "archiveId": "A001",
        "roadId": "R001",
        "construction": {
            "buildDate": "2010-06-01",
            "buildUnit": "XX建设集团",
            "designUnit": "XX设计院",
            "constructionUnit": "XX施工公司",
            "supervisionUnit": "XX监理公司",
            "investment": 50000000,
            "contractPeriod": 365,
            "actualPeriod": 340,
            "qualityGrade": "优良"
        },
        "design": {
            "designSpeed": 80,
            "designAxleLoad": "BZZ-100",
            "designTrafficVolume": 15000,
            "laneCount": 4,
            "laneWidth": 3.75,
            "crossSlope": 2.0,
            "longitudinalSlope": 3.0,
            "minCurveRadius": 600,
            "maxLongitudinalSlope": 4.0
        },
        "pavement": {
            "structureType": "沥青混凝土",
            "surfaceLayer": "4cm AC-13",
            "surfaceThickness": 4.0,
            "middleLayer": "6cm AC-20",
            "middleThickness": 6.0,
            "bottomLayer": "8cm AC-25",
            "bottomThickness": 8.0,
            "baseCourse": "36cm 水泥稳定碎石",
            "baseThickness": 36.0,
            "subbase": "20cm 级配碎石",
            "subbaseThickness": 20.0
        },
        "maintainHistory": [
            {
                "recordId": "M001",
                "maintainDate": "2023-05-15",
                "maintainType": "PREVENTIVE",
                "maintainContent": "4cm AC-13罩面",
                "length": 10.0,
                "area": 150000.0,
                "maintainUnit": "XX养护公司",
                "cost": 2500000,
                "beforePci": 78.5,
                "afterPci": 92.3
            }
        ],
        "trafficHistory": [
            {
                "recordId": "T001",
                "recordDate": "2024-12-01",
                "vehicleCount": 25000,
                "adt": 25000,
                "aadt": 24500
            }
        ]
    }
}
```

---

## 文件接口

### 1. 上传文件

**接口地址**: `POST /api/v1/files/upload`

**请求头**: 
- `Authorization: Bearer {accessToken}`
- `Content-Type: multipart/form-data`

**请求参数**:

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| file | file | 是 | 文件 |
| type | string | 否 | 文件类型：disease/inspection/other |

**响应示例**:

```json
{
    "code": 200,
    "message": "success",
    "data": {
        "fileId": "F001",
        "fileName": "disease_photo_001.jpg",
        "fileUrl": "https://storage.road-maintenance.com/files/disease_photo_001.jpg",
        "fileSize": 2048000,
        "fileType": "image/jpeg"
    }
}
```

---

## 附录

### 枚举值定义

#### 道路类型 (roadType)

| 值 | 说明 |
|-----|------|
| NATIONAL_HIGHWAY | 国省干线 |
| MUNICIPAL | 市政道路 |
| RURAL | 农村公路 |
| EXPRESSWAY | 高速公路 |
| OTHER | 其他 |

#### 道路等级 (roadLevel)

| 值 | 说明 |
|-----|------|
| EXPRESSWAY | 快速路 |
| ARTERIAL | 主干路 |
| COLLECTOR | 次干路 |
| LOCAL | 支路 |
| HIGHWAY_CLASS1 | 一级公路 |
| HIGHWAY_CLASS2 | 二级公路 |
| HIGHWAY_CLASS3 | 三级公路 |
| HIGHWAY_CLASS4 | 四级公路 |

#### 病害类型 (diseaseType)

| 值 | 说明 |
|-----|------|
| CRACK_ALLIGATOR | 龟裂 |
| CRACK_BLOCK | 块状裂缝 |
| CRACK_LONGITUDINAL | 纵向裂缝 |
| CRACK_TRANSVERSE | 横向裂缝 |
| DEFORMATION_RUTTING | 车辙 |
| DEFORMATION_WAVE | 波浪拥包 |
| DEFORMATION_SINKING | 沉陷 |
| SURFACE_LOOSENING | 松散 |
| SURFACE_POTHOLE | 坑槽 |
| SURFACE_BLEEDING | 泛油 |
| SURFACE_POLISHING | 磨光 |
| SURFACE_PATCHING | 修补损坏 |
| OTHER | 其他 |

#### 严重程度 (severity)

| 值 | 说明 |
|-----|------|
| LIGHT | 轻度 |
| MEDIUM | 中度 |
| SEVERE | 重度 |

#### 病害状态 (status)

| 值 | 说明 |
|-----|------|
| DISCOVERED | 已发现 |
| REPORTED | 已上报 |
| ASSIGNED | 已分派 |
| PROCESSING | 处理中 |
| REPAIRED | 已修复 |
| VERIFIED | 已验收 |
| CLOSED | 已关闭 |

---

**文档结束**
