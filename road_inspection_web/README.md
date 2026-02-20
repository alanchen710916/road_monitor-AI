# 道路养护智能巡检APP - Road Inspection App

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![Version](https://img.shields.io/badge/Version-3.1.0--beta-green.svg)](https://github.com/avansicon/road-inspection-app)
[![Platform](https://img.shields.io/badge/Platform-Web%20%7C%20iOS%20%7C%20Android%20%7C%20HarmonyOS-orange.svg)]()

> 🛣️ 基于AI的道路病害智能检测与市民监督系统

## 📖 项目简介

道路养护智能巡检APP是一款面向公路养护部门、市政设施管理部门的智能巡检系统。系统创新性地引入**市民监督上传**功能，建立"专业巡检+社会监督"的双重保障体系，覆盖市政道路、高架桥梁、高速公路、省道县道、乡村道路、桥梁、内部道路、健身步道、园区道路等各类道路设施。

### ✨ 核心特性

- 🤖 **AI智能分析**：基于YOLOv8的病害检测，支持图像/视频/语音多模态分析
- 👥 **市民监督**：免登录上传，随机临时码，后台复检确认
- 🚗 **随车行驶监督**：利用手机传感器自动检测道路状况，生成评估报告
- 📍 **精确定位**：集成高德地图，自动获取道路信息
- 📊 **数据同步**：对接天地图、市政平台、公路中心系统
- 🔒 **隐私保护**：匿名上报，可选联系方式

## 🚀 快速开始

### 在线体验

🔗 [点击体验 Web 版](https://qtofm422oqdb4.ok.kimi.link)

### 微信小程序

扫描下方二维码体验市民监督功能：

```
┌─────────────────┐
│                 │
│  [小程序二维码]  │
│                 │
└─────────────────┘
```

## 📱 功能模块

### 1. 专业巡检模块

| 功能 | 说明 |
|------|------|
| 实时定位 | GPS定位获取当前道路信息 |
| 病害检测 | 拍照/录像识别道路表面病害 |
| AI分析 | 病害形状、性质、原因分析 |
| 档案对比 | 对照道路基础技术资料 |

### 2. 市民监督模块

| 功能 | 说明 |
|------|------|
| 免登录上传 | 随机临时码，无需注册 |
| 多模态上报 | 支持照片、视频、语音 |
| 自动定位 | 获取上报位置信息 |
| 进度查询 | 查看处理进度 |

### 3. 随车行驶监督模块

| 功能 | 传感器 | 说明 |
|------|--------|------|
| 路面颠簸检测 | 加速度计 | 检测坑洞、不平整路面 |
| 道路噪音检测 | 麦克风 | 检测路面噪音水平 |
| 积水检测 | 摄像头+AI | 检测道路积水情况 |
| 标线清晰度检测 | 摄像头+AI | 检测交通标线状态 |
| 杂物检测 | 摄像头+AI | 检测垃圾、油污等 |
| 照明检测 | 光线传感器 | 检测道路照明情况 |

### 4. 覆盖道路类型

| 类型 | 编码 | 责任单位 |
|------|------|----------|
| 市政道路 | RD01 | 市政设施管理局 |
| 高速公路 | RD02 | 高速公路管理局 |
| 省道 | RD03 | 公路事业发展中心 |
| 县道 | RD04 | 公路事业发展中心 |
| 乡村道路 | RD05 | 乡镇政府/村委会 |
| 桥梁 | RD06 | 对应道路管理单位 |
| 内部道路 | RD07 | 产权单位 |
| 健身步道 | RD08 | 园林/体育部门 |
| 园区道路 | RD09 | 园区管委会 |

## 🛠️ 技术栈

### 前端
- **Flutter 3.x** - 跨平台移动应用
- **Vue 3** - Web管理后台
- **微信小程序** - 市民监督入口

### 后端
- **Go (Gin)** - 高性能API服务
- **Python (FastAPI)** - AI服务
- **MySQL 8.0** - 主数据库
- **MongoDB** - 文档存储
- **Redis** - 缓存服务

### AI
- **YOLOv8-seg** - 病害检测
- **Whisper** - 语音识别
- **RAG** - 知识库推理

### 地图
- **高德地图SDK** - 定位与导航
- **天地图** - 官方地图服务

### 数据集
- **CrackForest** - 道路裂缝检测数据集

### API Key配置

```javascript
// 高德地图 API Key
const GAODE_KEY = '7e81719b51a41b184c568f6a03fc6c30';

// 天地图 API Key
const TIAN_DI_TU_KEY = '598e7ccd352bd6567e3fc8d6aeb8c069';
```

## 📂 项目结构

```
road-inspection-app/
├── 📁 docs/                    # 文档
│   ├── 道路养护智能巡检APP完整设计方案.md
│   └── 部署成本估算.md
├── 📁 frontend/                # 前端代码
│   ├── flutter-app/           # Flutter APP
│   ├── wechat-miniapp/        # 微信小程序
│   └── web-admin/             # Web管理后台
├── 📁 backend/                 # 后端代码
│   ├── go-services/           # Go微服务
│   ├── ai-service/            # AI服务
│   └── shared/                # 共享库
├── 📁 ai-models/               # AI模型
│   ├── yolov8-road/           # 道路病害检测
│   ├── whisper-asr/           # 语音识别
│   └── knowledge-base/        # 知识库
├── 📁 database/                # 数据库
│   ├── migrations/            # 迁移脚本
│   └── seeds/                 # 初始数据
├── 📁 deployment/              # 部署配置
│   ├── kubernetes/            # K8s配置
│   ├── docker/                # Docker配置
│   └── terraform/             # 基础设施
├── LICENSE                     # 开源协议
├── README.md                   # 项目说明
└── CHANGELOG.md                # 更新日志
```

## 🤖 AI模型训练与使用

### 1. 下载CrackForest数据集

```bash
# 下载数据集
cd ai_model/data
python download_dataset.py --path ./datasets/crackforest

# 检查数据集完整性
python download_dataset.py --path ./datasets/crackforest --check
```

### 2. 训练YOLOv8模型

```bash
# 创建训练配置
cd ai_model/training
python train_yolov8.py --create-config

# 编辑 train_config.yaml 配置训练参数
# 然后开始训练
python train_yolov8.py --config train_config.yaml

# 或使用命令行参数
python train_yolov8.py --model yolov8n-seg --epochs 100 --batch-size 16
```

#### 训练参数说明

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `--model` | 模型类型 | yolov8n-seg |
| `--epochs` | 训练轮数 | 100 |
| `--batch-size` | 批次大小 | 16 |
| `--imgsz` | 图像尺寸 | 640 |
| `--device` | 训练设备 | 0 (GPU) |

#### 支持的模型

| 模型 | 大小 | 速度 | 精度 | 适用场景 |
|------|------|------|------|----------|
| yolov8n-seg | 6.4MB | 最快 | 一般 | 移动端部署 |
| yolov8s-seg | 23.7MB | 快 | 良好 | 边缘设备 |
| yolov8m-seg | 68.2MB | 中等 | 优秀 | 服务器 |
| yolov8l-seg | 147MB | 慢 | 最优秀 | 高性能服务器 |

### 3. 导出模型

```bash
# 导出为ONNX格式
python train_yolov8.py --export runs/train/crack_detection/weights/best.pt
```

### 4. 启动AI检测服务

```bash
# 安装依赖
pip install flask flask-cors ultralytics opencv-python

# 启动API服务
cd backend/api
python disease_detection_api.py --port 5000

# 服务启动后访问 http://localhost:5000 查看API文档
```

#### API接口

| 接口 | 方法 | 说明 |
|------|------|------|
| `/api/health` | GET | 健康检查 |
| `/api/detect` | POST | 单张图像检测 |
| `/api/detect/batch` | POST | 批量检测 |
| `/api/model/info` | GET | 模型信息 |

#### 检测请求示例

```bash
curl -X POST http://localhost:5000/api/detect \
  -H "Content-Type: application/json" \
  -d '{"image": "data:image/jpeg;base64,/9j/4AAQ..."}'
```

#### 检测响应示例

```json
{
  "success": true,
  "inference_time": 0.123,
  "num_detections": 2,
  "detections": [
    {
      "class": 0,
      "name": "裂缝",
      "confidence": 0.92,
      "bbox": [100, 100, 300, 300],
      "severity": "high"
    }
  ],
  "road_condition": {
    "score": 85,
    "level": "良好",
    "description": "道路状况良好"
  }
}
```

## 🚀 部署指南

### 环境要求

- Node.js 18+
- Flutter 3.x
- Go 1.21+
- Python 3.10+
- MySQL 8.0
- Redis 7.0

### 本地开发

```bash
# 克隆项目
git clone https://github.com/avansicon/road-inspection-app.git
cd road-inspection-app

# 安装依赖
cd frontend/flutter-app
flutter pub get

# 运行Web版
flutter run -d chrome

# 运行后端
cd ../../backend/go-services
go run main.go
```

### Docker部署

```bash
# 构建镜像
docker-compose build

# 启动服务
docker-compose up -d

# 查看日志
docker-compose logs -f
```

### Kubernetes部署

```bash
# 应用配置
kubectl apply -f deployment/kubernetes/

# 查看状态
kubectl get pods -n road-inspection
```

## 💰 部署成本估算

### 年度运营成本

| 项目 | 费用 |
|------|------|
| 云服务器资源 | ¥193,200/年 |
| 数据库与存储 | ¥85,200/年 |
| 第三方服务 | ¥40,800/年 |
| 运维与监控 | ¥20,400/年 |
| **总计** | **¥339,600/年** |

### AI模型训练成本

| 项目 | 费用 |
|------|------|
| 模型训练 | ¥52,000（一次性） |
| 数据标注 | ¥55,000（一次性） |
| 模型优化 | ¥30,000（一次性） |
| **总计** | **¥137,000（一次性）** |

## 🤝 贡献指南

我们欢迎所有形式的贡献，包括但不限于：

- 🐛 提交 Bug 报告
- 💡 提出新功能建议
- 📝 改进文档
- 🔧 提交代码修复
- 🎨 优化UI/UX

### 贡献流程

1. Fork 本项目
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送分支 (`git push origin feature/AmazingFeature`)
5. 创建 Pull Request

## 📜 开源协议

本项目采用 [Apache License 2.0](LICENSE) 协议开源。

```
Copyright 2024 埃万思创（上海）生物材料有限公司

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
```

## 📞 联系我们

- 🏢 **公司**：埃万思创（上海）生物材料有限公司
- 📧 **邮箱**：business@avansicon.com
- 🌐 **官网**：www.avansicon.com
- 🐙 **GitHub**：[github.com/avansicon](https://github.com/avansicon)
- 💬 **微信公众号**：道路养护智能巡检

## 🙏 致谢

感谢所有为本项目做出贡献的开发者、测试人员和用户！

---

<p align="center">
  <sub>Made with ❤️ by Avansicon Team</sub>
</p>
