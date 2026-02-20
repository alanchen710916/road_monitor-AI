# 道路养护智能巡检APP - AI识别技术方案

## 文档信息
- **版本**: v1.0
- **日期**: 2024年
- **文档类型**: 技术方案设计文档

---

## 目录
1. [病害检测算法方案](#1-病害检测算法方案)
2. [模型架构设计](#2-模型架构设计)
3. [病害分类体系](#3-病害分类体系)
4. [训练数据需求](#4-训练数据需求)
5. [模型训练方案](#5-模型训练方案)
6. [移动端部署方案](#6-移动端部署方案)
7. [推理性能优化](#7-推理性能优化)
8. [病害分析逻辑](#8-病害分析逻辑)
9. [云端AI服务备选方案](#9-云端ai服务备选方案)

---

## 1. 病害检测算法方案

### 1.1 算法选型对比

| 算法 | 检测速度 | 精度 | 实例分割 | 适用场景 | 移动端适配 |
|------|----------|------|----------|----------|------------|
| **YOLOv8-seg** | 极快(30-60fps) | 高 | 支持 | 实时检测 | 优秀 |
| **Mask R-CNN** | 较慢(5-10fps) | 极高 | 支持 | 高精度需求 | 较差 |
| **RT-DETR** | 快(25-40fps) | 高 | 不支持 | 目标检测 | 良好 |
| **YOLO-World** | 快 | 中高 | 不支持 | 开放词汇 | 良好 |

### 1.2 推荐方案：YOLOv8-seg + 多任务分支

**选择理由：**

1. **实时性要求**：道路巡检需要在移动设备上实时处理，YOLOv8-seg在手机上可达15-25fps
2. **实例分割需求**：需要精确分割裂缝、坑洞等病害区域以计算面积、长度等指标
3. **模型轻量化**：支持INT8量化，模型可压缩至5-15MB
4. **部署友好**：支持TensorFlow Lite和Core ML导出
5. **精度平衡**：在速度和精度之间取得良好平衡

### 1.3 双阶段检测架构

```
┌─────────────────────────────────────────────────────────────┐
│                    道路病害检测系统架构                        │
├─────────────────────────────────────────────────────────────┤
│  阶段一：快速检测 (YOLOv8-nano-seg)                          │
│  ├── 输入：640x640 道路图像                                   │
│  ├── 输出：病害位置、类别、置信度、分割掩码                    │
│  └── 作用：快速定位所有潜在病害区域                           │
│                                                             │
│  阶段二：精细分析 (YOLOv8-medium-seg / 云端)                 │
│  ├── 输入：ROI裁剪区域 (高分辨率)                            │
│  ├── 输出：精确分割、病害参数测量                            │
│  └── 作用：精确测量裂缝长度/宽度、坑洞深度等                  │
└─────────────────────────────────────────────────────────────┘
```

### 1.4 病害测量算法

```python
# 伪代码：病害几何参数计算
def calculate_defect_metrics(mask, calibration_factor):
    """
    计算病害的几何参数
    """
    # 面积计算
    area_pixels = np.sum(mask > 0)
    area_mm2 = area_pixels * calibration_factor ** 2
    
    # 裂缝长度（骨架提取）
    skeleton = skeletonize(mask)
    length_pixels = np.sum(skeleton > 0)
    length_mm = length_pixels * calibration_factor
    
    # 裂缝宽度（距离变换）
    distance = distance_transform_edt(mask)
    max_width = np.max(distance) * 2 * calibration_factor
    avg_width = np.mean(distance[mask > 0]) * 2 * calibration_factor
    
    # 坑洞深度估算（基于阴影分析或需要深度相机）
    depth_estimate = estimate_depth_from_shadow(image, mask)
    
    return {
        'area_mm2': area_mm2,
        'length_mm': length_mm,
        'max_width_mm': max_width,
        'avg_width_mm': avg_width,
        'depth_estimate_mm': depth_estimate
    }
```

---

## 2. 模型架构设计

### 2.1 整体架构图

```
┌─────────────────────────────────────────────────────────────────┐
│                      道路病害检测模型架构                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────┐    ┌──────────────────────────────────────┐   │
│  │   输入层     │───▶│         Backbone (CSPDarknet53)      │   │
│  │  640x640x3   │    │    - 特征提取                         │   │
│  └──────────────┘    └──────────────────┬───────────────────┘   │
│                                         │                        │
│                    ┌────────────────────┼────────────────────┐   │
│                    ▼                    ▼                    ▼   │
│           ┌─────────────┐      ┌─────────────┐      ┌──────────┐│
│           │  P3 (80x80) │      │  P4 (40x40) │      │P5 (20x20)││
│           │  小目标检测  │      │  中目标检测  │      │大目标检测 ││
│           └──────┬──────┘      └──────┬──────┘      └────┬─────┘│
│                  │                    │                   │      │
│                  └────────────────────┼───────────────────┘      │
│                                       ▼                          │
│                         ┌─────────────────────────┐              │
│                         │     Neck (FPN+PAN)      │              │
│                         │   特征融合与增强         │              │
│                         └────────────┬────────────┘              │
│                                      │                           │
│                    ┌─────────────────┼─────────────────┐         │
│                    ▼                 ▼                 ▼         │
│           ┌─────────────┐   ┌──────────────┐   ┌─────────────┐   │
│           │  检测头     │   │  分割头      │   │ 分类头      │   │
│           │  (bbox+cls) │   │  (mask)      │   │ (severity)  │   │
│           └──────┬──────┘   └──────┬───────┘   └──────┬──────┘   │
│                  │                 │                  │          │
│                  ▼                 ▼                  ▼          │
│           ┌─────────────────────────────────────────────────┐    │
│           │              输出解析层                          │    │
│           │  - 边界框坐标 (x, y, w, h)                      │    │
│           │  - 类别概率 (5类病害 + 背景)                    │    │
│           │  - 分割掩码 (H x W)                            │    │
│           │  - 严重程度评分 (0-10)                         │    │
│           └─────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 网络结构详细设计

#### 2.2.1 Backbone - CSPDarknet53-Tiny

```yaml
# YOLOv8-nano-seg  backbone配置
backbone:
  # [from, repeats, module, args]
  - [-1, 1, Conv, [16, 3, 2]]    # 0-P1/2  320x320
  - [-1, 1, Conv, [32, 3, 2]]    # 1-P2/4  160x160
  - [-1, 1, C2f, [32, True]]     # 2
  - [-1, 1, Conv, [64, 3, 2]]    # 3-P3/8  80x80
  - [-1, 2, C2f, [64, True]]     # 4
  - [-1, 1, Conv, [128, 3, 2]]   # 5-P4/16 40x40
  - [-1, 2, C2f, [128, True]]    # 6
  - [-1, 1, Conv, [256, 3, 2]]   # 7-P5/32 20x20
  - [-1, 1, C2f, [256, True]]    # 8
  - [-1, 1, SPPF, [256, 5]]      # 9
```

#### 2.2.2 多任务检测头

```python
class RoadDefectHead(nn.Module):
    """
    道路病害检测头 - 支持检测、分割、严重程度评估
    """
    def __init__(self, nc=5, nm=32, npr=256):
        super().__init__()
        self.nc = nc  # 病害类别数
        self.nm = nm  # 分割掩码原型数
        self.npr = npr  # 原型特征维度
        
        # 检测分支
        self.detect_conv = nn.Sequential(
            Conv(c1, c2, 3),
            Conv(c2, c2, 3),
            nn.Conv2d(c2, nc + 4 + nm, 1)  # cls + bbox + mask coeffs
        )
        
        # 分割原型分支
        self.seg_proto = nn.Sequential(
            Conv(c1, c2, 3),
            nn.Conv2d(c2, nm, 1)
        )
        
        # 严重程度评估分支
        self.severity_head = nn.Sequential(
            nn.AdaptiveAvgPool2d(1),
            nn.Flatten(),
            nn.Linear(c1, 128),
            nn.ReLU(),
            nn.Dropout(0.3),
            nn.Linear(128, 1),  # 严重程度评分 0-10
            nn.Sigmoid()
        )
    
    def forward(self, x):
        # 检测输出
        det_out = self.detect_conv(x)
        
        # 分割原型
        proto = self.seg_proto(x)
        
        # 严重程度
        severity = self.severity_head(x) * 10
        
        return det_out, proto, severity
```

### 2.3 输入输出格式定义

#### 2.3.1 输入规范

| 参数 | 规格 | 说明 |
|------|------|------|
| 图像尺寸 | 640×640 或 1280×1280 | 保持宽高比，不足处填充 |
| 色彩空间 | RGB | 3通道 |
| 数据类型 | float32 | 归一化至[0, 1] |
| 预处理 | 标准化 | mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225] |

#### 2.3.2 输出格式

```json
{
  "detections": [
    {
      "id": 1,
      "class_id": 0,
      "class_name": "横向裂缝",
      "confidence": 0.95,
      "bbox": {
        "x": 120.5,
        "y": 200.3,
        "width": 350.2,
        "height": 15.8
      },
      "segmentation": {
        "mask": "base64_encoded_mask",
        "area_pixels": 5234,
        "area_mm2": 1567.8
      },
      "measurements": {
        "length_mm": 1250.5,
        "max_width_mm": 8.2,
        "avg_width_mm": 5.1
      },
      "severity": {
        "score": 6.5,
        "level": "中等",
        "urgency": "建议1个月内处理"
      }
    }
  ],
  "image_metrics": {
    "total_defects": 3,
    "pavement_condition_index": 72.5,
    "overall_assessment": "路面状况一般，需关注"
  }
}
```

---

## 3. 病害分类体系

### 3.1 病害类型编码表

#### 3.1.1 主要病害类型（一级分类）

| 编码 | 病害类型 | 英文名称 | 检测优先级 | 严重度权重 |
|------|----------|----------|------------|------------|
| D01 | 裂缝类 | Cracks | 高 | 1.0 |
| D02 | 变形类 | Deformation | 高 | 1.2 |
| D03 | 松散类 | Disintegration | 中 | 0.9 |
| D04 | 其他类 | Others | 低 | 0.7 |

#### 3.1.2 裂缝类细分（二级分类）

| 编码 | 病害名称 | 特征描述 | 严重程度指标 |
|------|----------|----------|--------------|
| D01-01 | 横向裂缝 | 垂直于行车方向的裂缝 | 宽度>3mm为严重 |
| D01-02 | 纵向裂缝 | 平行于行车方向的裂缝 | 长度>2m为严重 |
| D01-03 | 网状裂缝 | 纵横交错的裂纹网络 | 面积>0.5m²为严重 |
| D01-04 | 块状裂缝 | 呈块状的裂缝组合 | 块径>0.5m为严重 |
| D01-05 | 反射裂缝 | 从下层反射上来的裂缝 | 需结合厚度判断 |
| D01-06 | 边缘裂缝 | 路面边缘的纵向裂缝 | 距边缘<0.3m |

#### 3.1.3 变形类细分

| 编码 | 病害名称 | 特征描述 | 严重程度指标 |
|------|----------|----------|--------------|
| D02-01 | 车辙 | 轮迹处的纵向凹槽 | 深度>10mm为严重 |
| D02-02 | 波浪拥包 | 路面的波浪状起伏 | 波峰波谷差>15mm |
| D02-03 | 沉陷 | 局部下沉变形 | 下沉量>20mm |
| D02-04 | 隆起 | 局部向上凸起 | 隆起高度>10mm |

#### 3.1.4 松散类细分

| 编码 | 病害名称 | 特征描述 | 严重程度指标 |
|------|----------|----------|--------------|
| D03-01 | 坑洞 | 路面材料的局部缺失 | 直径>100mm或深度>25mm |
| D03-02 | 松散 | 骨料与沥青分离 | 面积>0.1m² |
| D03-03 | 剥落 | 表面材料脱落 | 深度<25mm |
| D03-04 | 露骨 | 骨料暴露 | 暴露面积>5% |

#### 3.1.5 其他类细分

| 编码 | 病害名称 | 特征描述 | 严重程度指标 |
|------|----------|----------|--------------|
| D04-01 | 泛油 | 沥青上浮形成油膜 | 面积>0.5m² |
| D04-02 | 磨光 | 表面骨料磨光 | 摩擦系数<0.3 |
| D04-03 | 修补损坏 | 修补区域再次损坏 | 按原病害评估 |

### 3.2 病害严重程度分级标准

#### 3.2.1 裂缝严重程度分级

| 等级 | 评分 | 横向裂缝宽度 | 纵向裂缝长度 | 网状裂缝面积 |
|------|------|--------------|--------------|--------------|
| 轻微 | 1-3 | ≤3mm | ≤2m | ≤0.5m² |
| 中等 | 4-6 | 3-6mm | 2-5m | 0.5-1.0m² |
| 严重 | 7-8 | 6-10mm | 5-10m | 1.0-2.0m² |
| 极严重 | 9-10 | >10mm | >10m | >2.0m² |

#### 3.2.2 坑洞严重程度分级

| 等级 | 评分 | 直径 | 深度 | 处理紧急度 |
|------|------|------|------|------------|
| 轻微 | 1-3 | <100mm | <25mm | 3个月内 |
| 中等 | 4-6 | 100-300mm | 25-50mm | 1个月内 |
| 严重 | 7-8 | 300-500mm | 50-75mm | 2周内 |
| 极严重 | 9-10 | >500mm | >75mm | 立即 |

#### 3.2.3 车辙严重程度分级

| 等级 | 评分 | 车辙深度 | 影响范围 | 处理建议 |
|------|------|----------|----------|----------|
| 轻微 | 1-3 | ≤10mm | 单车道 | 观察 |
| 中等 | 4-6 | 10-15mm | 双车道 | 预防性养护 |
| 严重 | 7-8 | 15-20mm | 多车道 | 结构性修复 |
| 极严重 | 9-10 | >20mm | 全幅 | 重建 |

### 3.3 路面状况指数(PCI)计算方法

```python
def calculate_pci(defects, road_area):
    """
    计算路面状况指数 (Pavement Condition Index)
    参考: ASTM D6433
    """
    total_deduction = 0
    
    for defect in defects:
        # 密度计算
        density = defect['area'] / road_area * 100
        
        # 根据病害类型和严重程度获取扣分值
        deduct_value = get_deduct_value(
            defect['type_code'], 
            defect['severity'], 
            density
        )
        
        total_deduction += deduct_value
    
    # 修正总扣分（不超过100）
    corrected_deduction = min(total_deduction, 100)
    
    # 计算PCI
    pci = 100 - corrected_deduction
    
    return pci

def get_pci_rating(pci):
    """PCI评级"""
    if pci >= 85:
        return "优秀", "路况良好，仅需日常养护"
    elif pci >= 70:
        return "良好", "路况较好，需要预防性养护"
    elif pci >= 55:
        return "一般", "路况一般，需要修复性养护"
    elif pci >= 40:
        return "较差", "路况较差，需要结构性修复"
    else:
        return "很差", "路况很差，需要重建"
```

---

## 4. 训练数据需求

### 4.1 数据量需求

#### 4.1.1 最小数据量要求

| 病害类型 | 训练图像数 | 验证图像数 | 测试图像数 | 最小实例数 |
|----------|------------|------------|------------|------------|
| 横向裂缝 | 2,000 | 400 | 400 | 5,000 |
| 纵向裂缝 | 2,000 | 400 | 400 | 5,000 |
| 网状裂缝 | 1,500 | 300 | 300 | 3,000 |
| 块状裂缝 | 1,000 | 200 | 200 | 2,000 |
| 车辙 | 1,500 | 300 | 300 | 3,000 |
| 坑洞 | 2,000 | 400 | 400 | 4,000 |
| 松散/剥落 | 1,500 | 300 | 300 | 3,000 |
| **总计** | **11,500** | **2,300** | **2,300** | **25,000+** |

#### 4.1.2 理想数据量（推荐）

| 病害类型 | 训练图像数 | 总实例数 |
|----------|------------|----------|
| 裂缝类 | 10,000 | 30,000+ |
| 变形类 | 8,000 | 15,000+ |
| 松散类 | 8,000 | 20,000+ |
| 其他类 | 4,000 | 8,000+ |
| **总计** | **30,000+** | **73,000+** |

### 4.2 数据多样性要求

#### 4.2.1 环境条件多样性

```yaml
光照条件:
  - 晴天直射光: 25%
  - 阴天散射光: 25%
  - 早晚斜射光: 15%
  - 阴影区域: 15%
  - 夜间人工照明: 10%
  - 隧道内: 10%

天气条件:
  - 干燥路面: 60%
  - 潮湿路面: 25%
  - 雨后积水: 10%
  - 积雪/结冰: 5%

路面类型:
  - 沥青混凝土: 70%
  - 水泥混凝土: 20%
  - 砂石路面: 10%

道路等级:
  - 高速公路: 20%
  - 城市快速路: 20%
  - 主干路: 25%
  - 次干路: 20%
  - 支路/乡村路: 15%
```

#### 4.2.2 拍摄角度与距离

| 拍摄角度 | 占比 | 用途 |
|----------|------|------|
| 正俯视(90°) | 40% | 标准检测 |
| 斜俯视(60-75°) | 35% | 模拟实际拍摄 |
| 侧面(30-45°) | 15% | 车辙深度感知 |
| 近距离(<1m) | 10% | 细节检测 |

### 4.3 数据标注规范

#### 4.3.1 标注格式（COCO格式扩展）

```json
{
  "images": [
    {
      "id": 1,
      "file_name": "road_001.jpg",
      "height": 1080,
      "width": 1920,
      "capture_info": {
        "device": "iPhone14",
        "gps": {"lat": 39.9, "lng": 116.4},
        "timestamp": "2024-01-15T09:30:00Z",
        "weather": "sunny",
        "road_type": "asphalt"
      }
    }
  ],
  "annotations": [
    {
      "id": 1,
      "image_id": 1,
      "category_id": 1,
      "bbox": [100.5, 200.3, 350.2, 15.8],
      "area": 5234,
      "segmentation": [[100, 200, 450, 200, 450, 216, 100, 216]],
      "iscrowd": 0,
      "attributes": {
        "severity": 5,
        "width_mm": 8.2,
        "length_mm": 1250.5,
        "cause": "temperature_stress",
        "confidence": "high"
      }
    }
  ],
  "categories": [
    {
      "id": 1,
      "name": "transverse_crack",
      "supercategory": "crack",
      "code": "D01-01",
      "severity_thresholds": {
        "low": 3,
        "medium": 6,
        "high": 8
      }
    }
  ]
}
```

#### 4.3.2 标注质量要求

| 质量指标 | 要求 | 检查方法 |
|----------|------|----------|
| 边界框IoU | >0.9 | 人工复核 |
| 分割掩码精度 | >95%像素正确 | 边缘检查 |
| 类别准确率 | 100% | 专家审核 |
| 属性标注完整率 | >90% | 自动检查 |

### 4.4 数据来源建议

#### 4.4.1 公开数据集

| 数据集名称 | 数据量 | 病害类型 | 链接 |
|------------|--------|----------|------|
| CrackForest | 118张 | 裂缝 | 含分割标注 |
| Crack500 | 500张 | 裂缝 | 含分割标注 |
| CFD | 118张 | 裂缝 | 高清图像 |
| DeepCrack | 537张 | 裂缝 | 多场景 |
| RDD2020 | 6,000+ | 多类型 | 目标检测 |
| RDD2022 | 20,000+ | 多类型 | 目标检测 |
| Pothole-600 | 600张 | 坑洞 | 含标注 |
| Global Road Damage | 10,000+ | 多类型 | 多国数据 |

#### 4.4.2 数据采集策略

```python
# 数据采集计划
data_collection_plan = {
    "自有采集": {
        "设备": ["专业相机", "智能手机", "车载摄像头"],
        "数量": "15,000张/年",
        "重点区域": ["病害高发路段", "不同气候区域"],
        "标注方式": "半自动+人工校验"
    },
    "众包采集": {
        "平台": "养护人员APP",
        "激励": "积分/奖励机制",
        "质量控制": "AI初筛+人工审核"
    },
    "合作获取": {
        "合作伙伴": ["交通局", "养护公司", "科研院所"],
        "数据交换": "脱敏数据共享"
    }
}
```

---

## 5. 模型训练方案

### 5.1 训练流程

```
┌─────────────────────────────────────────────────────────────────┐
│                        模型训练流程                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  阶段1: 预训练                                                   │
│  ├── 数据集: COCO / ImageNet                                     │
│  ├── 目的: 学习通用特征                                          │
│  └── 输出: backbone权重                                          │
│                              │                                   │
│                              ▼                                   │
│  阶段2: 病害检测预训练                                           │
│  ├── 数据集: RDD2022 + CrackForest                               │
│  ├── 任务: 目标检测                                              │
│  ├── 冻结: backbone前70%层                                       │
│  └── 输出: 检测基础模型                                          │
│                              │                                   │
│                              ▼                                   │
│  阶段3: 实例分割训练                                             │
│  ├── 数据集: 带分割标注的数据                                    │
│  ├── 任务: 检测 + 分割                                           │
│  ├── 学习率: 0.001 (比阶段2低10倍)                              │
│  └── 输出: 分割模型                                              │
│                              │                                   │
│                              ▼                                   │
│  阶段4: 多任务微调                                               │
│  ├── 数据集: 完整标注数据                                        │
│  ├── 任务: 检测 + 分割 + 严重程度                                │
│  ├── 学习率: 0.0001                                              │
│  └── 输出: 最终模型                                              │
│                              │                                   │
│                              ▼                                   │
│  阶段5: 模型量化                                                 │
│  ├── 方法: INT8量化                                              │
│  ├── 校准: 500张代表性图像                                       │
│  └── 输出: TFLite模型                                            │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 5.2 训练配置

#### 5.2.1 超参数设置

```yaml
# YOLOv8-seg 训练配置
train_config:
  # 基础配置
  epochs: 300
  batch_size: 16
  imgsz: 640
  
  # 优化器
  optimizer: SGD
  lr0: 0.01          # 初始学习率
  lrf: 0.01          # 最终学习率 = lr0 * lrf
  momentum: 0.937
  weight_decay: 0.0005
  
  # 学习率调度
  scheduler: cosine
  warmup_epochs: 3
  warmup_momentum: 0.8
  
  # 数据增强
  augmentations:
    hsv_h: 0.015     # HSV色调
    hsv_s: 0.7       # HSV饱和度
    hsv_v: 0.4       # HSV亮度
    degrees: 10.0    # 旋转
    translate: 0.1   # 平移
    scale: 0.5       # 缩放
    shear: 2.0       # 剪切
    perspective: 0.0 # 透视
    flipud: 0.0      # 上下翻转
    fliplr: 0.5      # 左右翻转
    mosaic: 1.0      # Mosaic增强
    mixup: 0.1       # MixUp增强
    copy_paste: 0.1  # Copy-Paste
  
  # 损失权重
  loss_weights:
    box: 7.5         # 边界框损失
    cls: 0.5         # 分类损失
    dfl: 1.5         # 分布焦点损失
    seg: 2.0         # 分割损失
```

### 5.3 损失函数设计

```python
class RoadDefectLoss(nn.Module):
    """
    道路病害检测综合损失函数
    """
    def __init__(self):
        super().__init__()
        # 检测损失
        self.bbox_loss = IoULoss(box_format='xywh', iou_type='ciou')
        self.cls_loss = FocalLoss(gamma=2.0, alpha=0.25)
        self.dfl_loss = DistributionFocalLoss()
        
        # 分割损失
        self.seg_loss = nn.BCEWithLogitsLoss()
        self.dice_loss = DiceLoss()
        
        # 严重程度损失
        self.severity_loss = nn.MSELoss()
        
    def forward(self, preds, targets):
        # 解包预测
        pred_boxes, pred_cls, pred_masks, pred_severity = preds
        gt_boxes, gt_cls, gt_masks, gt_severity = targets
        
        # 检测损失
        loss_box = self.bbox_loss(pred_boxes, gt_boxes)
        loss_cls = self.cls_loss(pred_cls, gt_cls)
        loss_dfl = self.dfl_loss(pred_boxes, gt_boxes)
        
        # 分割损失
        loss_seg_bce = self.seg_loss(pred_masks, gt_masks)
        loss_seg_dice = self.dice_loss(pred_masks, gt_masks)
        loss_seg = loss_seg_bce + loss_seg_dice
        
        # 严重程度损失
        loss_severity = self.severity_loss(pred_severity, gt_severity)
        
        # 总损失
        total_loss = (7.5 * loss_box + 
                      0.5 * loss_cls + 
                      1.5 * loss_dfl + 
                      2.0 * loss_seg + 
                      1.0 * loss_severity)
        
        return {
            'total': total_loss,
            'box': loss_box,
            'cls': loss_cls,
            'seg': loss_seg,
            'severity': loss_severity
        }

class DiceLoss(nn.Module):
    """Dice损失用于分割"""
    def forward(self, pred, target, smooth=1.0):
        pred = torch.sigmoid(pred)
        intersection = (pred * target).sum()
        dice = (2. * intersection + smooth) / (pred.sum() + target.sum() + smooth)
        return 1 - dice
```

### 5.4 评估指标

#### 5.4.1 检测评估指标

| 指标 | 说明 | 目标值 |
|------|------|--------|
| mAP@0.5 | IoU=0.5时的平均精度 | >0.85 |
| mAP@0.5:0.95 | IoU从0.5到0.95的平均精度 | >0.65 |
| AP_crack | 裂缝类平均精度 | >0.88 |
| AP_pothole | 坑洞类平均精度 | >0.90 |
| AP_rutting | 车辙类平均精度 | >0.82 |
| Precision | 精确率 | >0.85 |
| Recall | 召回率 | >0.80 |
| F1-Score | F1分数 | >0.82 |

#### 5.4.2 分割评估指标

| 指标 | 说明 | 目标值 |
|------|------|--------|
| mIoU | 平均交并比 | >0.75 |
| IoU_crack | 裂缝分割IoU | >0.78 |
| Dice Score | Dice系数 | >0.80 |
| Boundary F1 | 边界F1分数 | >0.70 |

#### 5.4.3 严重程度评估指标

| 指标 | 说明 | 目标值 |
|------|------|--------|
| MAE | 平均绝对误差 | <1.0分 |
| RMSE | 均方根误差 | <1.5分 |
| 准确率(±1分) | 误差在1分内的比例 | >80% |

#### 5.4.4 移动端性能指标

| 指标 | 目标值 | 测试设备 |
|------|--------|----------|
| 推理时间 | <100ms | iPhone 13 |
| 模型大小 | <20MB | - |
| 内存占用 | <200MB | - |
| 功耗 | <500mW | - |

### 5.5 训练代码示例

```python
# train.py
from ultralytics import YOLO

def train_road_defect_model():
    # 加载预训练模型
    model = YOLO('yolov8n-seg.pt')
    
    # 训练配置
    train_args = {
        'data': 'road_defect.yaml',
        'epochs': 300,
        'imgsz': 640,
        'batch': 16,
        'workers': 8,
        'device': '0',
        'patience': 50,
        'save': True,
        'save_period': 10,
        'cache': True,
        
        # 优化器
        'optimizer': 'SGD',
        'lr0': 0.01,
        'lrf': 0.01,
        'momentum': 0.937,
        'weight_decay': 0.0005,
        'warmup_epochs': 3,
        
        # 数据增强
        'hsv_h': 0.015,
        'hsv_s': 0.7,
        'hsv_v': 0.4,
        'degrees': 10.0,
        'translate': 0.1,
        'scale': 0.5,
        'shear': 2.0,
        'flipud': 0.0,
        'fliplr': 0.5,
        'mosaic': 1.0,
        'mixup': 0.1,
        'copy_paste': 0.1,
        
        # 损失权重
        'box': 7.5,
        'cls': 0.5,
        'dfl': 1.5,
        'seg': 2.0,
    }
    
    # 开始训练
    results = model.train(**train_args)
    
    # 验证
    metrics = model.val()
    print(f"mAP@0.5: {metrics.seg.map50:.4f}")
    print(f"mAP@0.5:0.95: {metrics.seg.map:.4f}")
    
    # 导出模型
    model.export(format='tflite', int8=True, data='road_defect.yaml')
    
    return model, results

if __name__ == '__main__':
    train_road_defect_model()
```

---

## 6. 移动端部署方案

### 6.1 部署架构

```
┌─────────────────────────────────────────────────────────────────┐
│                    移动端部署架构                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                    APP 层                                │    │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐  │    │
│  │  │  相机模块   │  │  UI界面     │  │  数据管理       │  │    │
│  │  │  (拍照/预览)│  │  (结果展示) │  │  (本地/云端)    │  │    │
│  │  └──────┬──────┘  └─────────────┘  └─────────────────┘  │    │
│  └─────────┼───────────────────────────────────────────────┘    │
│            │                                                      │
│            ▼                                                      │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                  AI推理引擎层                            │    │
│  │  ┌─────────────────────────────────────────────────┐    │    │
│  │  │           TensorFlow Lite Runtime               │    │    │
│  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────┐  │    │    │
│  │  │  │  模型加载   │  │  推理执行   │  │  后处理 │  │    │    │
│  │  │  │  (5-15MB)   │  │  (GPU/NPU)  │  │  (NMS)  │  │    │    │
│  │  │  └─────────────┘  └─────────────┘  └─────────┘  │    │    │
│  │  └─────────────────────────────────────────────────┘    │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐    │
│  │                  系统层                                  │    │
│  │  ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐    │    │
│  │  │ 相机API │  │ GPU加速 │  │ NPU加速 │  │ 文件系统│    │    │
│  │  │(Camera2)│  │(OpenCL) │  │(NNAPI)  │  │         │    │    │
│  │  └─────────┘  └─────────┘  └─────────┘  └─────────┘    │    │
│  └─────────────────────────────────────────────────────────┘    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 6.2 模型导出配置

#### 6.2.1 TensorFlow Lite导出

```python
# export_tflite.py
from ultralytics import YOLO

def export_tflite_models():
    # 加载训练好的模型
    model = YOLO('runs/segment/train/weights/best.pt')
    
    # 1. FP32模型（高精度，较大）
    model.export(
        format='tflite',
        imgsz=640,
        half=False,
        int8=False,
        data='road_defect.yaml'
    )
    
    # 2. FP16模型（平衡）
    model.export(
        format='tflite',
        imgsz=640,
        half=True,
        int8=False,
        data='road_defect.yaml'
    )
    
    # 3. INT8量化模型（轻量，推荐）
    model.export(
        format='tflite',
        imgsz=640,
        half=False,
        int8=True,
        data='road_defect.yaml',
        nms=True  # 包含NMS
    )
    
    # 4. 小尺寸输入模型（极速）
    model.export(
        format='tflite',
        imgsz=320,
        half=True,
        int8=True,
        data='road_defect.yaml'
    )

if __name__ == '__main__':
    export_tflite_models()
```

#### 6.2.2 Core ML导出（iOS）

```python
# 导出Core ML模型（iOS原生支持）
model.export(
    format='coreml',
    imgsz=640,
    half=True,
    nms=True,
    predict_proba=True
)
```

### 6.3 模型版本管理

```yaml
# models.yaml - 模型版本配置
models:
  v1.0.0:
    tflite_fp32:
      path: "models/road_defect_v1_fp32.tflite"
      size_mb: 25.3
      map50: 0.872
      inference_ms: 150
      target: "高精度需求场景"
    
    tflite_fp16:
      path: "models/road_defect_v1_fp16.tflite"
      size_mb: 12.7
      map50: 0.868
      inference_ms: 80
      target: "平衡场景（推荐）"
    
    tflite_int8:
      path: "models/road_defect_v1_int8.tflite"
      size_mb: 6.4
      map50: 0.845
      inference_ms: 50
      target: "低功耗场景"
    
    tflite_int8_320:
      path: "models/road_defect_v1_int8_320.tflite"
      size_mb: 2.1
      map50: 0.812
      inference_ms: 25
      target: "极速预览场景"

  # 云端大模型（备用）
  cloud_v1.0.0:
    onnx:
      path: "cloud_models/road_defect_v1.onnx"
      size_mb: 85.6
      map50: 0.915
      target: "云端高精度分析"
```

### 6.4 移动端推理代码（Android/Kotlin）

```kotlin
// RoadDefectDetector.kt
class RoadDefectDetector(context: Context) {
    
    private var interpreter: Interpreter? = null
    private val inputSize = 640
    private val numClasses = 5
    private val numMasks = 32
    
    init {
        loadModel(context)
    }
    
    private fun loadModel(context: Context) {
        val options = Interpreter.Options().apply {
            // 使用GPU加速
            addDelegate(GpuDelegate())
            // 或使用NNAPI
            // setUseNNAPI(true)
            setNumThreads(4)
        }
        
        interpreter = Interpreter(
            loadModelFile(context, "road_defect_v1_int8.tflite"),
            options
        )
    }
    
    fun detect(bitmap: Bitmap): DetectionResult {
        // 1. 预处理
        val inputBuffer = preprocess(bitmap)
        
        // 2. 推理
        val outputMap = mutableMapOf<Int, Any>()
        val boxes = Array(1) { Array(8400) { FloatArray(4 + numClasses + numMasks) } }
        val masks = Array(1) { Array(numMasks) { FloatArray(160 * 160) } }
        outputMap[0] = boxes
        outputMap[1] = masks
        
        interpreter?.runForMultipleInputsOutputs(arrayOf(inputBuffer), outputMap)
        
        // 3. 后处理
        return postprocess(boxes[0], masks[0], bitmap.width, bitmap.height)
    }
    
    private fun preprocess(bitmap: Bitmap): ByteBuffer {
        val scaledBitmap = Bitmap.createScaledBitmap(bitmap, inputSize, inputSize, true)
        val inputBuffer = ByteBuffer.allocateDirect(1 * inputSize * inputSize * 3 * 4)
        inputBuffer.order(ByteOrder.nativeOrder())
        
        val intValues = IntArray(inputSize * inputSize)
        scaledBitmap.getPixels(intValues, 0, inputSize, 0, 0, inputSize, inputSize)
        
        var pixel = 0
        for (i in 0 until inputSize) {
            for (j in 0 until inputSize) {
                val value = intValues[pixel++]
                // 归一化
                inputBuffer.putFloat(((value shr 16 and 0xFF) / 255.0f - 0.485f) / 0.229f)
                inputBuffer.putFloat(((value shr 8 and 0xFF) / 255.0f - 0.456f) / 0.224f)
                inputBuffer.putFloat(((value and 0xFF) / 255.0f - 0.406f) / 0.225f)
            }
        }
        
        return inputBuffer
    }
    
    private fun postprocess(
        boxes: Array<FloatArray>,
        masks: Array<FloatArray>,
        origWidth: Int,
        origHeight: Int
    ): DetectionResult {
        val detections = mutableListOf<DefectDetection>()
        
        // NMS处理
        val nmsBoxes = applyNMS(boxes, confidenceThreshold = 0.25, iouThreshold = 0.45)
        
        for (det in nmsBoxes) {
            // 解码分割掩码
            val mask = decodeMask(det.maskCoeffs, masks, origWidth, origHeight)
            
            // 计算病害参数
            val metrics = calculateMetrics(mask, det.bbox)
            
            detections.add(DefectDetection(
                classId = det.classId,
                className = CLASS_NAMES[det.classId],
                confidence = det.confidence,
                bbox = det.bbox,
                mask = mask,
                metrics = metrics,
                severity = calculateSeverity(det.classId, metrics)
            ))
        }
        
        return DetectionResult(detections)
    }
    
    companion object {
        val CLASS_NAMES = arrayOf(
            "横向裂缝", "纵向裂缝", "网状裂缝", "车辙", "坑洞"
        )
    }
}
```

### 6.5 移动端推理代码（iOS/Swift）

```swift
// RoadDefectDetector.swift
import CoreML
import Vision
import UIKit

class RoadDefectDetector {
    private var model: VNCoreMLModel?
    private let inputSize = CGSize(width: 640, height: 640)
    
    init() {
        loadModel()
    }
    
    private func loadModel() {
        do {
            let config = MLModelConfiguration()
            config.computeUnits = .all  // 使用GPU和NPU
            
            let model = try RoadDefectModel(configuration: config)
            self.model = try VNCoreMLModel(for: model.model)
        } catch {
            print("Failed to load model: \(error)")
        }
    }
    
    func detect(image: UIImage, completion: @escaping (DetectionResult) -> Void) {
        guard let model = model else {
            completion(DetectionResult(detections: []))
            return
        }
        
        let request = VNCoreMLRequest(model: model) { request, error in
            guard let results = request.results as? [VNRecognizedObjectObservation] else {
                completion(DetectionResult(detections: []))
                return
            }
            
            let detections = results.compactMap { observation -> DefectDetection? in
                guard let label = observation.labels.first,
                      label.confidence > 0.25 else { return nil }
                
                return DefectDetection(
                    classId: Int(label.identifier) ?? 0,
                    className: label.identifier,
                    confidence: Double(label.confidence),
                    bbox: observation.boundingBox,
                    mask: observation.instanceMask,
                    metrics: self.calculateMetrics(observation),
                    severity: self.calculateSeverity(observation)
                )
            }
            
            completion(DetectionResult(detections: detections))
        }
        
        request.imageCropAndScaleOption = .scaleFill
        
        guard let ciImage = CIImage(image: image) else { return }
        let handler = VNImageRequestHandler(ciImage: ciImage)
        
        do {
            try handler.perform([request])
        } catch {
            print("Detection failed: \(error)")
        }
    }
}
```

---

## 7. 推理性能优化

### 7.1 优化策略总览

```
┌─────────────────────────────────────────────────────────────────┐
│                    推理性能优化策略                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  模型层面优化                                            │   │
│  │  ├── 模型量化: INT8/FP16                               │   │
│  │  ├── 模型剪枝: 去除冗余连接                            │   │
│  │  ├── 知识蒸馏: 小模型学习大模型                        │   │
│  │  ├── 网络架构: MobileNet/EfficientNet骨干              │   │
│  │  └── 动态输入: 根据场景选择输入尺寸                    │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  推理引擎优化                                            │   │
│  │  ├── GPU加速: OpenCL/Vulkan                            │   │
│  │  ├── NPU加速: NNAPI/Core ML                            │   │
│  │  ├── 算子融合: 减少内存拷贝                            │   │
│  │  ├── 批处理: 多图并行推理                              │   │
│  │  └── 内存池: 预分配减少GC                              │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  应用层面优化                                            │   │
│  │  ├── 异步推理: 不阻塞UI                                │   │
│  │  ├── 预览降采样: 实时预览用小模型                      │   │
│  │  ├── 拍照精检: 拍照后用大模型                          │   │
│  │  ├── ROI裁剪: 只处理感兴趣区域                         │   │
│  │  ├── 结果缓存: 避免重复推理                            │   │
│  │  └── 智能触发: 只在画面稳定时推理                      │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 7.2 模型量化详细方案

#### 7.2.1 量化方法对比

| 量化方法 | 精度损失 | 速度提升 | 模型大小 | 适用场景 |
|----------|----------|----------|----------|----------|
| FP32 | 0% | 1x | 100% | 训练/高精度需求 |
| FP16 | <1% | 1.5-2x | 50% | 平衡场景 |
| INT8 (PTQ) | 2-5% | 2-3x | 25% | 通用部署 |
| INT8 (QAT) | <2% | 2-3x | 25% | 精度敏感 |
| INT4 | 5-10% | 3-4x | 12.5% | 极限压缩 |

#### 7.2.2 量化感知训练(QAT)

```python
# quantization_aware_training.py
import tensorflow as tf
from tensorflow_model_optimization.python.core.quantization.keras import quantize

def create_qat_model(model):
    """创建量化感知训练模型"""
    
    # 应用量化配置
    def apply_quantization_to_dense_and_conv(layer):
        if isinstance(layer, (tf.keras.layers.Dense, tf.keras.layers.Conv2D)):
            return tfmot.quantization.keras.quantize_annotate_layer(layer)
        return layer
    
    # 克隆模型并应用量化
    annotated_model = tf.keras.models.clone_model(
        model,
        clone_function=apply_quantization_to_dense_and_conv
    )
    
    # 构建量化模型
    quant_aware_model = tfmot.quantization.keras.quantize_apply(annotated_model)
    
    return quant_aware_model

def train_qat_model():
    # 加载预训练模型
    model = load_pretrained_model()
    
    # 创建QAT模型
    qat_model = create_qat_model(model)
    
    # 编译
    qat_model.compile(
        optimizer=tf.keras.optimizers.Adam(learning_rate=1e-5),
        loss='combined_loss',
        metrics=['accuracy']
    )
    
    # 微调训练
    qat_model.fit(
        train_dataset,
        validation_data=val_dataset,
        epochs=10,
        callbacks=[
            tf.keras.callbacks.EarlyStopping(patience=5),
            tf.keras.callbacks.ReduceLROnPlateau(factor=0.5, patience=3)
        ]
    )
    
    # 导出TFLite
    converter = tf.lite.TFLiteConverter.from_keras_model(qat_model)
    converter.optimizations = [tf.lite.Optimize.DEFAULT]
    converter.representative_dataset = representative_dataset
    converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS_INT8]
    converter.inference_input_type = tf.int8
    converter.inference_output_type = tf.int8
    
    tflite_model = converter.convert()
    
    with open('road_defect_qat_int8.tflite', 'wb') as f:
        f.write(tflite_model)
    
    return qat_model
```

### 7.3 动态输入尺寸策略

```python
# dynamic_input_strategy.py
class DynamicInputStrategy:
    """
    根据使用场景动态选择输入尺寸
    """
    
    MODEL_CONFIGS = {
        'preview': {
            'input_size': 320,
            'model_path': 'road_defect_int8_320.tflite',
            'confidence_threshold': 0.3,
            'nms_threshold': 0.5,
            'max_detections': 10
        },
        'standard': {
            'input_size': 640,
            'model_path': 'road_defect_int8.tflite',
            'confidence_threshold': 0.25,
            'nms_threshold': 0.45,
            'max_detections': 50
        },
        'high_precision': {
            'input_size': 1280,
            'model_path': 'road_defect_fp16.tflite',
            'confidence_threshold': 0.2,
            'nms_threshold': 0.4,
            'max_detections': 100
        }
    }
    
    def __init__(self):
        self.models = {}
        self.current_mode = 'standard'
        
    def load_models(self):
        """预加载所有模型"""
        for mode, config in self.MODEL_CONFIGS.items():
            self.models[mode] = self.load_model(config['model_path'])
    
    def detect(self, image, mode='auto', battery_level=100):
        """
        智能选择模式进行检测
        
        Args:
            image: 输入图像
            mode: 'auto', 'preview', 'standard', 'high_precision'
            battery_level: 电池电量百分比
        """
        if mode == 'auto':
            mode = self.select_mode(battery_level)
        
        config = self.MODEL_CONFIGS[mode]
        model = self.models[mode]
        
        # 预处理
        input_tensor = self.preprocess(image, config['input_size'])
        
        # 推理
        outputs = model.predict(input_tensor)
        
        # 后处理
        results = self.postprocess(
            outputs,
            config['confidence_threshold'],
            config['nms_threshold'],
            config['max_detections']
        )
        
        return results
    
    def select_mode(self, battery_level):
        """根据条件选择最佳模式"""
        if battery_level < 20:
            return 'preview'  # 低电量用轻量模型
        elif battery_level > 80:
            return 'high_precision'  # 高电量用高精度
        else:
            return 'standard'
```

### 7.4 性能基准测试

#### 7.4.1 测试配置

| 设备 | 处理器 | 内存 | 测试模型 |
|------|--------|------|----------|
| iPhone 14 Pro | A16 Bionic | 6GB | INT8/FP16 |
| iPhone 13 | A15 Bionic | 4GB | INT8 |
| Samsung S23 | Snapdragon 8 Gen 2 | 8GB | INT8/FP16 |
| Xiaomi 13 | Snapdragon 8 Gen 2 | 8GB | INT8 |
| 中低端机 | Snapdragon 778G | 6GB | INT8-320 |

#### 7.4.2 预期性能指标

| 设备 | 模型 | 输入尺寸 | 推理时间 | FPS | 内存占用 |
|------|------|----------|----------|-----|----------|
| iPhone 14 Pro | INT8 | 640 | 35ms | 28 | 180MB |
| iPhone 14 Pro | FP16 | 640 | 45ms | 22 | 220MB |
| iPhone 13 | INT8 | 640 | 50ms | 20 | 160MB |
| iPhone 13 | INT8-320 | 320 | 20ms | 50 | 120MB |
| Samsung S23 | INT8 | 640 | 40ms | 25 | 200MB |
| 中低端机 | INT8-320 | 320 | 60ms | 16 | 150MB |

### 7.5 异步推理实现

```kotlin
// AsyncDetector.kt (Android)
class AsyncDetector(context: Context) {
    
    private val detector = RoadDefectDetector(context)
    private val scope = CoroutineScope(Dispatchers.Default + Job())
    private val inferenceQueue = Channel<InferenceRequest>(Channel.BUFFERED)
    
    init {
        // 启动推理工作线程
        scope.launch {
            for (request in inferenceQueue) {
                val result = withContext(Dispatchers.Default) {
                    detector.detect(request.bitmap)
                }
                request.callback(result)
            }
        }
    }
    
    fun detectAsync(bitmap: Bitmap, callback: (DetectionResult) -> Unit) {
        scope.launch {
            inferenceQueue.send(InferenceRequest(bitmap, callback))
        }
    }
    
    data class InferenceRequest(
        val bitmap: Bitmap,
        val callback: (DetectionResult) -> Unit
    )
    
    fun release() {
        scope.cancel()
        inferenceQueue.close()
    }
}
```

---

## 8. 病害分析逻辑

### 8.1 分析系统架构

```
┌─────────────────────────────────────────────────────────────────┐
│                    病害智能分析系统                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  输入层                                                  │   │
│  │  ├── 检测输出: 病害位置、类别、分割掩码                  │   │
│  │  ├── 环境数据: 天气、温度、时间                          │   │
│  │  ├── 道路信息: 路面类型、使用年限、交通量                │   │
│  │  └── 历史数据: 该位置历史病害记录                        │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  分析引擎层                                              │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐  │   │
│  │  │ 原因分析器  │  │ 严重度评估  │  │ 治理建议生成    │  │   │
│  │  │ (规则+ML)   │  │ (评分模型)  │  │ (知识图谱)      │  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘  │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  输出层                                                  │   │
│  │  ├── 病害诊断报告                                        │   │
│  │  ├── 严重程度评级                                        │   │
│  │  ├── 原因分析结果                                        │   │
│  │  ├── 治理方案建议                                        │   │
│  │  └── 维护优先级排序                                      │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 8.2 病害原因分析规则库

#### 8.2.1 裂缝原因分析

```python
CRACK_CAUSE_RULES = {
    "D01-01": {  # 横向裂缝
        "primary_causes": [
            {
                "cause": "温度应力",
                "probability": 0.7,
                "indicators": ["裂缝笔直", "贯穿整个路面", "间距均匀"],
                "season": ["冬季", "早春"],
                "description": "温度变化导致沥青收缩产生拉应力"
            },
            {
                "cause": "反射裂缝",
                "probability": 0.5,
                "indicators": ["位于接缝上方", "旧路面改建"],
                "description": "下层水泥板接缝反射到面层"
            },
            {
                "cause": "疲劳开裂",
                "probability": 0.3,
                "indicators": ["路面使用年限>5年", "交通量大"],
                "description": "重复荷载作用下的疲劳损伤"
            }
        ],
        "contributing_factors": [
            "沥青老化",
            "基层强度不足",
            "施工接缝处理不当"
        ]
    },
    
    "D01-02": {  # 纵向裂缝
        "primary_causes": [
            {
                "cause": "路基不均匀沉降",
                "probability": 0.6,
                "indicators": ["沿道路中线", "高填方路段"],
                "description": "路基压实不均匀导致差异沉降"
            },
            {
                "cause": "施工冷接缝",
                "probability": 0.5,
                "indicators": ["位于摊铺接缝处", "新修路面"],
                "description": "摊铺机接缝处粘结不良"
            },
            {
                "cause": "边缘排水不畅",
                "probability": 0.4,
                "indicators": ["靠近路肩", "排水设施缺失"],
                "description": "路肩积水软化路基"
            }
        ]
    },
    
    "D01-03": {  # 网状裂缝
        "primary_causes": [
            {
                "cause": "沥青老化",
                "probability": 0.8,
                "indicators": ["路面使用年限>8年", "颜色变深"],
                "description": "沥青氧化变硬失去弹性"
            },
            {
                "cause": "疲劳损伤",
                "probability": 0.6,
                "indicators": ["重载交通", "结构层厚度不足"],
                "description": "结构层在重复荷载下疲劳破坏"
            }
        ]
    }
}
```

#### 8.2.2 坑洞原因分析

```python
POTHOLE_CAUSE_RULES = {
    "D03-01": {
        "primary_causes": [
            {
                "cause": "水损害",
                "probability": 0.85,
                "indicators": ["雨后出现", "松散边缘", "深度较大"],
                "description": "水进入路面结构，在车辆荷载作用下产生泵吸作用，剥离沥青与骨料"
            },
            {
                "cause": "裂缝扩展",
                "probability": 0.6,
                "indicators": ["周围有裂缝", "裂缝交汇处"],
                "description": "裂缝处水渗入，在荷载作用下裂缝扩展形成坑洞"
            },
            {
                "cause": "材料质量差",
                "probability": 0.4,
                "indicators": ["新修路面", "多处同时出现"],
                "description": "沥青与骨料粘结力不足"
            }
        ],
        "risk_factors": {
            "high_risk": ["雨季", "冻融地区", "排水不良路段"],
            "medium_risk": ["重载路段", "旧路面", "施工质量一般"]
        }
    }
}
```

### 8.3 严重程度评估算法

```python
class SeverityAssessor:
    """
    病害严重程度综合评估
    """
    
    # 各病害类型的权重系数
    WEIGHTS = {
        'D01-01': {'width': 0.4, 'length': 0.3, 'density': 0.2, 'age': 0.1},
        'D01-02': {'width': 0.3, 'length': 0.4, 'density': 0.2, 'age': 0.1},
        'D01-03': {'area': 0.5, 'density': 0.3, 'age': 0.2},
        'D02-01': {'depth': 0.5, 'width': 0.3, 'length': 0.2},
        'D03-01': {'diameter': 0.3, 'depth': 0.4, 'edge_condition': 0.3},
    }
    
    # 严重程度阈值
    THRESHOLDS = {
        'D01-01': {
            'width': [(3, 1), (6, 3), (10, 6), (float('inf'), 9)],
            'length': [(500, 1), (1000, 3), (2000, 6), (float('inf'), 9)],
        },
        'D03-01': {
            'diameter': [(100, 1), (300, 3), (500, 6), (float('inf'), 9)],
            'depth': [(25, 1), (50, 3), (75, 6), (float('inf'), 9)],
        }
    }
    
    def assess_severity(self, defect_type, measurements, context):
        """
        评估病害严重程度
        
        Args:
            defect_type: 病害类型编码
            measurements: 测量参数
            context: 环境上下文
        
        Returns:
            severity_score: 0-10的严重程度评分
            severity_level: 严重程度等级
            urgency: 处理紧急度建议
        """
        weights = self.WEIGHTS.get(defect_type, {})
        thresholds = self.THRESHOLDS.get(defect_type, {})
        
        scores = []
        for param, weight in weights.items():
            if param in measurements:
                value = measurements[param]
                param_thresholds = thresholds.get(param, [])
                score = self._get_score_from_thresholds(value, param_thresholds)
                scores.append(score * weight)
        
        # 计算加权平均分
        base_score = sum(scores)
        
        # 应用上下文调整
        adjusted_score = self._apply_context_adjustment(base_score, context)
        
        # 确保在0-10范围内
        final_score = max(0, min(10, adjusted_score))
        
        # 确定等级和紧急度
        level, urgency = self._get_level_and_urgency(final_score, defect_type)
        
        return {
            'score': round(final_score, 1),
            'level': level,
            'urgency': urgency,
            'factors': self._explain_factors(defect_type, measurements, context)
        }
    
    def _apply_context_adjustment(self, base_score, context):
        """根据环境因素调整分数"""
        adjustment = 0
        
        # 交通量影响
        traffic = context.get('traffic_volume', 'medium')
        traffic_factor = {'low': -0.5, 'medium': 0, 'high': 1.0, 'very_high': 2.0}
        adjustment += traffic_factor.get(traffic, 0)
        
        # 天气影响
        weather = context.get('weather', 'dry')
        if weather in ['rainy', 'snowy']:
            adjustment += 1.0
        
        # 位置影响
        location = context.get('location_type', 'normal')
        if location in ['bridge', 'tunnel', 'intersection']:
            adjustment += 1.0
        
        # 路面年龄影响
        age = context.get('pavement_age', 5)
        if age > 10:
            adjustment += 0.5
        elif age < 2:
            adjustment -= 0.5
        
        return base_score + adjustment
    
    def _get_level_and_urgency(self, score, defect_type):
        """根据分数确定等级和紧急度"""
        if score <= 3:
            return "轻微", "建议6个月内检查"
        elif score <= 5:
            return "中等", "建议3个月内处理"
        elif score <= 7:
            return "严重", "建议1个月内处理"
        elif score <= 8.5:
            return "很严重", "建议2周内处理"
        else:
            return "极严重", "建议立即处理"
```

### 8.4 治理建议知识库

```python
MAINTENANCE_RECOMMENDATIONS = {
    "D01-01": {  # 横向裂缝
        "轻微": {
            "methods": ["灌缝处理"],
            "materials": ["热灌缝胶", "冷灌缝胶"],
            "cost_estimate": "5-10元/米",
            "duration": "1-2年",
            "procedure": [
                "1. 清理裂缝内杂物和灰尘",
                "2. 使用高压空气吹干",
                "3. 加热灌缝胶至适宜温度",
                "4. 灌入裂缝并刮平",
                "5. 待冷却后开放交通"
            ]
        },
        "中等": {
            "methods": ["开槽灌缝", "贴缝带"],
            "materials": ["改性沥青灌缝胶", "自粘式贴缝带"],
            "cost_estimate": "15-30元/米",
            "duration": "2-3年",
            "procedure": [
                "1. 沿裂缝开槽(宽10mm, 深15mm)",
                "2. 清理槽内杂物",
                "3. 涂刷粘结剂",
                "4. 填充灌缝材料",
                "5. 压实并养护"
            ]
        },
        "严重": {
            "methods": ["局部铣刨重铺", "超薄罩面"],
            "materials": ["改性沥青混合料", "超薄磨耗层材料"],
            "cost_estimate": "80-150元/平方米",
            "duration": "3-5年",
            "procedure": [
                "1. 标记病害区域",
                "2. 铣刨损坏面层",
                "3. 清理基层",
                "4. 喷洒粘层油",
                "5. 摊铺新沥青混合料",
                "6. 压实成型"
            ]
        }
    },
    
    "D03-01": {  # 坑洞
        "轻微": {
            "methods": ["冷补料修补"],
            "materials": ["沥青冷补料"],
            "cost_estimate": "50-100元/个",
            "duration": "临时性(6-12个月)",
            "procedure": [
                "1. 清理坑洞内松散材料",
                "2. 坑洞壁涂刷粘层油",
                "3. 分层填入冷补料",
                "4. 用工具压实",
                "5. 表面略高于周围路面"
            ]
        },
        "中等": {
            "methods": ["热补料修补"],
            "materials": ["热拌沥青混合料"],
            "cost_estimate": "100-200元/个",
            "duration": "2-3年",
            "procedure": [
                "1. 切割规整坑洞边缘",
                "2. 清除所有松散材料",
                "3. 坑壁涂刷热沥青",
                "4. 填入热拌混合料",
                "5. 分层压实"
            ]
        },
        "严重": {
            "methods": ["局部结构修复"],
            "materials": ["新沥青混合料", "基层稳定材料"],
            "cost_estimate": "300-500元/个",
            "duration": "5年以上",
            "procedure": [
                "1. 确定修复范围(比病害大30cm)",
                "2. 铣刨面层和损坏基层",
                "3. 处理路基(必要时)",
                "4. 重新铺筑基层",
                "5. 铺筑面层",
                "6. 充分压实"
            ]
        }
    }
}
```

### 8.5 综合分析报告生成

```python
class DefectReportGenerator:
    """
    生成病害综合分析报告
    """
    
    def generate_report(self, detection_result, image_metadata, road_info):
        """
        生成完整的病害分析报告
        """
        report = {
            "report_id": generate_uuid(),
            "timestamp": datetime.now().isoformat(),
            "location": {
                "gps": image_metadata.get('gps'),
                "address": image_metadata.get('address'),
                "road_name": road_info.get('name'),
                "road_section": road_info.get('section')
            },
            "image_info": {
                "filename": image_metadata.get('filename'),
                "resolution": image_metadata.get('resolution'),
                "capture_time": image_metadata.get('timestamp')
            },
            "summary": self._generate_summary(detection_result),
            "detailed_analysis": [],
            "overall_assessment": {},
            "recommendations": []
        }
        
        # 详细分析每个病害
        for defect in detection_result.detections:
            analysis = self._analyze_single_defect(defect, road_info)
            report["detailed_analysis"].append(analysis)
        
        # 整体评估
        report["overall_assessment"] = self._assess_overall_condition(
            detection_result, road_info
        )
        
        # 生成建议
        report["recommendations"] = self._generate_recommendations(
            report["detailed_analysis"],
            report["overall_assessment"]
        )
        
        return report
    
    def _analyze_single_defect(self, defect, road_info):
        """分析单个病害"""
        defect_type = defect['class_id']
        measurements = defect['metrics']
        
        # 原因分析
        cause_analysis = self._analyze_cause(defect_type, measurements, road_info)
        
        # 严重度评估
        severity = self.severity_assessor.assess_severity(
            defect_type, measurements, road_info
        )
        
        # 治理建议
        maintenance = self._get_maintenance_recommendation(
            defect_type, severity['level']
        )
        
        return {
            "defect_id": defect['id'],
            "type": {
                "code": defect_type,
                "name": defect['class_name'],
                "category": self._get_category(defect_type)
            },
            "location": defect['bbox'],
            "measurements": measurements,
            "cause_analysis": cause_analysis,
            "severity": severity,
            "maintenance": maintenance,
            "estimated_cost": self._estimate_cost(defect_type, measurements, maintenance)
        }
    
    def _generate_summary(self, detection_result):
        """生成摘要信息"""
        defects_by_type = defaultdict(list)
        for d in detection_result.detections:
            defects_by_type[d['class_name']].append(d)
        
        return {
            "total_defects": len(detection_result.detections),
            "defect_types": {
                name: len(items) for name, items in defects_by_type.items()
            },
            "severity_distribution": self._count_by_severity(detection_result.detections),
            "requires_immediate_attention": any(
                d['severity']['score'] > 8 for d in detection_result.detections
            )
        }
```

---

## 9. 云端AI服务备选方案

### 9.1 云端服务架构

```
┌─────────────────────────────────────────────────────────────────┐
│                    云端AI服务架构                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                    API Gateway                          │   │
│  │         (Kong / AWS API Gateway / Nginx)                │   │
│  │              - 认证授权                                 │   │
│  │              - 流量控制                                 │   │
│  │              - 负载均衡                                 │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              Kubernetes Cluster                         │   │
│  │  ┌─────────────────────────────────────────────────┐    │   │
│  │  │              Inference Service                    │    │   │
│  │  │  ┌─────────────┐  ┌─────────────┐  ┌─────────┐  │    │   │
│  │  │  │  Pod 1      │  │  Pod 2      │  │  Pod N  │  │    │   │
│  │  │  │  (GPU)      │  │  (GPU)      │  │  (GPU)  │  │    │   │
│  │  │  │  YOLOv8-X   │  │  YOLOv8-X   │  │  ...    │  │    │   │
│  │  │  └─────────────┘  └─────────────┘  └─────────┘  │    │   │
│  │  │  HPA: 根据负载自动伸缩 (2-20 pods)              │    │   │
│  │  └─────────────────────────────────────────────────┘    │   │
│  │                                                              │
│  │  ┌─────────────────────────────────────────────────┐    │   │
│  │  │              Analysis Service                   │    │   │
│  │  │  - 病害分析                                     │    │   │
│  │  │  - 严重度评估                                   │    │   │
│  │  │  - 治理建议                                     │    │   │
│  │  └─────────────────────────────────────────────────┘    │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              数据存储层                                  │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐  │   │
│  │  │  PostgreSQL │  │  Redis      │  │  Object Storage │  │   │
│  │  │  (元数据)   │  │  (缓存)     │  │  (图像/结果)    │  │   │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘  │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 9.2 API接口设计

#### 9.2.1 病害检测接口

```yaml
# API: POST /api/v1/detect

Request:
  headers:
    Authorization: Bearer {token}
    Content-Type: multipart/form-data
  
  body:
    image: File  # 图像文件 (jpg/png, max 10MB)
    options:
      model: string  # "standard" | "high_precision" | "fast"
      include_analysis: boolean  # 是否包含详细分析
      road_info:
        type: string  # 路面类型
        age: number   # 使用年限
        traffic: string  # 交通量

Response:
  200:
    request_id: string
    processing_time_ms: number
    model_version: string
    
    detections:
      - id: number
        class_code: string
        class_name: string
        confidence: number
        bbox:
          x: number
          y: number
          width: number
          height: number
        segmentation:
          mask_url: string  # 掩码图像URL
          area_mm2: number
        measurements:
          length_mm: number
          width_mm: number
          depth_estimate_mm: number
        severity:
          score: number
          level: string
          urgency: string
    
    analysis:  # 当include_analysis=true时返回
      overall_pci: number
      pavement_condition: string
      primary_causes: [string]
      maintenance_recommendations:
        - method: string
          estimated_cost: string
          priority: number
    
  400:
    error: "INVALID_IMAGE"
    message: "图像格式不支持或文件过大"
  
  429:
    error: "RATE_LIMIT_EXCEEDED"
    message: "请求频率超限"
    retry_after: number
  
  500:
    error: "INTERNAL_ERROR"
    message: "服务器内部错误"
```

#### 9.2.2 批量检测接口

```yaml
# API: POST /api/v1/batch_detect

Request:
  images: [File]  # 最多10张图像
  callback_url: string  # 可选，异步回调
  
Response (同步):
  202:
    batch_id: string
    status: "processing"
    estimated_time_ms: number

Response (异步回调):
  POST {callback_url}
  batch_id: string
  status: "completed"
  results: [...]  # 每张图像的检测结果
```

### 9.3 云端模型配置

```yaml
# cloud_models.yaml
cloud_models:
  yolov8x_seg:
    name: "YOLOv8-X-Seg"
    description: "高精度分割模型"
    input_size: 1280
    backbone: "CSPDarknet-X"
    parameters: "68M"
    gpu_memory: "4GB"
    inference_time: "150ms (V100)"
    map50: 0.92
    map50_95: 0.75
    use_case: "高精度分析场景"
    
  yolov8l_seg:
    name: "YOLOv8-L-Seg"
    description: "平衡精度和速度"
    input_size: 1024
    backbone: "CSPDarknet-L"
    parameters: "44M"
    gpu_memory: "2.5GB"
    inference_time: "80ms (V100)"
    map50: 0.89
    map50_95: 0.71
    use_case: "通用检测场景"
    
  yolov8m_seg:
    name: "YOLOv8-M-Seg"
    description: "快速检测"
    input_size: 640
    backbone: "CSPDarknet-M"
    parameters: "27M"
    gpu_memory: "1.5GB"
    inference_time: "40ms (V100)"
    map50: 0.85
    map50_95: 0.66
    use_case: "高并发场景"

# 自动模型选择策略
model_selection:
  rules:
    - condition: "confidence < 0.7"
      action: "upgrade_to_higher_precision"
    - condition: "queue_depth > 10"
      action: "use_faster_model"
    - condition: "gpu_utilization > 80%"
      action: "scale_up_pods"
```

### 9.4 混合推理策略

```python
class HybridInferenceEngine:
    """
    混合推理引擎：本地模型 + 云端模型
    """
    
    def __init__(self, local_detector, cloud_client):
        self.local_detector = local_detector
        self.cloud_client = cloud_client
        self.confidence_threshold = 0.7
        
    async def detect(self, image, strategy='auto'):
        """
        智能选择本地或云端推理
        
        Args:
            image: 输入图像
            strategy: 'local_only', 'cloud_only', 'auto', 'hybrid'
        """
        if strategy == 'local_only':
            return await self._local_detect(image)
        
        elif strategy == 'cloud_only':
            return await self._cloud_detect(image)
        
        elif strategy == 'hybrid':
            # 先本地检测，低置信度再云端确认
            local_result = await self._local_detect(image)
            
            # 检查是否有低置信度检测
            low_conf_detections = [
                d for d in local_result.detections 
                if d.confidence < self.confidence_threshold
            ]
            
            if low_conf_detections:
                # 对低置信度区域进行云端精检
                cloud_result = await self._cloud_detect_regions(
                    image, low_conf_detections
                )
                # 合并结果
                return self._merge_results(local_result, cloud_result)
            
            return local_result
        
        elif strategy == 'auto':
            # 根据网络状况和设备性能自动选择
            if self._should_use_cloud():
                return await self._cloud_detect(image)
            else:
                return await self._local_detect(image)
    
    def _should_use_cloud(self):
        """判断是否应使用云端推理"""
        conditions = [
            self.network_quality == 'good',
            self.battery_level > 30,
            self.user_preference != 'offline_only'
        ]
        return all(conditions)
    
    async def _cloud_detect_regions(self, image, regions):
        """仅对指定区域进行云端检测"""
        # 裁剪ROI区域
        roi_images = [self._crop_region(image, r.bbox) for r in regions]
        
        # 批量云端检测
        results = await self.cloud_client.batch_detect(roi_images)
        
        return results
```

### 9.5 服务部署配置

```yaml
# k8s-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: road-defect-detector
spec:
  replicas: 3
  selector:
    matchLabels:
      app: road-defect-detector
  template:
    metadata:
      labels:
        app: road-defect-detector
    spec:
      containers:
      - name: detector
        image: road-defect/detector:v1.0.0
        resources:
          limits:
            nvidia.com/gpu: 1
            memory: "8Gi"
            cpu: "4"
          requests:
            memory: "4Gi"
            cpu: "2"
        ports:
        - containerPort: 8000
        env:
        - name: MODEL_PATH
          value: "/models/yolov8x-seg.onnx"
        - name: BATCH_SIZE
          value: "4"
        - name: MAX_IMAGE_SIZE
          value: "4096"
      nodeSelector:
        accelerator: nvidia-t4
      
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: road-defect-detector-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: road-defect-detector
  minReplicas: 2
  maxReplicas: 20
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Pods
    pods:
      metric:
        name: inference_queue_depth
      target:
        type: AverageValue
        averageValue: "5"
  behavior:
    scaleUp:
      stabilizationWindowSeconds: 30
      policies:
      - type: Percent
        value: 100
        periodSeconds: 30
    scaleDown:
      stabilizationWindowSeconds: 300
      policies:
      - type: Percent
        value: 10
        periodSeconds: 60
```

### 9.6 成本估算

| 服务类型 | 配置 | 单价 | 月成本估算 |
|----------|------|------|------------|
| GPU推理节点 | 4×T4 | $0.35/小时 | ~$1000 |
| CPU分析节点 | 8核16GB | $0.10/小时 | ~$200 |
| 对象存储 | 1TB | $0.023/GB | ~$23 |
| 数据库 | PostgreSQL | $0.02/小时 | ~$15 |
| API网关 | 100万请求 | $3.50/百万 | ~$10 |
| **总计** | - | - | **~$1250/月** |

---

## 10. 项目实施计划

### 10.1 开发阶段规划

```
┌─────────────────────────────────────────────────────────────────┐
│                    项目实施时间线                                │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  阶段1: 数据准备 (2个月)                                         │
│  ├── 公开数据集收集和整理                                        │
│  ├── 自有数据采集                                                │
│  ├── 数据标注平台搭建                                            │
│  └── 标注质量验收                                                │
│                                                                  │
│  阶段2: 模型开发 (3个月)                                         │
│  ├── 基线模型训练和评估                                          │
│  ├── 模型优化和调参                                              │
│  ├── 多任务分支开发                                              │
│  └── 模型量化和压缩                                              │
│                                                                  │
│  阶段3: 移动端集成 (2个月)                                       │
│  ├── 推理引擎集成                                                │
│  ├── 性能优化                                                    │
│  ├── UI界面开发                                                  │
│  └── 离线功能实现                                                │
│                                                                  │
│  阶段4: 分析系统 (2个月)                                         │
│  ├── 原因分析规则库构建                                          │
│  ├── 严重度评估模型                                              │
│  ├── 治理建议知识库                                              │
│  └── 报告生成系统                                                │
│                                                                  │
│  阶段5: 云端服务 (2个月)                                         │
│  ├── API服务开发                                                 │
│  ├── 混合推理策略                                                │
│  ├── 部署和运维                                                  │
│  └── 监控和告警                                                  │
│                                                                  │
│  阶段6: 测试优化 (1个月)                                         │
│  ├── 功能测试                                                    │
│  ├── 性能测试                                                    │
│  ├── 用户验收测试                                                │
│  └── 问题修复和优化                                              │
│                                                                  │
│  总计: 12个月                                                    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 10.2 团队配置建议

| 角色 | 人数 | 职责 |
|------|------|------|
| 项目经理 | 1 | 项目管理和协调 |
| AI算法工程师 | 2 | 模型开发和优化 |
| 移动端开发工程师 | 2 | iOS/Android开发 |
| 后端开发工程师 | 2 | 云端服务开发 |
| 数据工程师 | 1 | 数据处理和管理 |
| 测试工程师 | 1 | 质量保证 |
| 产品经理 | 1 | 需求分析和设计 |
| UI/UX设计师 | 1 | 界面设计 |
| **总计** | **11人** | - |

---

## 11. 附录

### 11.1 参考标准

- JTG 5210-2018 公路技术状况评定标准
- ASTM D6433 - Standard Practice for Roads and Parking Lots Pavement Condition Index Surveys
- AASHTO PP 69 - Standard Practice for Collecting Images of Pavement Surfaces for Distress Detection

### 11.2 开源资源

| 资源 | 链接 | 用途 |
|------|------|------|
| YOLOv8 | https://github.com/ultralytics/ultralytics | 目标检测框架 |
| TensorFlow Lite | https://www.tensorflow.org/lite | 移动端部署 |
| PyTorch Mobile | https://pytorch.org/mobile | 移动端部署 |
| OpenCV | https://opencv.org | 图像处理 |
| Label Studio | https://labelstud.io | 数据标注 |

### 11.3 术语表

| 术语 | 说明 |
|------|------|
| mAP | 平均精度均值 (mean Average Precision) |
| IoU | 交并比 (Intersection over Union) |
| NMS | 非极大值抑制 (Non-Maximum Suppression) |
| QAT | 量化感知训练 (Quantization Aware Training) |
| PTQ | 训练后量化 (Post-Training Quantization) |
| PCI | 路面状况指数 (Pavement Condition Index) |
| TFLite | TensorFlow Lite |
| NNAPI | Android神经网络API |

---

**文档结束**

*本文档为道路养护智能巡检APP的AI识别技术方案，涵盖了从算法选型到部署落地的完整技术路线。*
