# 道路养护智能巡检APP - 技术架构设计方案

## 文档版本
- 版本号: v1.0
- 创建日期: 2024年
- 文档类型: 技术架构设计文档

---

## 目录
1. [项目概述](#1-项目概述)
2. [整体系统架构图](#2-整体系统架构图)
3. [技术栈选型](#3-技术栈选型)
4. [核心模块划分](#4-核心模块划分)
5. [API接口设计规范](#5-api接口设计规范)
6. [数据库Schema设计](#6-数据库schema设计)
7. [部署架构建议](#7-部署架构建议)
8. [安全设计方案](#8-安全设计方案)

---

## 1. 项目概述

### 1.1 项目背景
道路养护智能巡检APP是一款面向公路养护部门、市政设施管理部门的移动应用，旨在通过AI技术提升道路病害检测效率和准确性。

### 1.2 核心功能
- 实时定位获取道路基础信息
- AI智能识别道路表面病害（裂缝、坑洞、车辙等）
- 病害对比分析与治理建议
- 多源数据融合（天地图、市政平台、档案系统）

### 1.3 目标用户
- 市/县公路事业发展中心工作人员
- 市政设施管理局巡检人员
- 道路养护施工单位

---

## 2. 整体系统架构图

### 2.1 架构分层设计

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              【展示层 Presentation Layer】                    │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐              │
│  │   iOS App       │  │  Android App    │  │   Web管理端      │              │
│  │  (Swift/Kotlin) │  │   (Kotlin)      │  │   (Vue3/React)  │              │
│  └────────┬────────┘  └────────┬────────┘  └────────┬────────┘              │
└───────────┼────────────────────┼────────────────────┼────────────────────────┘
            │                    │                    │
            └────────────────────┼────────────────────┘
                                 │ HTTPS/WSS
┌────────────────────────────────┼─────────────────────────────────────────────┐
│                      【接入层 Access Layer】                                  │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                    API Gateway (Kong/Nginx)                         │    │
│  │  - 负载均衡  - 限流熔断  - 认证鉴权  - 日志监控  - 协议转换          │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└────────────────────────────────┼─────────────────────────────────────────────┘
                                 │
┌────────────────────────────────┼─────────────────────────────────────────────┐
│                      【业务服务层 Business Service Layer】                    │
│                                                                              │
│  ┌───────────────┐ ┌───────────────┐ ┌───────────────┐ ┌───────────────┐    │
│  │  用户服务      │ │  道路信息服务  │ │  病害检测服务  │ │  巡检任务服务  │    │
│  │  User Service │ │  Road Service │ │   AI Service  │ │ Inspect Svc   │    │
│  │   (Go/Java)   │ │   (Go/Java)   │ │   (Python)    │ │   (Go/Java)   │    │
│  └───────┬───────┘ └───────┬───────┘ └───────┬───────┘ └───────┬───────┘    │
│          │                 │                 │                 │            │
│  ┌───────┴───────┐ ┌───────┴───────┐ ┌───────┴───────┐ ┌───────┴───────┐    │
│  │  文件存储服务  │ │  通知推送服务  │ │  报表统计服务  │ │  系统管理服务  │    │
│  │  File Service │ │  Push Service │ │ Report Service│ │  Admin Service│    │
│  │   (Go/Java)   │ │   (Go/Java)   │ │   (Go/Java)   │ │   (Go/Java)   │    │
│  └───────────────┘ └───────────────┘ └───────────────┘ └───────────────┘    │
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                    服务注册与发现 (Consul/Nacos)                     │    │
│  │                    配置中心 (Apollo/Nacos)                          │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└────────────────────────────────┼─────────────────────────────────────────────┘
                                 │
┌────────────────────────────────┼─────────────────────────────────────────────┐
│                      【AI/算法层 AI/Algorithm Layer】                         │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                    AI推理引擎 (TensorRT/ONNX Runtime)               │    │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌────────────┐ │    │
│  │  │ 裂缝检测模型 │  │ 坑洞检测模型 │  │ 车辙检测模型 │  │ 病害分类模型│ │    │
│  │  │ (YOLOv8)    │  │ (YOLOv8)    │  │ (DeepLab)   │  │ (ResNet)   │ │    │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  └────────────┘ │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │                    模型训练平台 (MLflow/Kubeflow)                   │    │
│  │  - 数据标注  - 模型训练  - 模型评估  - 模型部署                      │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└────────────────────────────────┼─────────────────────────────────────────────┘
                                 │
┌────────────────────────────────┼─────────────────────────────────────────────┐
│                      【数据层 Data Layer】                                    │
│  ┌───────────────┐ ┌───────────────┐ ┌───────────────┐ ┌───────────────┐    │
│  │   MySQL       │ │   MongoDB     │ │   Redis       │ │  Elasticsearch │    │
│  │  (主数据库)    │ │  (文档存储)    │ │  (缓存)       │ │  (搜索引擎)    │    │
│  └───────────────┘ └───────────────┘ └───────────────┘ └───────────────┘    │
│                                                                              │
│  ┌───────────────┐ ┌───────────────┐ ┌───────────────┐ ┌───────────────┐    │
│  │   MinIO       │ │   Kafka       │ │  ClickHouse   │ │   TiDB        │    │
│  │  (对象存储)    │ │  (消息队列)    │ │  (时序分析)    │ │  (分布式DB)   │    │
│  └───────────────┘ └───────────────┘ └───────────────┘ └───────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                 │
┌────────────────────────────────┼─────────────────────────────────────────────┐
│                      【外部集成层 External Integration Layer】                │
│  ┌───────────────┐ ┌───────────────┐ ┌───────────────┐ ┌───────────────┐    │
│  │  天地图·山东   │ │  天地图·江苏   │ │  天地图·广东   │ │  其他省份节点  │    │
│  │  (GIS服务)    │ │  (GIS服务)    │ │  (GIS服务)    │ │  (GIS服务)    │    │
│  └───────────────┘ └───────────────┘ └───────────────┘ └───────────────┘    │
│                                                                              │
│  ┌─────────────────────────────────┐ ┌─────────────────────────────────┐    │
│  │   城市市政设施综合管理平台        │ │   市/县公路事业发展中心系统       │    │
│  │   (市政道路档案)                 │ │   (国省干线档案)                 │    │
│  └─────────────────────────────────┘ └─────────────────────────────────┘    │
│                                                                              │
│  ┌─────────────────────────────────┐ ┌─────────────────────────────────┐    │
│  │      统一身份认证平台            │ │       短信/推送服务平台          │    │
│  └─────────────────────────────────┘ └─────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 2.2 架构设计原则

| 原则 | 说明 |
|------|------|
| **高内聚低耦合** | 微服务按业务领域拆分，服务间通过API通信 |
| **无状态设计** | 业务服务无状态，状态存储在外部缓存/数据库 |
| **容错设计** | 服务熔断、降级、限流，保障系统稳定性 |
| **可扩展性** | 支持水平扩展，应对业务增长 |
| **安全性** | 全链路加密、身份认证、权限控制 |

---

## 3. 技术栈选型

### 3.1 前端技术栈

| 层级 | 技术选型 | 版本建议 | 选型理由 |
|------|----------|----------|----------|
| **跨平台框架** | Flutter | 3.x | 一套代码支持iOS/Android，开发效率高，UI渲染性能优秀 |
| **状态管理** | Riverpod / Bloc | 最新版 | 响应式状态管理，代码可测试性强 |
| **地图组件** | 高德地图SDK / 天地图SDK | 最新版 | 支持离线地图、定位精准、符合政策要求 |
| **图片处理** | image_picker + custom painter | - | 拍照、图片编辑、标注功能 |
| **网络请求** | Dio | 5.x | 功能强大，支持拦截器、缓存、断点续传 |
| **本地存储** | Hive / SQLite | - | 轻量级本地数据库，支持离线数据缓存 |
| **Web管理端** | Vue3 + TypeScript + Element Plus | 3.x | 现代化前端框架，组件丰富，开发效率高 |

### 3.2 后端技术栈

| 服务类型 | 技术选型 | 版本建议 | 选型理由 |
|----------|----------|----------|----------|
| **主服务框架** | Go (Gin/Echo) | 1.21+ | 高性能、低延迟、并发能力强、部署简单 |
| **AI服务框架** | Python (FastAPI) | 3.10+ | 异步高性能，AI生态丰富，模型部署友好 |
| **API网关** | Kong / Nginx | 最新版 | 功能丰富，支持插件扩展，社区活跃 |
| **服务注册发现** | Consul / Nacos | 最新版 | 支持健康检查、配置管理、多环境部署 |
| **消息队列** | Apache Kafka | 3.x | 高吞吐、持久化、支持流处理 |
| **任务调度** | XXL-Job / CronJob | 最新版 | 分布式任务调度，可视化界面 |

### 3.3 数据库技术栈

| 数据类型 | 技术选型 | 用途 |
|----------|----------|------|
| **关系型数据库** | MySQL 8.0 / TiDB | 核心业务数据存储，支持分布式扩展 |
| **文档数据库** | MongoDB 6.x | 非结构化数据（病害详情、检测报告） |
| **缓存数据库** | Redis 7.x Cluster | 会话缓存、热点数据、分布式锁 |
| **搜索引擎** | Elasticsearch 8.x | 道路信息搜索、病害记录检索 |
| **时序数据库** | ClickHouse / InfluxDB | 巡检轨迹、设备状态监控数据 |
| **对象存储** | MinIO / 阿里云OSS | 图片、视频、文档文件存储 |

### 3.4 AI/机器学习技术栈

| 组件 | 技术选型 | 用途 |
|------|----------|------|
| **深度学习框架** | PyTorch 2.x | 模型训练与推理 |
| **模型推理引擎** | TensorRT / ONNX Runtime | 高性能模型推理加速 |
| **目标检测** | YOLOv8 / RT-DETR | 裂缝、坑洞等病害检测 |
| **图像分割** | DeepLabV3+ / SAM | 病害区域精确分割 |
| **图像分类** | ResNet / EfficientNet | 病害类型分类 |
| **模型服务化** | Triton Inference Server | 模型部署与服务化 |
| **MLOps平台** | MLflow / Kubeflow | 模型生命周期管理 |

### 3.5 云服务与基础设施

| 类别 | 推荐方案 | 说明 |
|------|----------|------|
| **容器编排** | Kubernetes 1.28+ | 容器化部署，自动扩缩容 |
| **CI/CD** | GitLab CI / Jenkins / ArgoCD | 自动化构建、测试、部署 |
| **监控告警** | Prometheus + Grafana + AlertManager | 指标监控、可视化、告警 |
| **日志收集** | ELK Stack (Elasticsearch + Logstash + Kibana) | 日志集中收集与分析 |
| **链路追踪** | Jaeger / SkyWalking | 分布式链路追踪 |
| **云服务商** | 阿里云/华为云/腾讯云 | 符合政府项目合规要求 |

---

## 4. 核心模块划分

### 4.1 模块架构图

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          道路养护智能巡检APP - 模块架构                        │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         用户认证模块 (Auth Module)                   │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 账号登录  │ │ 短信验证  │ │ 实名认证  │ │ 权限管理  │ │ 组织架构  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         定位与地图模块 (Map Module)                  │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ GPS定位   │ │ 地图显示  │ │ 道路匹配  │ │ 轨迹记录  │ │ 离线地图  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         道路信息模块 (Road Module)                   │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 道路查询  │ │ 档案查看  │ │ 历史记录  │ │ 数据同步  │ │ 缓存管理  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         AI检测模块 (AI Module)                       │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 裂缝检测  │ │ 坑洞检测  │ │ 车辙检测  │ │ 病害分类  │ │ 治理建议  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         巡检任务模块 (Inspect Module)                │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 任务创建  │ │ 任务分配  │ │ 进度跟踪  │ │ 结果上报  │ │ 任务审核  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         数据同步模块 (Sync Module)                   │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 天地图对接│ │ 市政平台  │ │ 公路中心  │ │ 增量同步  │ │ 冲突处理  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         报表统计模块 (Report Module)                 │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 巡检统计  │ │ 病害分析  │ │ 趋势预测  │ │ 导出报表  │ │ 数据大屏  │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 4.2 各模块详细职责

#### 4.2.1 用户认证模块 (Auth Service)

| 功能 | 说明 |
|------|------|
| 账号登录 | 支持手机号+密码、短信验证码登录 |
| 实名认证 | 对接政府统一身份认证平台 |
| 权限管理 | RBAC权限模型，支持角色、部门、数据权限 |
| 组织架构 | 管理省-市-县-部门多级组织架构 |
| 单点登录 | 支持与其他政务系统集成 |

#### 4.2.2 定位与地图模块 (Map Service)

| 功能 | 说明 |
|------|------|
| GPS定位 | 高精度定位，支持GPS/北斗/GLONASS |
| 地图显示 | 集成天地图、高德地图，支持图层切换 |
| 道路匹配 | 将GPS坐标匹配到最近道路 |
| 轨迹记录 | 记录巡检轨迹，支持离线存储 |
| 离线地图 | 支持离线地图下载，无网络环境使用 |

#### 4.2.3 道路信息模块 (Road Service)

| 功能 | 说明 |
|------|------|
| 道路查询 | 根据位置、名称、编号查询道路信息 |
| 档案查看 | 查看道路建设时间、建设单位、维护单位等 |
| 技术资料 | 沥青材料、级配设置等技术参数 |
| 数据同步 | 与外部系统同步道路档案数据 |
| 缓存管理 | 本地缓存常用道路信息 |

#### 4.2.4 AI检测模块 (AI Service)

| 功能 | 说明 |
|------|------|
| 裂缝检测 | 识别裂缝位置、长度、宽度、类型 |
| 坑洞检测 | 识别坑洞位置、面积、深度 |
| 车辙检测 | 识别车辙深度、分布范围 |
| 病害分类 | 自动分类病害类型和严重程度 |
| 治理建议 | 基于病害类型给出治理方案 |

#### 4.2.5 巡检任务模块 (Inspect Service)

| 功能 | 说明 |
|------|------|
| 任务创建 | 创建巡检计划，指定路段、人员、时间 |
| 任务分配 | 将任务分配给具体巡检人员 |
| 进度跟踪 | 实时跟踪任务执行进度 |
| 结果上报 | 上报巡检结果，包括照片、位置、病害 |
| 任务审核 | 审核巡检结果，确认病害等级 |

#### 4.2.6 数据同步模块 (Sync Service)

| 功能 | 说明 |
|------|------|
| 天地图对接 | 对接各省天地图节点获取GIS数据 |
| 市政平台 | 对接城市市政设施综合管理平台 |
| 公路中心 | 对接市/县公路事业发展中心系统 |
| 增量同步 | 支持增量数据同步，减少传输量 |
| 冲突处理 | 处理数据同步冲突 |

---

## 5. API接口设计规范

### 5.1 RESTful API设计原则

```
1. URL设计规范
   - 使用小写字母，单词间用连字符(-)分隔
   - 使用名词复数形式表示资源集合
   - 避免使用动词，使用HTTP方法表示操作

2. HTTP方法使用
   - GET: 获取资源
   - POST: 创建资源
   - PUT: 全量更新资源
   - PATCH: 部分更新资源
   - DELETE: 删除资源

3. 状态码规范
   - 200 OK: 请求成功
   - 201 Created: 创建成功
   - 400 Bad Request: 请求参数错误
   - 401 Unauthorized: 未认证
   - 403 Forbidden: 无权限
   - 404 Not Found: 资源不存在
   - 500 Internal Server Error: 服务器错误

4. 响应格式规范
   {
     "code": 0,           // 业务状态码，0表示成功
     "message": "success", // 状态描述
     "data": {},          // 响应数据
     "timestamp": 1234567890 // 时间戳
   }
```

### 5.2 接口列表

#### 5.2.1 用户认证接口

```yaml
# 用户登录
POST /api/v1/auth/login
Request:
  {
    "phone": "13800138000",
    "password": "encrypted_password",
    "captcha": "1234",
    "deviceId": "device_uuid"
  }
Response:
  {
    "code": 0,
    "message": "success",
    "data": {
      "accessToken": "eyJhbGciOiJIUzI1NiIs...",
      "refreshToken": "eyJhbGciOiJIUzI1NiIs...",
      "expiresIn": 7200,
      "user": {
        "id": "user_001",
        "name": "张三",
        "phone": "13800138000",
        "department": "市公路事业发展中心",
        "role": "inspector"
      }
    }
  }

# 发送验证码
POST /api/v1/auth/sms-code
Request:
  {
    "phone": "13800138000",
    "type": "login"  // login/reset_password/bind
  }

# 刷新Token
POST /api/v1/auth/refresh-token
Request:
  {
    "refreshToken": "eyJhbGciOiJIUzI1NiIs..."
  }

# 退出登录
POST /api/v1/auth/logout
Headers:
  Authorization: Bearer {access_token}
```

#### 5.2.2 道路信息接口

```yaml
# 根据位置查询附近道路
GET /api/v1/roads/nearby
Parameters:
  - latitude: 36.6683 (required)
  - longitude: 116.9975 (required)
  - radius: 1000 (optional, default 1000m)
  - roadType: national (optional, national/provincial/municipal)
Response:
  {
    "code": 0,
    "data": {
      "roads": [
        {
          "id": "road_001",
          "name": "G104京福线",
          "type": "national",
          "level": "一级公路",
          "startPoint": "济南",
          "endPoint": "泰安",
          "length": 85000,
          "buildDate": "2015-06-01",
          "maintainUnit": "济南市公路事业发展中心",
          "distance": 150  // 距离当前位置(米)
        }
      ]
    }
  }

# 获取道路详细信息
GET /api/v1/roads/{roadId}
Response:
  {
    "code": 0,
    "data": {
      "id": "road_001",
      "name": "G104京福线",
      "type": "national",
      "code": "G104",
      "section": "K100-K110",
      "buildDate": "2015-06-01",
      "buildUnit": "山东省交通厅",
      "maintainUnit": "济南市公路事业发展中心",
      "technicalData": {
        "asphaltType": "SBS改性沥青",
        "aggregateGradation": "AC-13C",
        "pavementStructure": "4cmAC-13C+6cmAC-20C+8cmAC-25C",
        "designLife": 15
      },
      "history": [
        {
          "date": "2023-05-01",
          "type": "大中修",
          "content": "路面铣刨重铺"
        }
      ]
    }
  }

# 搜索道路
GET /api/v1/roads/search
Parameters:
  - keyword: G104 (required)
  - province: 山东省 (optional)
  - city: 济南市 (optional)
  - page: 1 (optional)
  - size: 20 (optional)
```

#### 5.2.3 AI病害检测接口

```yaml
# 上传图片进行病害检测
POST /api/v1/ai/detect
Content-Type: multipart/form-data
Request:
  - image: [File] 道路照片
  - roadId: road_001 (optional)
  - location: {"latitude": 36.6683, "longitude": 116.9975} (optional)
Response:
  {
    "code": 0,
    "data": {
      "detectId": "det_001",
      "status": "completed",
      "results": [
        {
          "type": "crack",
          "typeName": "裂缝",
          "subtype": "longitudinal",
          "subtypeName": "纵向裂缝",
          "severity": "moderate",
          "confidence": 0.95,
          "bbox": [100, 200, 300, 400],
          "measurements": {
            "length": 2.5,      // 长度(米)
            "width": 0.005,     // 宽度(米)
            "area": 0.125       // 面积(平方米)
          },
          "suggestion": {
            "method": "灌缝处理",
            "material": "改性乳化沥青",
            "priority": "medium",
            "estimatedCost": 500
          }
        },
        {
          "type": "pothole",
          "typeName": "坑洞",
          "severity": "severe",
          "confidence": 0.92,
          "bbox": [500, 600, 700, 800],
          "measurements": {
            "diameter": 0.8,
            "depth": 0.15,
            "area": 0.5
          },
          "suggestion": {
            "method": "坑洞修补",
            "material": "冷补沥青混合料",
            "priority": "high",
            "estimatedCost": 2000
          }
        }
      ],
      "annotatedImage": "https://storage.example.com/det_001_annotated.jpg",
      "processingTime": 1.5
    }
  }

# 批量病害检测
POST /api/v1/ai/detect/batch
Request:
  {
    "images": [
      {"url": "https://.../img1.jpg", "roadId": "road_001"},
      {"url": "https://.../img2.jpg", "roadId": "road_002"}
    ]
  }
Response:
  {
    "code": 0,
    "data": {
      "batchId": "batch_001",
      "status": "processing",
      "total": 10,
      "completed": 0,
      "callbackUrl": "https://app.example.com/callback/batch_001"
    }
  }

# 查询检测任务状态
GET /api/v1/ai/detect/{detectId}/status
Response:
  {
    "code": 0,
    "data": {
      "detectId": "det_001",
      "status": "completed",  // pending/processing/completed/failed
      "progress": 100,
      "createdAt": "2024-01-15T10:30:00Z",
      "completedAt": "2024-01-15T10:30:02Z"
    }
  }

# 获取病害类型列表
GET /api/v1/ai/disease-types
Response:
  {
    "code": 0,
    "data": {
      "types": [
        {
          "code": "crack",
          "name": "裂缝",
          "subtypes": [
            {"code": "longitudinal", "name": "纵向裂缝"},
            {"code": "transverse", "name": "横向裂缝"},
            {"code": "alligator", "name": "网状裂缝"},
            {"code": "edge", "name": "边缘裂缝"}
          ]
        },
        {
          "code": "pothole",
          "name": "坑洞",
          "subtypes": []
        },
        {
          "code": "rutting",
          "name": "车辙",
          "subtypes": []
        },
        {
          "code": "raveling",
          "name": "松散",
          "subtypes": []
        }
      ]
    }
  }
```

#### 5.2.4 巡检任务接口

```yaml
# 创建巡检任务
POST /api/v1/inspections/tasks
Request:
  {
    "name": "G104国道月度巡检",
    "roadId": "road_001",
    "startPoint": {"latitude": 36.6683, "longitude": 116.9975},
    "endPoint": {"latitude": 36.7000, "longitude": 117.0000},
    "startDate": "2024-01-20",
    "endDate": "2024-01-25",
    "assignees": ["user_001", "user_002"],
    "requirements": ["crack", "pothole", "rutting"],
    "priority": "high"
  }
Response:
  {
    "code": 0,
    "data": {
      "taskId": "task_001",
      "status": "assigned",
      "createdAt": "2024-01-15T10:30:00Z"
    }
  }

# 获取任务列表
GET /api/v1/inspections/tasks
Parameters:
  - status: assigned (optional)
  - startDate: 2024-01-01 (optional)
  - endDate: 2024-01-31 (optional)
  - page: 1 (optional)
  - size: 20 (optional)

# 获取任务详情
GET /api/v1/inspections/tasks/{taskId}
Response:
  {
    "code": 0,
    "data": {
      "id": "task_001",
      "name": "G104国道月度巡检",
      "road": {
        "id": "road_001",
        "name": "G104京福线"
      },
      "status": "in_progress",
      "assignees": [
        {"id": "user_001", "name": "张三"}
      ],
      "progress": {
        "total": 10000,    // 总里程(米)
        "completed": 3500, // 已完成(米)
        "percentage": 35
      },
      "records": [
        {
          "id": "rec_001",
          "location": {"latitude": 36.6700, "longitude": 116.9980},
          "time": "2024-01-20T09:30:00Z",
          "diseases": 3,
          "images": 5
        }
      ]
    }
  }

# 上报巡检记录
POST /api/v1/inspections/tasks/{taskId}/records
Content-Type: multipart/form-data
Request:
  - location: {"latitude": 36.6700, "longitude": 116.9980}
  - timestamp: 1705737000
  - images: [File, File, File]
  - notes: "路面出现多处裂缝"
Response:
  {
    "code": 0,
    "data": {
      "recordId": "rec_001",
      "detectResults": [
        // AI检测结果
      ]
    }
  }

# 开始巡检任务
PUT /api/v1/inspections/tasks/{taskId}/start

# 完成任务
PUT /api/v1/inspections/tasks/{taskId}/complete

# 获取巡检轨迹
GET /api/v1/inspections/tasks/{taskId}/track
Response:
  {
    "code": 0,
    "data": {
      "points": [
        {"latitude": 36.6683, "longitude": 116.9975, "timestamp": 1705737000},
        {"latitude": 36.6690, "longitude": 116.9980, "timestamp": 1705737060}
      ],
      "totalDistance": 3500
    }
  }
```

#### 5.2.5 病害记录接口

```yaml
# 创建病害记录
POST /api/v1/diseases
Request:
  {
    "roadId": "road_001",
    "location": {"latitude": 36.6700, "longitude": 116.9980},
    "type": "crack",
    "subtype": "longitudinal",
    "severity": "moderate",
    "measurements": {
      "length": 2.5,
      "width": 0.005
    },
    "images": ["https://.../img1.jpg"],
    "detectId": "det_001",
    "suggestion": {
      "method": "灌缝处理",
      "material": "改性乳化沥青"
    }
  }
Response:
  {
    "code": 0,
    "data": {
      "diseaseId": "dis_001",
      "status": "pending_review"
    }
  }

# 获取病害列表
GET /api/v1/diseases
Parameters:
  - roadId: road_001 (optional)
  - type: crack (optional)
  - severity: moderate (optional)
  - status: pending_review (optional)
  - startDate: 2024-01-01 (optional)
  - endDate: 2024-01-31 (optional)
  - page: 1
  - size: 20

# 获取病害详情
GET /api/v1/diseases/{diseaseId}
Response:
  {
    "code": 0,
    "data": {
      "id": "dis_001",
      "road": {
        "id": "road_001",
        "name": "G104京福线",
        "section": "K105+500"
      },
      "location": {"latitude": 36.6700, "longitude": 116.9980},
      "type": "crack",
      "typeName": "裂缝",
      "subtype": "longitudinal",
      "subtypeName": "纵向裂缝",
      "severity": "moderate",
      "severityName": "中等",
      "measurements": {
        "length": 2.5,
        "width": 0.005,
        "area": 0.0125
      },
      "images": [
        {"url": "https://.../original.jpg", "type": "original"},
        {"url": "https://.../annotated.jpg", "type": "annotated"}
      ],
      "suggestion": {
        "method": "灌缝处理",
        "material": "改性乳化沥青",
        "priority": "medium",
        "estimatedCost": 500
      },
      "status": "confirmed",
      "createdBy": {"id": "user_001", "name": "张三"},
      "createdAt": "2024-01-20T09:30:00Z",
      "reviewedBy": {"id": "user_002", "name": "李四"},
      "reviewedAt": "2024-01-21T10:00:00Z"
    }
  }

# 审核病害记录
PUT /api/v1/diseases/{diseaseId}/review
Request:
  {
    "status": "confirmed",  // confirmed/rejected
    "comment": "确认病害等级",
    "modifiedSeverity": "severe"  // 可选，修改严重程度
  }

# 更新病害状态（修复完成）
PUT /api/v1/diseases/{diseaseId}/repair
Request:
  {
    "repairDate": "2024-01-25",
    "repairMethod": "灌缝处理",
    "repairMaterial": "改性乳化沥青",
    "cost": 500,
    "images": ["https://.../repaired.jpg"],
    "remark": "修复完成"
  }
```

#### 5.2.6 数据同步接口

```yaml
# 触发数据同步
POST /api/v1/sync/trigger
Request:
  {
    "source": "tianditu_shandong",  // tianditu_*/municipal_platform/highway_center
    "dataType": "road_info",  // road_info/disease_record
    "syncType": "incremental",  // incremental/full
    "dateRange": {
      "start": "2024-01-01",
      "end": "2024-01-31"
    }
  }
Response:
  {
    "code": 0,
    "data": {
      "syncId": "sync_001",
      "status": "running",
      "estimatedTime": 300
    }
  }

# 查询同步状态
GET /api/v1/sync/{syncId}/status
Response:
  {
    "code": 0,
    "data": {
      "syncId": "sync_001",
      "status": "completed",
      "progress": 100,
      "statistics": {
        "total": 1000,
        "success": 998,
        "failed": 2
      },
      "startedAt": "2024-01-15T10:00:00Z",
      "completedAt": "2024-01-15T10:05:00Z"
    }
  }

# 获取同步历史
GET /api/v1/sync/history
Parameters:
  - source: tianditu_shandong (optional)
  - page: 1
  - size: 20
```

#### 5.2.7 报表统计接口

```yaml
# 获取巡检统计
GET /api/v1/reports/inspection-stats
Parameters:
  - startDate: 2024-01-01 (required)
  - endDate: 2024-01-31 (required)
  - province: 山东省 (optional)
  - city: 济南市 (optional)
Response:
  {
    "code": 0,
    "data": {
      "totalTasks": 150,
      "completedTasks": 145,
      "totalDistance": 1250000,  // 米
      "totalRecords": 3200,
      "totalDiseases": 850,
      "byType": {
        "crack": 400,
        "pothole": 200,
        "rutting": 150,
        "raveling": 100
      },
      "bySeverity": {
        "light": 300,
        "moderate": 400,
        "severe": 150
      }
    }
  }

# 获取道路病害统计
GET /api/v1/reports/road-disease-stats
Parameters:
  - roadId: road_001 (optional)
  - startDate: 2024-01-01 (required)
  - endDate: 2024-01-31 (required)

# 导出报表
POST /api/v1/reports/export
Request:
  {
    "reportType": "inspection_monthly",
    "format": "excel",  // excel/pdf
    "parameters": {
      "month": "2024-01",
      "province": "山东省"
    }
  }
Response:
  {
    "code": 0,
    "data": {
      "exportId": "exp_001",
      "status": "processing",
      "downloadUrl": "https://.../report.xlsx"
    }
  }

# 获取数据大屏数据
GET /api/v1/reports/dashboard
Response:
  {
    "code": 0,
    "data": {
      "overview": {
        "totalRoads": 1250,
        "totalLength": 8500000,
        "todayInspections": 15,
        "pendingDiseases": 320
      },
      "diseaseTrend": [
        {"date": "2024-01-01", "count": 25},
        {"date": "2024-01-02", "count": 30}
      ],
      "hotspots": [
        {"roadId": "road_001", "name": "G104京福线", "diseaseCount": 85}
      ]
    }
  }
```

---

## 6. 数据库Schema设计

### 6.1 数据库架构

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          数据库架构设计                                      │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        MySQL (核心业务数据)                          │   │
│  │  - 用户表、道路表、病害表、巡检任务表                                 │   │
│  │  - 使用主从复制，读写分离                                            │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        MongoDB (文档数据)                            │   │
│  │  - 病害检测报告、AI识别结果、技术资料                                 │   │
│  │  - 灵活的Schema，支持复杂嵌套结构                                     │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        Redis (缓存层)                                │   │
│  │  - 用户会话、热点数据、分布式锁                                       │   │
│  │  - Cluster模式，支持高可用                                           │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        Elasticsearch (搜索)                          │   │
│  │  - 道路信息全文搜索、病害记录检索                                     │   │
│  │  - 支持地理位置搜索                                                  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        MinIO (对象存储)                              │   │
│  │  - 图片、视频、文档文件存储                                          │   │
│  │  - 支持图片缩略图、CDN加速                                           │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        ClickHouse (时序分析)                         │   │
│  │  - 巡检轨迹、设备状态、统计报表                                       │   │
│  │  - 高性能分析查询                                                    │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 6.2 MySQL核心表结构

#### 6.2.1 用户相关表

```sql
-- 用户表
CREATE TABLE `sys_user` (
  `id` VARCHAR(32) PRIMARY KEY COMMENT '用户ID',
  `username` VARCHAR(50) NOT NULL COMMENT '用户名',
  `password` VARCHAR(255) NOT NULL COMMENT '密码(加密)',
  `phone` VARCHAR(20) NOT NULL COMMENT '手机号',
  `email` VARCHAR(100) COMMENT '邮箱',
  `real_name` VARCHAR(50) COMMENT '真实姓名',
  `id_card` VARCHAR(18) COMMENT '身份证号',
  `avatar` VARCHAR(255) COMMENT '头像URL',
  `department_id` VARCHAR(32) COMMENT '部门ID',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 0-禁用 1-启用',
  `last_login_time` DATETIME COMMENT '最后登录时间',
  `last_login_ip` VARCHAR(50) COMMENT '最后登录IP',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY `uk_phone` (`phone`),
  UNIQUE KEY `uk_username` (`username`)
) ENGINE=InnoDB COMMENT='用户表';

-- 部门表
CREATE TABLE `sys_department` (
  `id` VARCHAR(32) PRIMARY KEY,
  `parent_id` VARCHAR(32) DEFAULT '0' COMMENT '父部门ID',
  `name` VARCHAR(100) NOT NULL COMMENT '部门名称',
  `code` VARCHAR(50) COMMENT '部门编码',
  `type` VARCHAR(20) COMMENT '类型: province/city/county/department',
  `province` VARCHAR(50) COMMENT '省份',
  `city` VARCHAR(50) COMMENT '城市',
  `county` VARCHAR(50) COMMENT '区县',
  `address` VARCHAR(255) COMMENT '地址',
  `contact_phone` VARCHAR(20) COMMENT '联系电话',
  `sort_order` INT DEFAULT 0 COMMENT '排序',
  `status` TINYINT DEFAULT 1,
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='部门表';

-- 角色表
CREATE TABLE `sys_role` (
  `id` VARCHAR(32) PRIMARY KEY,
  `name` VARCHAR(50) NOT NULL COMMENT '角色名称',
  `code` VARCHAR(50) NOT NULL COMMENT '角色编码',
  `description` VARCHAR(255) COMMENT '描述',
  `data_scope` TINYINT DEFAULT 1 COMMENT '数据范围: 1-全部 2-本部门 3-本部门及下级 4-仅本人',
  `status` TINYINT DEFAULT 1,
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='角色表';

-- 用户角色关联表
CREATE TABLE `sys_user_role` (
  `id` VARCHAR(32) PRIMARY KEY,
  `user_id` VARCHAR(32) NOT NULL,
  `role_id` VARCHAR(32) NOT NULL,
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uk_user_role` (`user_id`, `role_id`)
) ENGINE=InnoDB COMMENT='用户角色关联表';

-- 权限表
CREATE TABLE `sys_permission` (
  `id` VARCHAR(32) PRIMARY KEY,
  `parent_id` VARCHAR(32) DEFAULT '0',
  `name` VARCHAR(50) NOT NULL COMMENT '权限名称',
  `code` VARCHAR(100) NOT NULL COMMENT '权限编码',
  `type` TINYINT COMMENT '类型: 1-菜单 2-按钮 3-接口',
  `path` VARCHAR(255) COMMENT '路径',
  `icon` VARCHAR(50) COMMENT '图标',
  `sort_order` INT DEFAULT 0,
  `status` TINYINT DEFAULT 1
) ENGINE=InnoDB COMMENT='权限表';

-- 角色权限关联表
CREATE TABLE `sys_role_permission` (
  `id` VARCHAR(32) PRIMARY KEY,
  `role_id` VARCHAR(32) NOT NULL,
  `permission_id` VARCHAR(32) NOT NULL,
  UNIQUE KEY `uk_role_perm` (`role_id`, `permission_id`)
) ENGINE=InnoDB COMMENT='角色权限关联表';
```

#### 6.2.2 道路信息表

```sql
-- 道路表
CREATE TABLE `road` (
  `id` VARCHAR(32) PRIMARY KEY,
  `name` VARCHAR(100) NOT NULL COMMENT '道路名称',
  `code` VARCHAR(50) COMMENT '道路编码',
  `type` VARCHAR(20) COMMENT '类型: national/provincial/county/municipal',
  `type_name` VARCHAR(20) COMMENT '类型名称',
  `level` VARCHAR(20) COMMENT '等级: 高速/一级/二级/三级/四级',
  `province` VARCHAR(50) COMMENT '省份',
  `city` VARCHAR(50) COMMENT '城市',
  `county` VARCHAR(50) COMMENT '区县',
  `start_point` VARCHAR(100) COMMENT '起点',
  `end_point` VARCHAR(100) COMMENT '终点',
  `start_mileage` DECIMAL(10,3) COMMENT '起点桩号',
  `end_mileage` DECIMAL(10,3) COMMENT '终点桩号',
  `length` INT COMMENT '长度(米)',
  `width` DECIMAL(5,2) COMMENT '宽度(米)',
  `lane_count` INT COMMENT '车道数',
  `design_speed` INT COMMENT '设计速度(km/h)',
  `build_date` DATE COMMENT '建成日期',
  `build_unit` VARCHAR(100) COMMENT '建设单位',
  `maintain_unit_id` VARCHAR(32) COMMENT '维护单位ID',
  `maintain_unit_name` VARCHAR(100) COMMENT '维护单位名称',
  `technical_data_id` VARCHAR(32) COMMENT '技术资料ID',
  `status` TINYINT DEFAULT 1 COMMENT '状态: 0-废弃 1-正常',
  `geometry` GEOMETRY COMMENT '道路几何(线)',
  `source` VARCHAR(50) COMMENT '数据来源',
  `source_id` VARCHAR(100) COMMENT '源系统ID',
  `sync_time` DATETIME COMMENT '同步时间',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  SPATIAL INDEX `idx_geometry` (`geometry`),
  INDEX `idx_province_city` (`province`, `city`),
  INDEX `idx_type` (`type`),
  INDEX `idx_maintain_unit` (`maintain_unit_id`)
) ENGINE=InnoDB COMMENT='道路表';

-- 道路技术资料表
CREATE TABLE `road_technical_data` (
  `id` VARCHAR(32) PRIMARY KEY,
  `road_id` VARCHAR(32) NOT NULL,
  `asphalt_type` VARCHAR(50) COMMENT '沥青类型',
  `aggregate_gradation` VARCHAR(50) COMMENT '集料级配',
  `pavement_structure` VARCHAR(255) COMMENT '路面结构',
  `design_life` INT COMMENT '设计使用年限',
  `subgrade_type` VARCHAR(50) COMMENT '路基类型',
  `drainage_type` VARCHAR(50) COMMENT '排水类型',
  `traffic_volume` INT COMMENT '设计交通量',
  `load_standard` VARCHAR(50) COMMENT '荷载标准',
  `climate_zone` VARCHAR(50) COMMENT '气候分区',
  `other_params` JSON COMMENT '其他技术参数',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='道路技术资料表';

-- 道路历史记录表
CREATE TABLE `road_history` (
  `id` VARCHAR(32) PRIMARY KEY,
  `road_id` VARCHAR(32) NOT NULL,
  `event_type` VARCHAR(50) COMMENT '事件类型: 大中修/小修/改建/扩建',
  `event_date` DATE COMMENT '事件日期',
  `content` TEXT COMMENT '事件内容',
  `cost` DECIMAL(15,2) COMMENT '费用',
  `contractor` VARCHAR(100) COMMENT '施工单位',
  `documents` JSON COMMENT '相关文档',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='道路历史记录表';
```

#### 6.2.3 病害记录表

```sql
-- 病害表
CREATE TABLE `disease` (
  `id` VARCHAR(32) PRIMARY KEY,
  `disease_no` VARCHAR(50) COMMENT '病害编号',
  `road_id` VARCHAR(32) NOT NULL,
  `road_name` VARCHAR(100) COMMENT '道路名称',
  `road_section` VARCHAR(50) COMMENT '路段(桩号)',
  `location_lat` DECIMAL(10, 8) COMMENT '纬度',
  `location_lng` DECIMAL(11, 8) COMMENT '经度',
  `location` GEOMETRY COMMENT '位置点',
  `type` VARCHAR(20) COMMENT '病害类型: crack/pothole/rutting/raveling/...',
  `type_name` VARCHAR(50) COMMENT '病害类型名称',
  `subtype` VARCHAR(20) COMMENT '子类型',
  `subtype_name` VARCHAR(50) COMMENT '子类型名称',
  `severity` VARCHAR(20) COMMENT '严重程度: light/moderate/severe',
  `severity_name` VARCHAR(20) COMMENT '严重程度名称',
  `length` DECIMAL(10,3) COMMENT '长度(米)',
  `width` DECIMAL(10,3) COMMENT '宽度(米)',
  `depth` DECIMAL(10,3) COMMENT '深度(米)',
  `area` DECIMAL(10,3) COMMENT '面积(平方米)',
  `diameter` DECIMAL(10,3) COMMENT '直径(米)',
  `confidence` DECIMAL(3,2) COMMENT 'AI置信度',
  `detect_id` VARCHAR(32) COMMENT 'AI检测ID',
  `images` JSON COMMENT '图片列表',
  `suggestion_method` VARCHAR(100) COMMENT '建议治理方法',
  `suggestion_material` VARCHAR(100) COMMENT '建议材料',
  `suggestion_priority` VARCHAR(20) COMMENT '优先级: low/medium/high/urgent',
  `estimated_cost` DECIMAL(10,2) COMMENT '预估费用',
  `status` VARCHAR(20) DEFAULT 'pending_review' COMMENT '状态: pending_review/confirmed/rejected/repairing/repaired',
  `task_id` VARCHAR(32) COMMENT '关联任务ID',
  `record_id` VARCHAR(32) COMMENT '关联巡检记录ID',
  `created_by` VARCHAR(32) COMMENT '创建人ID',
  `created_by_name` VARCHAR(50) COMMENT '创建人姓名',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `reviewed_by` VARCHAR(32) COMMENT '审核人ID',
  `reviewed_by_name` VARCHAR(50) COMMENT '审核人姓名',
  `reviewed_at` DATETIME COMMENT '审核时间',
  `review_comment` VARCHAR(255) COMMENT '审核意见',
  `repair_date` DATE COMMENT '修复日期',
  `repair_method` VARCHAR(100) COMMENT '修复方法',
  `repair_material` VARCHAR(100) COMMENT '修复材料',
  `repair_cost` DECIMAL(10,2) COMMENT '修复费用',
  `repair_images` JSON COMMENT '修复后图片',
  `repair_remark` VARCHAR(500) COMMENT '修复备注',
  `extra_data` JSON COMMENT '扩展数据',
  INDEX `idx_road_id` (`road_id`),
  INDEX `idx_type` (`type`),
  INDEX `idx_status` (`status`),
  INDEX `idx_created_at` (`created_at`),
  SPATIAL INDEX `idx_location` (`location`)
) ENGINE=InnoDB COMMENT='病害表';

-- 病害类型字典表
CREATE TABLE `disease_type` (
  `id` VARCHAR(32) PRIMARY KEY,
  `code` VARCHAR(20) NOT NULL COMMENT '类型编码',
  `name` VARCHAR(50) NOT NULL COMMENT '类型名称',
  `parent_code` VARCHAR(20) DEFAULT '0' COMMENT '父类型编码',
  `description` VARCHAR(255) COMMENT '描述',
  `severity_rules` JSON COMMENT '严重程度判定规则',
  `suggestion_template` TEXT COMMENT '治理建议模板',
  `sort_order` INT DEFAULT 0,
  `status` TINYINT DEFAULT 1,
  UNIQUE KEY `uk_code` (`code`)
) ENGINE=InnoDB COMMENT='病害类型字典表';

-- 初始化病害类型数据
INSERT INTO `disease_type` (`id`, `code`, `name`, `parent_code`, `description`) VALUES
('dt001', 'crack', '裂缝', '0', '路面裂缝类病害'),
('dt002', 'crack_longitudinal', '纵向裂缝', 'crack', '沿道路纵向的裂缝'),
('dt003', 'crack_transverse', '横向裂缝', 'crack', '沿道路横向的裂缝'),
('dt004', 'crack_alligator', '网状裂缝', 'crack', '网状或龟裂状裂缝'),
('dt005', 'crack_edge', '边缘裂缝', 'crack', '道路边缘裂缝'),
('dt006', 'pothole', '坑洞', '0', '路面坑洞类病害'),
('dt007', 'rutting', '车辙', '0', '路面车辙类病害'),
('dt008', 'raveling', '松散', '0', '路面松散类病害'),
('dt009', 'shoving', '推移', '0', '路面推移类病害'),
('dt010', 'bleeding', '泛油', '0', '路面泛油类病害'),
('dt011', 'patching', '修补损坏', '0', '原有修补区域损坏');
```

#### 6.2.4 巡检任务表

```sql
-- 巡检任务表
CREATE TABLE `inspection_task` (
  `id` VARCHAR(32) PRIMARY KEY,
  `task_no` VARCHAR(50) COMMENT '任务编号',
  `name` VARCHAR(100) NOT NULL COMMENT '任务名称',
  `type` VARCHAR(20) COMMENT '任务类型: routine/special/emergency',
  `road_id` VARCHAR(32) COMMENT '道路ID',
  `road_name` VARCHAR(100) COMMENT '道路名称',
  `start_point_lat` DECIMAL(10, 8) COMMENT '起点纬度',
  `start_point_lng` DECIMAL(11, 8) COMMENT '起点经度',
  `end_point_lat` DECIMAL(10, 8) COMMENT '终点纬度',
  `end_point_lng` DECIMAL(11, 8) COMMENT '终点经度',
  `start_mileage` DECIMAL(10,3) COMMENT '起点桩号',
  `end_mileage` DECIMAL(10,3) COMMENT '终点桩号',
  `total_length` INT COMMENT '总长度(米)',
  `start_date` DATE COMMENT '计划开始日期',
  `end_date` DATE COMMENT '计划结束日期',
  `actual_start_time` DATETIME COMMENT '实际开始时间',
  `actual_end_time` DATETIME COMMENT '实际结束时间',
  `requirements` JSON COMMENT '巡检要求(病害类型)',
  `priority` VARCHAR(20) DEFAULT 'medium' COMMENT '优先级: low/medium/high/urgent',
  `status` VARCHAR(20) DEFAULT 'assigned' COMMENT '状态: assigned/in_progress/completed/cancelled',
  `assignee_ids` JSON COMMENT '分配人员ID列表',
  `completed_length` INT DEFAULT 0 COMMENT '已完成长度(米)',
  `record_count` INT DEFAULT 0 COMMENT '记录数量',
  `disease_count` INT DEFAULT 0 COMMENT '病害数量',
  `description` TEXT COMMENT '任务描述',
  `created_by` VARCHAR(32) COMMENT '创建人ID',
  `created_by_name` VARCHAR(50) COMMENT '创建人姓名',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX `idx_road_id` (`road_id`),
  INDEX `idx_status` (`status`),
  INDEX `idx_start_date` (`start_date`)
) ENGINE=InnoDB COMMENT='巡检任务表';

-- 巡检记录表
CREATE TABLE `inspection_record` (
  `id` VARCHAR(32) PRIMARY KEY,
  `task_id` VARCHAR(32) NOT NULL,
  `record_no` VARCHAR(50) COMMENT '记录编号',
  `location_lat` DECIMAL(10, 8) COMMENT '纬度',
  `location_lng` DECIMAL(11, 8) COMMENT '经度',
  `location` GEOMETRY COMMENT '位置',
  `mileage` DECIMAL(10,3) COMMENT '桩号',
  `record_time` DATETIME COMMENT '记录时间',
  `weather` VARCHAR(50) COMMENT '天气',
  `temperature` DECIMAL(4,1) COMMENT '温度',
  `images` JSON COMMENT '图片列表',
  `image_count` INT DEFAULT 0 COMMENT '图片数量',
  `disease_count` INT DEFAULT 0 COMMENT '病害数量',
  `notes` TEXT COMMENT '备注',
  `created_by` VARCHAR(32) COMMENT '创建人ID',
  `created_by_name` VARCHAR(50) COMMENT '创建人姓名',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_task_id` (`task_id`),
  INDEX `idx_record_time` (`record_time`),
  SPATIAL INDEX `idx_location` (`location`)
) ENGINE=InnoDB COMMENT='巡检记录表';

-- 巡检轨迹表
CREATE TABLE `inspection_track` (
  `id` VARCHAR(32) PRIMARY KEY,
  `task_id` VARCHAR(32) NOT NULL,
  `user_id` VARCHAR(32) NOT NULL,
  `point_lat` DECIMAL(10, 8) COMMENT '纬度',
  `point_lng` DECIMAL(11, 8) COMMENT '经度',
  `point` GEOMETRY COMMENT '位置点',
  `altitude` DECIMAL(8,2) COMMENT '海拔',
  `speed` DECIMAL(5,2) COMMENT '速度(km/h)',
  `accuracy` DECIMAL(5,2) COMMENT '精度',
  `record_time` DATETIME COMMENT '记录时间',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_task_user` (`task_id`, `user_id`),
  INDEX `idx_record_time` (`record_time`)
) ENGINE=InnoDB COMMENT='巡检轨迹表';
```

#### 6.2.5 AI检测相关表

```sql
-- AI检测任务表
CREATE TABLE `ai_detect_task` (
  `id` VARCHAR(32) PRIMARY KEY,
  `task_type` VARCHAR(20) COMMENT '任务类型: single/batch',
  `status` VARCHAR(20) DEFAULT 'pending' COMMENT '状态: pending/processing/completed/failed',
  `image_count` INT DEFAULT 0 COMMENT '图片数量',
  `processed_count` INT DEFAULT 0 COMMENT '已处理数量',
  `callback_url` VARCHAR(255) COMMENT '回调URL',
  `result_summary` JSON COMMENT '结果摘要',
  `error_message` TEXT COMMENT '错误信息',
  `processing_time` DECIMAL(6,2) COMMENT '处理时间(秒)',
  `created_by` VARCHAR(32),
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `started_at` DATETIME COMMENT '开始时间',
  `completed_at` DATETIME COMMENT '完成时间',
  INDEX `idx_status` (`status`),
  INDEX `idx_created_at` (`created_at`)
) ENGINE=InnoDB COMMENT='AI检测任务表';

-- AI检测结果表
CREATE TABLE `ai_detect_result` (
  `id` VARCHAR(32) PRIMARY KEY,
  `task_id` VARCHAR(32) NOT NULL,
  `image_url` VARCHAR(255) NOT NULL COMMENT '原图URL',
  `annotated_image_url` VARCHAR(255) COMMENT '标注图URL',
  `road_id` VARCHAR(32) COMMENT '道路ID',
  `location_lat` DECIMAL(10, 8),
  `location_lng` DECIMAL(11, 8),
  `detections` JSON COMMENT '检测结果详情',
  `disease_count` INT DEFAULT 0 COMMENT '病害数量',
  `confidence_avg` DECIMAL(3,2) COMMENT '平均置信度',
  `processing_time` DECIMAL(6,3) COMMENT '处理时间(秒)',
  `model_version` VARCHAR(20) COMMENT '模型版本',
  `status` VARCHAR(20) DEFAULT 'success' COMMENT '状态: success/failed',
  `error_message` TEXT,
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  INDEX `idx_task_id` (`task_id`),
  INDEX `idx_road_id` (`road_id`)
) ENGINE=InnoDB COMMENT='AI检测结果表';
```

#### 6.2.6 数据同步相关表

```sql
-- 数据源配置表
CREATE TABLE `sync_data_source` (
  `id` VARCHAR(32) PRIMARY KEY,
  `name` VARCHAR(50) COMMENT '数据源名称',
  `code` VARCHAR(50) NOT NULL COMMENT '数据源编码',
  `type` VARCHAR(20) COMMENT '类型: tianditu/municipal/highway',
  `base_url` VARCHAR(255) COMMENT '基础URL',
  `auth_type` VARCHAR(20) COMMENT '认证类型: token/oauth2/aksk',
  `auth_config` JSON COMMENT '认证配置',
  `api_config` JSON COMMENT 'API配置',
  `sync_config` JSON COMMENT '同步配置',
  `status` TINYINT DEFAULT 1,
  `last_sync_time` DATETIME COMMENT '最后同步时间',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uk_code` (`code`)
) ENGINE=InnoDB COMMENT='数据源配置表';

-- 数据同步任务表
CREATE TABLE `sync_task` (
  `id` VARCHAR(32) PRIMARY KEY,
  `source_id` VARCHAR(32) NOT NULL,
  `data_type` VARCHAR(50) COMMENT '数据类型: road_info/disease_record',
  `sync_type` VARCHAR(20) COMMENT '同步类型: incremental/full',
  `status` VARCHAR(20) DEFAULT 'running' COMMENT '状态: running/completed/failed',
  `total_count` INT DEFAULT 0,
  `success_count` INT DEFAULT 0,
  `failed_count` INT DEFAULT 0,
  `date_range_start` DATE,
  `date_range_end` DATE,
  `error_log` TEXT,
  `started_at` DATETIME,
  `completed_at` DATETIME,
  `created_by` VARCHAR(32),
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='数据同步任务表';

-- 数据映射表
CREATE TABLE `sync_data_mapping` (
  `id` VARCHAR(32) PRIMARY KEY,
  `source_code` VARCHAR(50) NOT NULL,
  `source_type` VARCHAR(20) COMMENT '源数据类型',
  `source_id` VARCHAR(100) NOT NULL COMMENT '源系统ID',
  `local_type` VARCHAR(20) COMMENT '本地数据类型',
  `local_id` VARCHAR(32) COMMENT '本地ID',
  `sync_status` VARCHAR(20) COMMENT '同步状态',
  `last_sync_time` DATETIME,
  `sync_data` JSON COMMENT '同步数据快照',
  `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY `uk_source` (`source_code`, `source_type`, `source_id`)
) ENGINE=InnoDB COMMENT='数据映射表';
```

### 6.3 MongoDB文档设计

```javascript
// 病害检测报告集合
{
  _id: ObjectId("..."),
  diseaseId: "dis_001",
  detectId: "det_001",
  reportNo: "RPT202401150001",
  
  // 道路信息
  roadInfo: {
    roadId: "road_001",
    roadName: "G104京福线",
    roadCode: "G104",
    section: "K105+500",
    location: {
      type: "Point",
      coordinates: [116.9980, 36.6700]
    }
  },
  
  // 检测信息
  detection: {
    detectTime: ISODate("2024-01-15T09:30:00Z"),
    modelVersion: "v2.1.0",
    processingTime: 1.5,
    imageQuality: "good",  // good/fair/poor
    weatherCondition: "sunny"
  },
  
  // 病害详情
  diseases: [
    {
      diseaseId: "dis_001_1",
      type: "crack",
      typeName: "裂缝",
      subtype: "longitudinal",
      subtypeName: "纵向裂缝",
      severity: "moderate",
      confidence: 0.95,
      
      // 位置信息
      bbox: {
        x: 100,
        y: 200,
        width: 200,
        height: 100
      },
      polygon: [[100, 200], [300, 200], [300, 300], [100, 300]],
      
      // 测量数据
      measurements: {
        length: { value: 2.5, unit: "m", method: "pixel_to_real" },
        width: { value: 0.005, unit: "m", min: 0.003, max: 0.008 },
        area: { value: 0.0125, unit: "m2" }
      },
      
      // 分析结果
      analysis: {
        possibleCauses: ["基层反射裂缝", "温度应力"],
        developmentTrend: "stable",  // stable/worsening/improving
        riskLevel: "medium"
      },
      
      // 治理建议
      suggestion: {
        method: "灌缝处理",
        material: "改性乳化沥青",
        priority: "medium",
        estimatedCost: 500,
        estimatedTime: "2小时",
        procedure: [
          "清理裂缝内杂物",
          "使用高压空气吹干",
          "灌入密封胶",
          "刮平表面"
        ],
        referenceStandard: "JTG H11-2004"
      }
    }
  ],
  
  // 图片信息
  images: {
    original: {
      url: "https://storage.example.com/original.jpg",
      width: 1920,
      height: 1080,
      format: "jpg",
      size: 2048000
    },
    annotated: {
      url: "https://storage.example.com/annotated.jpg",
      width: 1920,
      height: 1080
    },
    thumbnails: [
      { size: "small", url: "...", width: 200, height: 150 },
      { size: "medium", url: "...", width: 800, height: 600 }
    ]
  },
  
  // 技术对比
  technicalComparison: {
    roadAge: 8.5,  // 道路使用年限
    designLife: 15,
    lastMaintenance: "2022-06-01",
    asphaltType: "SBS改性沥青",
    expectedIssues: ["老化裂缝", "疲劳裂缝"],
    comparisonResult: "符合预期老化特征"
  },
  
  // 元数据
  metadata: {
    createdBy: "user_001",
    createdAt: ISODate("2024-01-15T09:30:00Z"),
    deviceInfo: {
      deviceId: "device_001",
      os: "Android 13",
      appVersion: "2.1.0",
      cameraResolution: "1920x1080"
    }
  }
}

// AI模型版本集合
{
  _id: ObjectId("..."),
  modelName: "road_disease_detector",
  version: "v2.1.0",
  modelType: "yolov8",
  
  // 训练信息
  training: {
    datasetVersion: "dataset_v3.2",
    trainingData: {
      totalImages: 50000,
      diseaseDistribution: {
        crack: 15000,
        pothole: 12000,
        rutting: 8000
      }
    },
    hyperparameters: {
      epochs: 100,
      batchSize: 16,
      learningRate: 0.001
    },
    trainingTime: "48h",
    trainedAt: ISODate("2024-01-01T00:00:00Z")
  },
  
  // 性能指标
  performance: {
    mAP: 0.92,
    precision: 0.89,
    recall: 0.91,
    f1Score: 0.90,
    inferenceTime: 50,  // ms
    
    byDiseaseType: {
      crack: { mAP: 0.94, precision: 0.92, recall: 0.93 },
      pothole: { mAP: 0.91, precision: 0.88, recall: 0.90 }
    }
  },
  
  // 部署信息
  deployment: {
    status: "active",
    deployedAt: ISODate("2024-01-05T00:00:00Z"),
    servingInstances: 3,
    modelPath: "/models/road_disease_v2.1.0.onnx"
  },
  
  createdAt: ISODate("2024-01-01T00:00:00Z")
}
```

### 6.4 Redis缓存设计

```
# 用户会话缓存
Key: session:{token}
Value: {userId, userInfo, permissions, expireTime}
TTL: 7200s

# 用户信息缓存
Key: user:{userId}
Value: {id, name, phone, department, role}
TTL: 3600s

# 道路信息缓存
Key: road:{roadId}
Value: {道路详细信息}
TTL: 1800s

# 附近道路缓存
Key: roads:nearby:{lat}:{lng}:{radius}
Value: [道路列表]
TTL: 300s

# 热点道路缓存
Key: roads:hot
Value: [热门道路ID列表]
TTL: 3600s

# 病害类型缓存
Key: disease:types
Value: {病害类型列表}
TTL: 86400s

# 检测任务状态缓存
Key: detect:status:{detectId}
Value: {status, progress, result}
TTL: 3600s

# 频率限制缓存
Key: rate_limit:{userId}:{api}
Value: {count, expireTime}
TTL: 60s

# 分布式锁
Key: lock:{resource}
Value: {owner, expireTime}
TTL: 30s
```

---

## 7. 部署架构建议

### 7.1 整体部署架构

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│                              【云端部署架构】                                    │
│                                                                                 │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                         CDN层 (内容分发)                                 │   │
│  │  - 静态资源加速  - 图片加速  - API边缘缓存                                │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                    │                                            │
│  ┌─────────────────────────────────┼─────────────────────────────────────────┐ │
│  │                      负载均衡层 (SLB/Nginx)                               │ │
│  │  - 流量分发  - SSL终结  - DDoS防护                                        │ │
│  └─────────────────────────────────┼─────────────────────────────────────────┘ │
│                                    │                                            │
│  ┌─────────────────────────────────┼─────────────────────────────────────────┐ │
│  │                      API网关层 (Kong)                                     │ │
│  │  - 路由转发  - 认证鉴权  - 限流熔断  - 日志记录                           │ │
│  └─────────────────────────────────┼─────────────────────────────────────────┘ │
│                                    │                                            │
│  ┌─────────────────────────────────┼─────────────────────────────────────────┐ │
│  │                    Kubernetes集群 (容器编排)                              │ │
│  │                                                                             │ │
│  │  ┌─────────────────────────────────────────────────────────────────────┐   │ │
│  │  │                      业务服务 Pod                                   │   │ │
│  │  │  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐      │   │ │
│  │  │  │User Svc │ │Road Svc │ │AI Svc   │ │Inspect  │ │Report   │      │   │ │
│  │  │  │x3       │ │x3       │ │x5       │ │Svc x3   │ │Svc x2   │      │   │ │
│  │  │  └─────────┘ └─────────┘ └─────────┘ └─────────┘ └─────────┘      │   │ │
│  │  └─────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                             │ │
│  │  ┌─────────────────────────────────────────────────────────────────────┐   │ │
│  │  │                      基础设施 Pod                                   │   │ │
│  │  │  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐      │   │ │
│  │  │  │Consul   │ │Apollo   │ │Kafka    │ │Redis    │ │ES       │      │   │ │
│  │  │  │x3       │ │x3       │ │x3       │ │Cluster  │ │Cluster  │      │   │ │
│  │  │  └─────────┘ └─────────┘ └─────────┘ └─────────┘ └─────────┘      │   │ │
│  │  └─────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                             │ │
│  │  ┌─────────────────────────────────────────────────────────────────────┐   │ │
│  │  │                      监控运维 Pod                                   │   │ │
│  │  │  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐                   │   │ │
│  │  │  │Prometheus│ │Grafana  │ │Jaeger   │ │ELK      │                   │   │ │
│  │  │  └─────────┘ └─────────┘ └─────────┘ └─────────┘                   │   │ │
│  │  └─────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                             │ │
│  └────────────────────────────────────────────────────────────────────────────┘ │
│                                    │                                            │
│  ┌─────────────────────────────────┼─────────────────────────────────────────┐ │
│  │                      数据存储层                                          │ │
│  │  ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐ ┌─────────┐            │ │
│  │  │MySQL    │ │MongoDB  │ │ClickHouse│ │MinIO    │ │TiDB     │            │ │
│  │  │Primary  │ │Replica  │ │Cluster  │ │Cluster  │ │Cluster  │            │ │
│  │  │+ Replica│ │Set      │ │         │ │         │ │         │            │ │
│  │  └─────────┘ └─────────┘ └─────────┘ └─────────┘ └─────────┘            │ │
│  └────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────────┐
│                              【移动端部署】                                      │
│                                                                                 │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                         iOS App                                         │   │
│  │  - App Store发布  - 企业证书分发  - TestFlight测试                      │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                 │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                         Android App                                     │   │
│  │  - 应用商店发布  - 企业内部分发  - 华为/小米/OPPO/vivo等渠道             │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                 │
│  ┌─────────────────────────────────────────────────────────────────────────┐   │
│  │                      离线功能支持                                       │   │
│  │  - 离线地图包  - 本地数据库  - 离线任务  - 数据同步                      │   │
│  └─────────────────────────────────────────────────────────────────────────┘   │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### 7.2 服务器资源配置建议

| 服务类型 | 实例规格 | 数量 | 说明 |
|----------|----------|------|------|
| **API网关** | 4核8G | 2 | Nginx/Kong负载均衡 |
| **用户服务** | 4核8G | 3 | 可水平扩展 |
| **道路服务** | 4核8G | 3 | 可水平扩展 |
| **AI服务** | 8核16G + T4 GPU | 5 | GPU推理加速 |
| **巡检服务** | 4核8G | 3 | 可水平扩展 |
| **MySQL** | 8核32G | 2 | 主从架构 |
| **Redis** | 4核16G | 3 | Cluster模式 |
| **MongoDB** | 4核16G | 3 | Replica Set |
| **Elasticsearch** | 8核32G | 3 | Cluster模式 |
| **Kafka** | 4核16G | 3 | 消息队列 |
| **MinIO** | 4核8G + 10TB存储 | 4 | 对象存储 |
| **监控服务** | 4核8G | 2 | Prometheus + Grafana |

### 7.3 网络架构

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              网络架构设计                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  Internet ───┬─── WAF ───┬─── SLB ───┬─── K8s Cluster                      │
│              │           │           │                                      │
│              │           │           ├─── DMZ区 (API网关、WAF)               │
│              │           │           ├─── 应用区 (业务服务)                  │
│              │           │           ├─── 数据区 (数据库)                    │
│              │           │           └─── 管理区 (监控、运维)                │
│              │           │                                                  │
│              │           └─── VPN Gateway ─── 专线接入                       │
│              │                                                              │
│              └─── 外部系统集成                                              │
│                   ├─── 天地图各省节点                                       │
│                   ├─── 市政设施管理平台                                     │
│                   └─── 公路事业发展中心系统                                 │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 8. 安全设计方案

### 8.1 安全架构图

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              安全架构设计                                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        网络安全层                                    │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │   WAF    │ │   DDoS   │ │  防火墙   │ │  IPS/IDS │ │ VPN网关  │  │   │
│  │  │          │ │  防护    │ │          │ │          │ │          │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        应用安全层                                    │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 身份认证 │ │ 权限控制 │ │ 接口安全 │ │ 数据加密 │ │ 安全审计 │  │   │
│  │  │  (JWT)   │ │  (RBAC)  │ │ (HTTPS)  │ │ (AES/RSA)│ │   日志   │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        数据安全层                                    │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 传输加密 │ │ 存储加密 │ │ 数据脱敏 │ │ 备份恢复 │ │ 访问控制 │  │   │
│  │  │ (TLS1.3) │ │ (TDE)    │ │          │ │          │ │          │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        运维安全层                                    │   │
│  │  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────┐  │   │
│  │  │ 堡垒机   │ │ 日志审计 │ │ 漏洞扫描 │ │ 基线检查 │ │ 应急响应 │  │   │
│  │  │          │ │          │ │          │ │          │ │          │  │   │
│  │  └──────────┘ └──────────┘ └──────────┘ └──────────┘ └──────────┘  │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 8.2 安全设计方案详情

#### 8.2.1 身份认证与授权

| 安全措施 | 实施方案 |
|----------|----------|
| **多因素认证** | 手机号+密码+短信验证码 |
| **统一身份认证** | 对接政府统一身份认证平台 |
| **Token机制** | JWT Token，Access Token有效期2小时，Refresh Token有效期7天 |
| **单点登录** | 支持与其他政务系统SSO集成 |
| **密码安全** | bcrypt加密存储，密码复杂度要求 |
| **登录保护** | 连续失败5次锁定30分钟 |

#### 8.2.2 访问控制

```yaml
# RBAC权限模型
角色定义:
  - 超级管理员: 全部权限
  - 省级管理员: 本省数据管理权限
  - 市级管理员: 本市数据管理权限
  - 县级管理员: 本县数据管理权限
  - 巡检员: 巡检任务执行权限
  - 审核员: 病害审核权限
  - 查看员: 只读权限

数据权限:
  - 全部数据: 可查看所有数据
  - 部门数据: 可查看本部门及下级部门数据
  - 个人数据: 仅可查看自己创建的数据

接口权限:
  - 敏感操作需要二次认证
  - 批量操作需要审批
  - 导出操作记录审计日志
```

#### 8.2.3 数据安全

| 数据类型 | 安全措施 |
|----------|----------|
| **传输加密** | 全站HTTPS (TLS 1.3)，HSTS启用 |
| **存储加密** | 数据库TDE透明加密，敏感字段AES-256加密 |
| **密钥管理** | 使用阿里云KMS/华为云KMS管理密钥 |
| **数据脱敏** | 手机号、身份证号等敏感信息脱敏展示 |
| **数据备份** | 每日全量备份，实时增量备份，异地容灾 |
| **数据保留** | 日志保留180天，业务数据保留7年 |

#### 8.2.4 接口安全

```yaml
安全措施:
  防重放攻击:
    - 请求包含时间戳，超过5分钟拒绝
    - 请求包含唯一nonce，已使用nonce拒绝
    
  防篡改:
    - 请求参数签名验证 (HMAC-SHA256)
    - 签名密钥定期轮换
    
  限流防护:
    - 单IP限流: 100次/分钟
    - 单用户限流: 60次/分钟
    - 单接口限流: 根据接口类型设置
    
  敏感接口:
    - 导出接口: 需要审批，记录详细日志
    - 删除接口: 需要二次确认
    - 批量操作: 限制批量大小
```

#### 8.2.5 移动端安全

| 安全措施 | 说明 |
|----------|------|
| **代码混淆** | 启用ProGuard/R8代码混淆 |
| **防逆向** | 使用加固方案（阿里云/腾讯加固） |
| **Root检测** | 检测设备是否Root/Jailbreak |
| **防调试** | 检测调试器附加 |
| **证书锁定** | SSL Pinning防止中间人攻击 |
| **安全存储** | 敏感数据使用Keychain/Keystore存储 |
| **截屏防护** | 敏感页面禁止截屏 |

#### 8.2.6 AI服务安全

```yaml
安全措施:
  模型安全:
    - 模型文件加密存储
    - 模型推理API需要认证
    - 限制单用户推理频率
    
  输入安全:
    - 图片格式验证
    - 图片大小限制 (<10MB)
    - 恶意图片检测
    
  输出安全:
    - 检测结果脱敏
    - 敏感信息过滤
```

### 8.3 安全合规要求

| 合规要求 | 实施方案 |
|----------|----------|
| **等保2.0** | 按照三级等保要求进行设计和测评 |
| **数据安全法** | 建立数据分类分级保护制度 |
| **个人信息保护法** | 用户隐私数据最小化收集，明确告知用途 |
| **网络安全法** | 建立安全管理制度，定期进行安全评估 |
| **政务云要求** | 部署在符合政务云安全要求的云平台 |

### 8.4 安全监控与审计

```yaml
监控内容:
  安全事件:
    - 登录异常 (异地登录、暴力破解)
    - 接口异常 (高频访问、异常参数)
    - 数据异常 (大量导出、异常删除)
    
  审计日志:
    - 用户操作日志 (登录、操作、退出)
    - 管理员操作日志 (配置变更、权限变更)
    - 系统操作日志 (数据同步、任务执行)
    
  告警机制:
    - 实时告警 (安全事件立即通知)
    - 定时报告 (每日/每周安全报告)
    - 应急响应 (安全事件处理流程)
```

---

## 9. 附录

### 9.1 技术选型对比

| 对比项 | 方案A (推荐) | 方案B | 方案C |
|--------|-------------|-------|-------|
| 移动端 | Flutter | React Native | 原生(iOS+Android) |
| 后端框架 | Go (Gin) | Java (Spring Boot) | Node.js (NestJS) |
| 数据库 | MySQL + MongoDB | PostgreSQL | Oracle |
| 缓存 | Redis | Memcached | Hazelcast |
| 消息队列 | Kafka | RabbitMQ | RocketMQ |
| AI框架 | PyTorch | TensorFlow | PaddlePaddle |

### 9.2 第三方服务清单

| 服务类型 | 推荐服务商 | 用途 |
|----------|-----------|------|
| 云服务器 | 阿里云/华为云 | 基础设施 |
| 对象存储 | 阿里云OSS/MinIO | 文件存储 |
| CDN加速 | 阿里云CDN | 静态资源加速 |
| 短信服务 | 阿里云短信 | 验证码发送 |
| 地图服务 | 天地图/高德地图 | 地图定位 |
| 推送服务 | 极光推送/个推 | 消息推送 |

### 9.3 开发计划建议

| 阶段 | 时间 | 主要任务 |
|------|------|----------|
| **第一阶段** | 1-2月 | 基础架构搭建、用户认证、道路信息查询 |
| **第二阶段** | 2-3月 | AI检测功能、病害识别、治理建议 |
| **第三阶段** | 3-4月 | 巡检任务、数据同步、报表统计 |
| **第四阶段** | 4-5月 | 性能优化、安全加固、测试验收 |
| **第五阶段** | 5-6月 | 试运行、问题修复、正式上线 |

---

**文档结束**

*本文档为道路养护智能巡检APP技术架构设计方案，供开发团队参考使用。*
