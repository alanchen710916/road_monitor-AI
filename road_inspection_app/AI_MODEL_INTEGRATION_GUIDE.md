# AI 模型整合指南

## 📋 概述

本指南说明如何将训练好的 YOLOv8-n-seg 模型和 CrackForest 数据集整合到道路检测 APP 系统中。

## 🗂️ 系统架构

```
road_inspection_app/
├── backend/
│   └── api/
│       └── disease_detection_api.py  # Flask API 服务
├── ai_model/
│   ├── models/                       # 存放训练好的模型
│   │   └── best.pt                   # YOLOv8 模型文件
│   └── inference/
│       └── model_inference.py        # 模型推理模块
├── data/                             # 数据集目录
│   └── crackforest/                  # CrackForest 数据集
└── index.html                        # 前端页面
```

## 🔧 整合步骤

### 步骤 1: 复制模型文件

将你的 YOLOv8 训练好的模型放到正确位置：

```bash
# 创建模型目录
mkdir -p ai_model/models

# 复制你的 best.pt 模型文件
# 假设你的模型在 runs/segment/models/crack_model/weights/best.pt
cp runs/segment/models/crack_model/weights/best.pt ai_model/models/best.pt
```

**支持的模型路径**（API 会按顺序查找）：
1. `./ai_model/models/best.pt` ← 推荐
2. `./runs/train/crack_detection/weights/best.pt`
3. `./models/best.pt`

### 步骤 2: 复制后端 API 文件

将后端 API 复制到你的项目目录：

```bash
# 创建目录结构
mkdir -p backend/api
mkdir -p ai_model/inference

# 复制 API 文件
cp backend/api/disease_detection_api.py backend/api/
cp ai_model/inference/model_inference.py ai_model/inference/
```

### 步骤 3: 安装依赖

确保安装了必要的 Python 包：

```bash
pip install flask flask-cors opencv-python numpy ultralytics torch
```

### 步骤 4: 启动后端服务

在 VSC 终端中执行：

```bash
# 进入项目目录
cd road_inspection_app

# 启动 API 服务
python backend/api/disease_detection_api.py
```

服务启动后会显示：
```
============================================================
道路病害检测 API 服务
============================================================
服务地址: http://0.0.0.0:5000
API文档: http://0.0.0.0:5000/
健康检查: http://0.0.0.0:5000/api/health
============================================================
```

### 步骤 5: 配置 ngrok 外网访问

```bash
# 启动 ngrok
ngrok http 5000
```

复制显示的 HTTPS 地址（如 `https://xxxxx.ngrok-free.dev`）。

### 步骤 6: 更新前端 API 地址

编辑 `index.html`，找到第 1350 行：

```javascript
// 修改前
const AI_API_BASE_URL = window.location.origin;

// 修改为你的 ngrok 地址
const AI_API_BASE_URL = 'https://xxxxx.ngrok-free.dev';
```

### 步骤 7: 部署前端

将修改后的前端部署到公网：

```bash
# 部署网站
# 使用 GitHub Pages 或其他静态托管服务
```

## 📊 数据集整合

### CrackForest 数据集位置

```
data/
└── crackforest/
    ├── images/           # 原始图像
    │   ├── 001.jpg
    │   └── ...
    ├── labels/           # YOLO 格式标注
    │   ├── 001.txt
    │   └── ...
    └── metadata.json     # 数据集元数据
```

### 数据集配置

在 `data_pipeline.py` 中配置数据集路径：

```python
DATASETS = {
    'crackforest': {
        'path': './data/crackforest',
        'type': 'segmentation',
        'num_classes': 1,
        'class_names': ['crack']
    }
}
```

## 🚀 测试流程

### 1. 测试后端 API

```bash
# 健康检查
curl http://localhost:5000/api/health

# 获取模型信息
curl http://localhost:5000/api/model/info

# 测试检测（使用文件上传）
curl -X POST http://localhost:5000/api/detect \
  -F "image=@test_image.jpg"
```

### 2. 测试前端

1. 手机浏览器访问部署的网页
2. 点击"游客访问"进入
3. 点击"拍照巡检"按钮
4. 拍摄或上传道路照片
5. 查看 AI 检测结果

## 🔍 API 接口说明

### 病害检测接口

**URL**: `POST /api/detect`

**请求方式**:
- Form-data: `image` (文件上传)
- JSON: `{"image": "base64编码的图像"}`

**响应示例**:
```json
{
  "success": true,
  "inference_time": 0.234,
  "num_detections": 3,
  "detections": [
    {
      "class": 0,
      "name": "裂缝",
      "name_en": "crack",
      "severity": "high",
      "confidence": 0.92,
      "bbox": [100, 200, 300, 400],
      "area": 20000
    }
  ],
  "road_condition": {
    "score": 75,
    "level": "良好",
    "description": "道路有轻微病害，建议日常维护"
  }
}
```

## 🛠️ 故障排除

### 问题 1: 模型加载失败

**症状**: API 启动时显示 "未找到模型文件，使用模拟检测器"

**解决**:
```bash
# 检查模型文件是否存在
ls -la ai_model/models/best.pt

# 如果不存在，复制模型
cp /path/to/your/best.pt ai_model/models/
```

### 问题 2: 前端无法连接后端

**症状**: 拍照后一直显示"分析中..."

**解决**:
1. 检查后端是否运行：`curl http://localhost:5000/api/health`
2. 检查 ngrok 是否运行并获取最新地址
3. 更新前端 `AI_API_BASE_URL` 配置

### 问题 3: 检测结果不准确

**解决**:
- 调整置信度阈值：修改 `model_inference.py` 中的 `conf_threshold`
- 检查模型是否正确加载（查看 API 启动日志）
- 确保输入图像分辨率合适（建议 640x640 以上）

## 📈 性能优化

### GPU 加速

如果有 NVIDIA 显卡，可以使用 GPU 加速：

```python
# model_inference.py 第 36 行
device = 'cuda'  # 使用 GPU
```

### 批量检测

使用批量检测接口提高吞吐量：

```bash
curl -X POST http://localhost:5000/api/detect/batch \
  -F "images=@image1.jpg" \
  -F "images=@image2.jpg"
```

## 📝 模型训练更新

当有新数据时，重新训练模型：

```bash
# 训练脚本
python ai_model/training/train_yolov8.py \
  --data data/crackforest/data.yaml \
  --weights yolov8n-seg.pt \
  --epochs 100

# 复制新模型到 API 目录
cp runs/segment/train/weights/best.pt ai_model/models/best.pt

# 重启 API 服务
```

## 🎯 下一步建议

1. **持续训练**: 使用 APP 收集的真实数据不断微调模型
2. **多类别检测**: 扩展模型支持更多病害类型（坑洞、车辙等）
3. **边缘部署**: 将模型转换为 ONNX/TensorRT 格式，部署到边缘设备
4. **数据闭环**: 建立数据回流机制，将检测结果反馈到训练集

## 📞 技术支持

如有问题，请检查：
1. 后端日志输出
2. 浏览器开发者工具（F12）网络请求
3. ngrok 状态页面
