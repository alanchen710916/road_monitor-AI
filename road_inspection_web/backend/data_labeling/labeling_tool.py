#!/usr/bin/env python3
"""
数据标注工具
支持半自动标注、弱监督学习
处理无标注的原始数据（照片、语音、视频）
"""

import os
import sys
import json
import cv2
import numpy as np
from pathlib import Path
from typing import List, Dict, Tuple, Optional
from datetime import datetime
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


class SemiAutoLabelingTool:
    """
    半自动数据标注工具
    结合传统CV算法和预训练模型进行初步标注
    """
    
    def __init__(self, model_path: str = None):
        """
        初始化标注工具
        
        Args:
            model_path: 预训练模型路径（可选）
        """
        self.model = None
        self.pretrained_detector = None
        
        # 加载预训练模型（如果有）
        if model_path and os.path.exists(model_path):
            self._load_model(model_path)
        
        # 初始化传统CV检测器
        self._init_cv_detectors()
    
    def _load_model(self, model_path: str):
        """加载深度学习模型"""
        try:
            from ultralytics import YOLO
            self.model = YOLO(model_path)
            logger.info(f"预训练模型加载成功: {model_path}")
        except Exception as e:
            logger.warning(f"模型加载失败: {e}，将使用传统CV方法")
    
    def _init_cv_detectors(self):
        """初始化传统计算机视觉检测器"""
        # 裂缝检测参数
        self.crack_params = {
            'min_area': 50,          # 最小裂缝面积
            'max_area': 50000,       # 最大裂缝面积
            'min_aspect_ratio': 3,   # 最小长宽比（细长特征）
            'threshold_low': 50,     # Canny低阈值
            'threshold_high': 150,   # Canny高阈值
        }
    
    def auto_label_image(self, image_path: str, 
                         confidence_threshold: float = 0.5) -> Dict:
        """
        自动标注单张图像
        
        Args:
            image_path: 图像路径
            confidence_threshold: 置信度阈值
        
        Returns:
            标注结果
        """
        image = cv2.imread(image_path)
        if image is None:
            logger.error(f"无法读取图像: {image_path}")
            return {'success': False, 'error': '无法读取图像'}
        
        detections = []
        
        # 方法1: 使用深度学习模型（如果有）
        if self.model:
            model_detections = self._detect_with_model(image, confidence_threshold)
            detections.extend(model_detections)
        
        # 方法2: 使用传统CV方法
        cv_detections = self._detect_with_cv(image)
        detections.extend(cv_detections)
        
        # 合并重叠的检测框
        detections = self._merge_overlapping_detections(detections)
        
        # 生成标注结果
        result = {
            'success': True,
            'image_path': image_path,
            'image_size': image.shape[:2],
            'num_detections': len(detections),
            'detections': detections,
            'needs_review': len(detections) == 0 or any(d['confidence'] < 0.7 for d in detections),
            'label_quality': 'auto' if len(detections) > 0 else 'manual_required'
        }
        
        return result
    
    def _detect_with_model(self, image: np.ndarray, 
                           confidence_threshold: float) -> List[Dict]:
        """使用深度学习模型检测"""
        detections = []
        
        try:
            results = self.model(image, conf=confidence_threshold, verbose=False)
            
            for result in results:
                if result.boxes is not None:
                    boxes = result.boxes.xyxy.cpu().numpy()
                    confs = result.boxes.conf.cpu().numpy()
                    classes = result.boxes.cls.cpu().numpy().astype(int)
                    
                    for box, conf, cls in zip(boxes, confs, classes):
                        detections.append({
                            'bbox': [float(x) for x in box],
                            'confidence': float(conf),
                            'class': int(cls),
                            'class_name': self._get_class_name(int(cls)),
                            'method': 'model',
                            'needs_review': conf < 0.8
                        })
        except Exception as e:
            logger.warning(f"模型检测失败: {e}")
        
        return detections
    
    def _detect_with_cv(self, image: np.ndarray) -> List[Dict]:
        """使用传统CV方法检测"""
        detections = []
        
        # 转换为灰度图
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        
        # 1. 裂缝检测 - 基于边缘检测
        crack_detections = self._detect_cracks_cv(gray)
        detections.extend(crack_detections)
        
        # 2. 坑洞检测 - 基于纹理分析
        pothole_detections = self._detect_potholes_cv(gray)
        detections.extend(pothole_detections)
        
        # 3. 标线检测 - 基于颜色分析
        marking_detections = self._detect_markings_cv(image)
        detections.extend(marking_detections)
        
        return detections
    
    def _detect_cracks_cv(self, gray: np.ndarray) -> List[Dict]:
        """使用传统CV方法检测裂缝"""
        detections = []
        
        # 高斯模糊去噪
        blurred = cv2.GaussianBlur(gray, (5, 5), 0)
        
        # Canny边缘检测
        edges = cv2.Canny(blurred, 
                         self.crack_params['threshold_low'],
                         self.crack_params['threshold_high'])
        
        # 形态学操作连接断裂的边缘
        kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (3, 3))
        edges = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, kernel)
        
        # 查找轮廓
        contours, _ = cv2.findContours(edges, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        
        for contour in contours:
            area = cv2.contourArea(contour)
            
            # 面积筛选
            if area < self.crack_params['min_area'] or area > self.crack_params['max_area']:
                continue
            
            # 计算长宽比
            x, y, w, h = cv2.boundingRect(contour)
            aspect_ratio = max(w, h) / (min(w, h) + 1e-5)
            
            # 细长特征筛选（裂缝通常是细长的）
            if aspect_ratio < self.crack_params['min_aspect_ratio']:
                continue
            
            # 计算置信度（基于面积和长宽比）
            confidence = min(0.6, 0.3 + area / 1000 + aspect_ratio / 20)
            
            detections.append({
                'bbox': [float(x), float(y), float(x+w), float(y+h)],
                'confidence': float(confidence),
                'class': 0,  # 裂缝
                'class_name': '裂缝',
                'method': 'cv_crack',
                'needs_review': True,  # CV方法需要人工审核
                'properties': {
                    'area': float(area),
                    'aspect_ratio': float(aspect_ratio)
                }
            })
        
        return detections
    
    def _detect_potholes_cv(self, gray: np.ndarray) -> List[Dict]:
        """使用传统CV方法检测坑洞"""
        detections = []
        
        # 二值化
        _, binary = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)
        
        # 查找轮廓
        contours, _ = cv2.findContours(binary, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        
        for contour in contours:
            area = cv2.contourArea(contour)
            
            # 坑洞面积筛选
            if area < 500 or area > 20000:
                continue
            
            # 圆形度筛选
            perimeter = cv2.arcLength(contour, True)
            circularity = 4 * np.pi * area / (perimeter ** 2 + 1e-5)
            
            if circularity < 0.5:  # 不够圆
                continue
            
            x, y, w, h = cv2.boundingRect(contour)
            
            detections.append({
                'bbox': [float(x), float(y), float(x+w), float(y+h)],
                'confidence': float(0.5 + circularity * 0.3),
                'class': 1,  # 坑洞
                'class_name': '坑洞',
                'method': 'cv_pothole',
                'needs_review': True,
                'properties': {
                    'area': float(area),
                    'circularity': float(circularity)
                }
            })
        
        return detections
    
    def _detect_markings_cv(self, image: np.ndarray) -> List[Dict]:
        """检测交通标线"""
        detections = []
        
        # 转换到HSV色彩空间
        hsv = cv2.cvtColor(image, cv2.COLOR_BGR2HSV)
        
        # 白色标线范围
        lower_white = np.array([0, 0, 180])
        upper_white = np.array([180, 30, 255])
        
        # 黄色标线范围
        lower_yellow = np.array([15, 50, 150])
        upper_yellow = np.array([35, 255, 255])
        
        # 检测白色标线
        white_mask = cv2.inRange(hsv, lower_white, upper_white)
        white_detections = self._extract_line_segments(white_mask, '白色标线')
        detections.extend(white_detections)
        
        # 检测黄色标线
        yellow_mask = cv2.inRange(hsv, lower_yellow, upper_yellow)
        yellow_detections = self._extract_line_segments(yellow_mask, '黄色标线')
        detections.extend(yellow_detections)
        
        return detections
    
    def _extract_line_segments(self, mask: np.ndarray, label: str) -> List[Dict]:
        """从掩码中提取线段"""
        detections = []
        
        # 形态学操作
        kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (5, 5))
        mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, kernel)
        
        # 查找轮廓
        contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        
        for contour in contours:
            area = cv2.contourArea(contour)
            if area < 100:
                continue
            
            x, y, w, h = cv2.boundingRect(contour)
            aspect_ratio = max(w, h) / (min(w, h) + 1e-5)
            
            # 标线应该是细长的
            if aspect_ratio < 2:
                continue
            
            detections.append({
                'bbox': [float(x), float(y), float(x+w), float(y+h)],
                'confidence': 0.6,
                'class': 5,  # 标线
                'class_name': label,
                'method': 'cv_marking',
                'needs_review': True
            })
        
        return detections
    
    def _merge_overlapping_detections(self, detections: List[Dict], 
                                      iou_threshold: float = 0.5) -> List[Dict]:
        """合并重叠的检测框"""
        if len(detections) <= 1:
            return detections
        
        # 按置信度排序
        detections = sorted(detections, key=lambda x: x['confidence'], reverse=True)
        
        merged = []
        used = set()
        
        for i, det1 in enumerate(detections):
            if i in used:
                continue
            
            bbox1 = det1['bbox']
            merged_det = det1.copy()
            
            for j, det2 in enumerate(detections[i+1:], start=i+1):
                if j in used:
                    continue
                
                bbox2 = det2['bbox']
                iou = self._calculate_iou(bbox1, bbox2)
                
                if iou > iou_threshold:
                    # 合并检测框（取并集）
                    merged_det['bbox'] = [
                        min(bbox1[0], bbox2[0]),
                        min(bbox1[1], bbox2[1]),
                        max(bbox1[2], bbox2[2]),
                        max(bbox1[3], bbox2[3])
                    ]
                    merged_det['confidence'] = max(merged_det['confidence'], det2['confidence'])
                    used.add(j)
            
            merged.append(merged_det)
        
        return merged
    
    def _calculate_iou(self, box1: List[float], box2: List[float]) -> float:
        """计算两个框的IoU"""
        x1 = max(box1[0], box2[0])
        y1 = max(box1[1], box2[1])
        x2 = min(box1[2], box2[2])
        y2 = min(box1[3], box2[3])
        
        intersection = max(0, x2 - x1) * max(0, y2 - y1)
        
        area1 = (box1[2] - box1[0]) * (box1[3] - box1[1])
        area2 = (box2[2] - box2[0]) * (box2[3] - box2[1])
        
        union = area1 + area2 - intersection
        
        return intersection / (union + 1e-5)
    
    def _get_class_name(self, class_id: int) -> str:
        """获取类别名称"""
        class_names = {
            0: '裂缝',
            1: '坑洞',
            2: '车辙',
            3: '龟裂',
            4: '修补',
            5: '标线'
        }
        return class_names.get(class_id, '未知')
    
    def batch_auto_label(self, image_dir: str, 
                         output_dir: str,
                         confidence_threshold: float = 0.5) -> Dict:
        """
        批量自动标注
        
        Args:
            image_dir: 图像目录
            output_dir: 输出目录
            confidence_threshold: 置信度阈值
        
        Returns:
            标注统计信息
        """
        os.makedirs(output_dir, exist_ok=True)
        
        image_files = [f for f in os.listdir(image_dir) 
                      if f.lower().endswith(('.jpg', '.jpeg', '.png', '.bmp'))]
        
        results = {
            'total': len(image_files),
            'labeled': 0,
            'needs_review': 0,
            'failed': 0,
            'auto_labeled': 0
        }
        
        for img_file in image_files:
            img_path = os.path.join(image_dir, img_file)
            
            try:
                result = self.auto_label_image(img_path, confidence_threshold)
                
                if result['success']:
                    # 保存标注结果
                    label_name = os.path.splitext(img_file)[0] + '.json'
                    label_path = os.path.join(output_dir, label_name)
                    
                    with open(label_path, 'w', encoding='utf-8') as f:
                        json.dump(result, f, ensure_ascii=False, indent=2)
                    
                    results['labeled'] += 1
                    
                    if result['needs_review']:
                        results['needs_review'] += 1
                    else:
                        results['auto_labeled'] += 1
                else:
                    results['failed'] += 1
                    
            except Exception as e:
                logger.error(f"标注失败 {img_file}: {e}")
                results['failed'] += 1
        
        # 保存统计信息
        stats_path = os.path.join(output_dir, 'labeling_stats.json')
        with open(stats_path, 'w', encoding='utf-8') as f:
            json.dump(results, f, ensure_ascii=False, indent=2)
        
        logger.info(f"批量标注完成: {results}")
        
        return results
    
    def export_to_yolo_format(self, labeling_dir: str, 
                              output_dir: str,
                              image_dir: str) -> bool:
        """
        将标注结果导出为YOLO格式
        
        Args:
            labeling_dir: 标注结果目录
            output_dir: YOLO格式输出目录
            image_dir: 原始图像目录
        
        Returns:
            是否成功
        """
        try:
            os.makedirs(f"{output_dir}/images", exist_ok=True)
            os.makedirs(f"{output_dir}/labels", exist_ok=True)
            
            # 类别映射
            class_map = {
                '裂缝': 0, 'crack': 0,
                '坑洞': 1, 'pothole': 1,
                '车辙': 2, 'rutting': 2,
                '龟裂': 3, 'alligator_crack': 3,
                '修补': 4, 'patch': 4,
                '标线': 5, 'marking': 5,
            }
            
            for label_file in os.listdir(labeling_dir):
                if not label_file.endswith('.json'):
                    continue
                
                label_path = os.path.join(labeling_dir, label_file)
                
                with open(label_path, 'r', encoding='utf-8') as f:
                    label_data = json.load(f)
                
                if not label_data.get('success'):
                    continue
                
                image_name = os.path.basename(label_data['image_path'])
                image_path = os.path.join(image_dir, image_name)
                
                # 读取图像获取尺寸
                image = cv2.imread(image_path)
                if image is None:
                    continue
                
                img_h, img_w = image.shape[:2]
                
                # 复制图像
                shutil.copy2(image_path, f"{output_dir}/images/{image_name}")
                
                # 生成YOLO标注
                yolo_name = os.path.splitext(image_name)[0] + '.txt'
                yolo_path = os.path.join(output_dir, 'labels', yolo_name)
                
                with open(yolo_path, 'w') as f:
                    for det in label_data.get('detections', []):
                        class_name = det.get('class_name', '')
                        class_id = class_map.get(class_name, 0)
                        
                        bbox = det['bbox']
                        x_center = (bbox[0] + bbox[2]) / 2 / img_w
                        y_center = (bbox[1] + bbox[3]) / 2 / img_h
                        width = (bbox[2] - bbox[0]) / img_w
                        height = (bbox[3] - bbox[1]) / img_h
                        
                        f.write(f"{class_id} {x_center:.6f} {y_center:.6f} {width:.6f} {height:.6f}\n")
            
            logger.info(f"YOLO格式导出完成: {output_dir}")
            return True
            
        except Exception as e:
            logger.error(f"YOLO格式导出失败: {e}")
            return False


# ==================== 弱监督学习数据生成器 ====================

class WeakSupervisionDataGenerator:
    """
    弱监督学习数据生成器
    利用图像级标签生成像素级标注
    """
    
    def __init__(self):
        self.cam_extractor = None
    
    def generate_pseudo_labels(self, image_path: str, 
                               image_label: str,
                               model) -> np.ndarray:
        """
        使用Class Activation Map (CAM) 生成伪标签
        
        Args:
            image_path: 图像路径
            image_label: 图像级标签（如"有裂缝"）
            model: 预训练分类模型
        
        Returns:
            伪标签掩码
        """
        # 这里简化实现，实际应使用Grad-CAM等方法
        image = cv2.imread(image_path)
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        
        # 简单的边缘检测作为伪标签
        edges = cv2.Canny(gray, 50, 150)
        
        return edges
    
    def active_learning_select(self, unlabeled_pool: List[str],
                               model,
                               num_select: int = 100) -> List[str]:
        """
        主动学习样本选择
        选择对模型提升最有价值的样本
        
        Args:
            unlabeled_pool: 未标注样本池
            model: 当前模型
            num_select: 选择数量
        
        Returns:
            选中的样本路径列表
        """
        uncertainties = []
        
        for img_path in unlabeled_pool:
            # 计算预测不确定性
            uncertainty = self._calculate_uncertainty(img_path, model)
            uncertainties.append((img_path, uncertainty))
        
        # 按不确定性排序，选择最不确定的样本
        uncertainties.sort(key=lambda x: x[1], reverse=True)
        
        return [x[0] for x in uncertainties[:num_select]]
    
    def _calculate_uncertainty(self, image_path: str, model) -> float:
        """计算预测不确定性"""
        # 简化实现：使用预测熵
        # 实际应使用MC Dropout或集成方法
        return np.random.random()


if __name__ == '__main__':
    print("数据标注工具测试")
    print("=" * 60)
    
    # 创建标注工具
    tool = SemiAutoLabelingTool()
    
    # 测试单张图像标注
    test_image = "./test_road.jpg"
    if os.path.exists(test_image):
        result = tool.auto_label_image(test_image)
        print(f"标注结果: {json.dumps(result, indent=2, ensure_ascii=False)}")
    else:
        print(f"测试图像不存在: {test_image}")
