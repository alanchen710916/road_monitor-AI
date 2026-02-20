"""
数据格式转换器
将各种企业数据格式转换为模型训练所需的标准格式
支持：COCO、YOLO、VOC、CrackForest等格式互转
"""

import json
import os
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Dict, List, Tuple, Optional
import shutil
from datetime import datetime


class DataFormatConverter:
    """数据格式转换器"""
    
    def __init__(self, output_dir: str):
        self.output_dir = Path(output_dir)
        self.output_dir.mkdir(parents=True, exist_ok=True)
        
        # 病害类别映射（支持自定义）
        self.category_map = {
            'crack': 0,
            'pothole': 1,
            'rutting': 2,
            'patch': 3,
            'shoving': 4,
            'bleeding': 5,
            'segregation': 6,
            'loose': 7,
            'settlement': 8,
            'edge_crack': 9,
            'transverse_crack': 10,
            'longitudinal_crack': 11,
            'alligator_crack': 12,
            'blocking': 13,
            'peeling': 14,
            '坑槽': 1,
            '裂缝': 0,
            '车辙': 2,
            '修补': 3,
            '拥包': 4,
            '泛油': 5,
            '离析': 6,
            '松散': 7,
            '沉降': 8,
            '边坡裂缝': 9,
            '横向裂缝': 10,
            '纵向裂缝': 11,
            '龟裂': 12,
            '板块破碎': 13,
            '剥落': 14
        }
    
    def enterprise_to_yolo(
        self,
        data_source: str,
        image_col: str = 'image_path',
        label_col: str = 'label_data',
        bbox_col: str = 'bbox',
        output_name: str = 'enterprise_yolo'
    ) -> str:
        """
        将企业数据库数据转换为YOLO格式
        
        Args:
            data_source: 数据源路径（CSV/JSON/数据库）
            image_col: 图片路径列名
            label_col: 标签数据列名
            bbox_col: 边界框列名
            output_name: 输出数据集名称
        
        Returns:
            输出目录路径
        """
        output_path = self.output_dir / output_name
        output_path.mkdir(parents=True, exist_ok=True)
        
        # 创建YOLO目录结构
        (output_path / 'images' / 'train').mkdir(parents=True, exist_ok=True)
        (output_path / 'images' / 'val').mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / 'train').mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / 'val').mkdir(parents=True, exist_ok=True)
        
        # 读取数据
        data = self._load_data(data_source)
        
        # 转换数据
        train_ratio = 0.8
        train_size = int(len(data) * train_ratio)
        
        for idx, item in enumerate(data):
            split = 'train' if idx < train_size else 'val'
            
            # 复制图片
            img_src = Path(item[image_col])
            img_dst = output_path / 'images' / split / img_src.name
            if img_src.exists():
                shutil.copy(img_src, img_dst)
            
            # 生成YOLO标签
            label_path = output_path / 'labels' / split / f"{img_src.stem}.txt"
            self._write_yolo_label(label_path, item, img_src)
        
        # 创建data.yaml
        self._create_yolo_yaml(output_path)
        
        return str(output_path)
    
    def crackforest_to_yolo(
        self,
        crackforest_dir: str,
        output_name: str = 'crackforest_yolo'
    ) -> str:
        """
        将CrackForest数据集转换为YOLO格式
        
        Args:
            crackforest_dir: CrackForest数据集目录
            output_name: 输出名称
        
        Returns:
            输出目录路径
        """
        cf_path = Path(crackforest_dir)
        output_path = self.output_dir / output_name
        output_path.mkdir(parents=True, exist_ok=True)
        
        # 创建YOLO目录结构
        (output_path / 'images' / 'train').mkdir(parents=True, exist_ok=True)
        (output_path / 'images' / 'val').mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / 'train').mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / 'val').mkdir(parents=True, exist_ok=True)
        
        # 读取CrackForest数据
        image_dir = cf_path / 'Images'
        mask_dir = cf_path / 'Masks'
        
        if not image_dir.exists() or not mask_dir.exists():
            raise ValueError(f"CrackForest目录结构不正确: {crackforest_dir}")
        
        image_files = sorted(list(image_dir.glob('*.jpg')) + list(image_dir.glob('*.png')))
        
        # 划分训练集和验证集
        train_ratio = 0.8
        train_size = int(len(image_files) * train_ratio)
        
        for idx, img_file in enumerate(image_files):
            split = 'train' if idx < train_size else 'val'
            
            # 复制图片
            img_dst = output_path / 'images' / split / img_file.name
            shutil.copy(img_file, img_dst)
            
            # 转换mask为YOLO格式
            mask_file = mask_dir / f"{img_file.stem}.png"
            if mask_file.exists():
                label_path = output_path / 'labels' / split / f"{img_file.stem}.txt"
                self._mask_to_yolo(mask_file, label_path, img_file)
        
        # 创建data.yaml
        self._create_yolo_yaml(output_path, num_classes=1, names=['crack'])
        
        return str(output_path)
    
    def coco_to_yolo(self, coco_json: str, images_dir: str, output_name: str = 'coco_yolo') -> str:
        """
        将COCO格式转换为YOLO格式
        
        Args:
            coco_json: COCO标注文件路径
            images_dir: 图片目录
            output_name: 输出名称
        
        Returns:
            输出目录路径
        """
        with open(coco_json, 'r', encoding='utf-8') as f:
            coco_data = json.load(f)
        
        output_path = self.output_dir / output_name
        output_path.mkdir(parents=True, exist_ok=True)
        
        # 创建YOLO目录结构
        (output_path / 'images' / 'train').mkdir(parents=True, exist_ok=True)
        (output_path / 'images' / 'val').mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / 'train').mkdir(parents=True, exist_ok=True)
        (output_path / 'labels' / 'val').mkdir(parents=True, exist_ok=True)
        
        # 构建类别映射
        categories = {cat['id']: idx for idx, cat in enumerate(coco_data['categories'])}
        
        # 按图片组织标注
        image_annotations = {}
        for ann in coco_data['annotations']:
            img_id = ann['image_id']
            if img_id not in image_annotations:
                image_annotations[img_id] = []
            image_annotations[img_id].append(ann)
        
        # 处理每张图片
        images_dir = Path(images_dir)
        train_ratio = 0.8
        image_list = coco_data['images']
        train_size = int(len(image_list) * train_ratio)
        
        for idx, img_info in enumerate(image_list):
            split = 'train' if idx < train_size else 'val'
            
            img_file = images_dir / img_info['file_name']
            if img_file.exists():
                # 复制图片
                img_dst = output_path / 'images' / split / img_file.name
                shutil.copy(img_file, img_dst)
                
                # 生成YOLO标签
                img_id = img_info['id']
                if img_id in image_annotations:
                    label_path = output_path / 'labels' / split / f"{img_file.stem}.txt"
                    self._coco_annotations_to_yolo(
                        label_path,
                        image_annotations[img_id],
                        img_info['width'],
                        img_info['height'],
                        categories
                    )
        
        # 创建data.yaml
        class_names = [cat['name'] for cat in sorted(coco_data['categories'], key=lambda x: categories[x['id']])]
        self._create_yolo_yaml(output_path, num_classes=len(class_names), names=class_names)
        
        return str(output_path)
    
    def yolo_to_coco(self, yolo_dir: str, output_json: str) -> str:
        """
        将YOLO格式转换为COCO格式
        
        Args:
            yolo_dir: YOLO数据集目录
            output_json: 输出COCO文件路径
        
        Returns:
            输出文件路径
        """
        yolo_path = Path(yolo_dir)
        
        # 读取data.yaml获取类别信息
        yaml_file = yolo_path / 'data.yaml'
        categories = self._parse_yolo_yaml(yaml_file)
        
        coco_data = {
            'info': {
                'description': 'Converted from YOLO format',
                'version': '1.0',
                'year': datetime.now().year,
                'contributor': 'DataFormatConverter',
                'date_created': datetime.now().isoformat()
            },
            'licenses': [{'id': 1, 'name': 'Unknown', 'url': ''}],
            'images': [],
            'annotations': [],
            'categories': [{'id': i, 'name': name, 'supercategory': 'disease'} 
                          for i, name in enumerate(categories)]
        }
        
        annotation_id = 1
        image_id = 1
        
        for split in ['train', 'val']:
            image_dir = yolo_path / 'images' / split
            label_dir = yolo_path / 'labels' / split
            
            if not image_dir.exists():
                continue
            
            for img_file in image_dir.glob('*.*'):
                if img_file.suffix.lower() not in ['.jpg', '.jpeg', '.png', '.bmp']:
                    continue
                
                # 获取图片尺寸
                from PIL import Image
                with Image.open(img_file) as img:
                    width, height = img.size
                
                # 添加图片信息
                coco_data['images'].append({
                    'id': image_id,
                    'file_name': img_file.name,
                    'width': width,
                    'height': height,
                    'license': 1
                })
                
                # 读取YOLO标注
                label_file = label_dir / f"{img_file.stem}.txt"
                if label_file.exists():
                    with open(label_file, 'r') as f:
                        for line in f:
                            parts = line.strip().split()
                            if len(parts) >= 5:
                                class_id = int(parts[0])
                                x_center = float(parts[1]) * width
                                y_center = float(parts[2]) * height
                                w = float(parts[3]) * width
                                h = float(parts[4]) * height
                                
                                x = x_center - w / 2
                                y = y_center - h / 2
                                
                                coco_data['annotations'].append({
                                    'id': annotation_id,
                                    'image_id': image_id,
                                    'category_id': class_id,
                                    'bbox': [x, y, w, h],
                                    'area': w * h,
                                    'iscrowd': 0
                                })
                                annotation_id += 1
                
                image_id += 1
        
        # 保存COCO文件
        with open(output_json, 'w', encoding='utf-8') as f:
            json.dump(coco_data, f, indent=2, ensure_ascii=False)
        
        return output_json
    
    def _load_data(self, data_source: str) -> List[Dict]:
        """加载数据"""
        source_path = Path(data_source)
        
        if source_path.suffix == '.json':
            with open(data_source, 'r', encoding='utf-8') as f:
                return json.load(f)
        elif source_path.suffix == '.csv':
            import pandas as pd
            return pd.read_csv(data_source).to_dict('records')
        else:
            raise ValueError(f"不支持的数据格式: {source_path.suffix}")
    
    def _write_yolo_label(self, label_path: Path, item: Dict, img_file: Path):
        """写入YOLO格式标签"""
        from PIL import Image
        
        # 获取图片尺寸
        with Image.open(img_file) as img:
            img_width, img_height = img.size
        
        labels = []
        
        # 处理边界框
        if 'bbox' in item:
            bbox = item['bbox']
            class_name = item.get('class', 'crack')
            class_id = self.category_map.get(class_name, 0)
            
            # 转换为YOLO格式（归一化中心坐标和宽高）
            x_center = (bbox[0] + bbox[2]) / 2 / img_width
            y_center = (bbox[1] + bbox[3]) / 2 / img_height
            width = (bbox[2] - bbox[0]) / img_width
            height = (bbox[3] - bbox[1]) / img_height
            
            labels.append(f"{class_id} {x_center:.6f} {y_center:.6f} {width:.6f} {height:.6f}")
        
        # 写入文件
        with open(label_path, 'w') as f:
            f.write('\n'.join(labels))
    
    def _mask_to_yolo(self, mask_file: Path, label_path: Path, img_file: Path):
        """将分割mask转换为YOLO格式"""
        import cv2
        import numpy as np
        from PIL import Image
        
        # 读取mask
        mask = cv2.imread(str(mask_file), cv2.IMREAD_GRAYSCALE)
        
        # 获取图片尺寸
        with Image.open(img_file) as img:
            img_width, img_height = img.size
        
        # 查找轮廓
        contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        
        labels = []
        for contour in contours:
            if len(contour) >= 3:  # 至少需要3个点
                # 获取边界框
                x, y, w, h = cv2.boundingRect(contour)
                
                # 转换为YOLO格式
                x_center = (x + w / 2) / img_width
                y_center = (y + h / 2) / img_height
                width = w / img_width
                height = h / img_height
                
                labels.append(f"0 {x_center:.6f} {y_center:.6f} {width:.6f} {height:.6f}")
        
        # 写入文件
        with open(label_path, 'w') as f:
            f.write('\n'.join(labels))
    
    def _coco_annotations_to_yolo(
        self,
        label_path: Path,
        annotations: List[Dict],
        img_width: int,
        img_height: int,
        categories: Dict
    ):
        """将COCO标注转换为YOLO格式"""
        labels = []
        
        for ann in annotations:
            bbox = ann['bbox']
            class_id = categories.get(ann['category_id'], 0)
            
            # COCO格式: [x, y, width, height]
            x = bbox[0]
            y = bbox[1]
            w = bbox[2]
            h = bbox[3]
            
            # 转换为YOLO格式
            x_center = (x + w / 2) / img_width
            y_center = (y + h / 2) / img_height
            width = w / img_width
            height = h / img_height
            
            labels.append(f"{class_id} {x_center:.6f} {y_center:.6f} {width:.6f} {height:.6f}")
        
        # 写入文件
        with open(label_path, 'w') as f:
            f.write('\n'.join(labels))
    
    def _create_yolo_yaml(self, output_path: Path, num_classes: int = 15, names: List[str] = None):
        """创建YOLO的data.yaml文件"""
        if names is None:
            names = [
                'crack', 'pothole', 'rutting', 'patch', 'shoving',
                'bleeding', 'segregation', 'loose', 'settlement',
                'edge_crack', 'transverse_crack', 'longitudinal_crack',
                'alligator_crack', 'blocking', 'peeling'
            ]
        
        yaml_content = f"""# YOLO数据集配置
path: {output_path.absolute()}  # 数据集根目录
train: images/train  # 训练集
val: images/val  # 验证集

# 类别数量
nc: {num_classes}

# 类别名称
names: {names}
"""
        
        with open(output_path / 'data.yaml', 'w', encoding='utf-8') as f:
            f.write(yaml_content)
    
    def _parse_yolo_yaml(self, yaml_file: Path) -> List[str]:
        """解析YOLO的data.yaml文件"""
        import yaml
        
        with open(yaml_file, 'r', encoding='utf-8') as f:
            data = yaml.safe_load(f)
        
        return data.get('names', [])


class EnterpriseDataAdapter:
    """企业数据适配器 - 处理各种企业数据格式"""
    
    # 支持的数据库字段映射模板
    FIELD_TEMPLATES = {
        'standard': {
            'image_path': ['image_path', 'img_path', '图片路径', '照片路径', 'image_url'],
            'disease_type': ['disease_type', '病害类型', 'type', '类别', 'disease_name'],
            'severity': ['severity', '严重等级', 'severity_level', '等级'],
            'location': ['location', '位置', 'address', '路段'],
            'gps_lat': ['gps_lat', 'latitude', '纬度', 'lat'],
            'gps_lon': ['gps_lon', 'longitude', '经度', 'lon', 'lng'],
            'detect_time': ['detect_time', '检测时间', 'time', 'date', 'timestamp'],
            'bbox': ['bbox', 'bounding_box', '边界框', 'box'],
            'mask': ['mask', '分割掩码', 'segmentation'],
            'repair_status': ['repair_status', '修复状态', 'status', '处理状态'],
            'repair_method': ['repair_method', '修复方法', '处理方案']
        }
    }
    
    def __init__(self):
        self.field_mapping = {}
    
    def auto_detect_fields(self, sample_data: Dict) -> Dict:
        """
        自动检测数据字段映射
        
        Args:
            sample_data: 样本数据字典
        
        Returns:
            字段映射关系
        """
        detected_mapping = {}
        
        for standard_field, possible_names in self.FIELD_TEMPLATES['standard'].items():
            for field_name in sample_data.keys():
                if field_name.lower() in [n.lower() for n in possible_names]:
                    detected_mapping[standard_field] = field_name
                    break
        
        self.field_mapping = detected_mapping
        return detected_mapping
    
    def adapt_record(self, record: Dict) -> Dict:
        """
        将企业数据记录转换为标准格式
        
        Args:
            record: 原始数据记录
        
        Returns:
            标准格式数据
        """
        adapted = {}
        
        for standard_field, original_field in self.field_mapping.items():
            if original_field in record:
                value = record[original_field]
                
                # 特殊字段处理
                if standard_field == 'bbox' and isinstance(value, str):
                    # 解析边界框字符串
                    value = self._parse_bbox(value)
                elif standard_field in ['gps_lat', 'gps_lon']:
                    value = float(value) if value else None
                elif standard_field == 'severity':
                    value = self._normalize_severity(value)
                
                adapted[standard_field] = value
        
        return adapted
    
    def _parse_bbox(self, bbox_str: str) -> List[float]:
        """解析边界框字符串"""
        # 支持多种格式: "[x1,y1,x2,y2]", "x1,y1,x2,y2", JSON等
        import re
        
        # 提取数字
        numbers = re.findall(r'-?\d+\.?\d*', bbox_str)
        return [float(n) for n in numbers[:4]] if len(numbers) >= 4 else []
    
    def _normalize_severity(self, severity: any) -> int:
        """标准化严重等级"""
        if isinstance(severity, int):
            return max(1, min(5, severity))
        elif isinstance(severity, str):
            severity_map = {
                '轻微': 1, 'light': 1, 'low': 1,
                '轻度': 2,
                '中等': 3, 'medium': 3, 'moderate': 3,
                '严重': 4, 'severe': 4, 'high': 4,
                '极严重': 5, 'critical': 5, 'extreme': 5
            }
            return severity_map.get(severity.lower(), 3)
        return 3


# 使用示例
if __name__ == '__main__':
    # 创建转换器
    converter = DataFormatConverter(output_dir='./converted_datasets')
    
    # 示例1: 转换CrackForest数据集
    # output = converter.crackforest_to_yolo('./CrackForest', 'crackforest_yolo')
    # print(f"CrackForest数据集已转换到: {output}")
    
    # 示例2: 转换COCO格式
    # output = converter.coco_to_yolo('./annotations.json', './images', 'coco_yolo')
    # print(f"COCO数据集已转换到: {output}")
    
    # 示例3: 使用企业数据适配器
    adapter = EnterpriseDataAdapter()
    
    sample = {
        '图片路径': '/data/image001.jpg',
        '病害类型': '坑槽',
        '严重等级': '严重',
        '纬度': 31.2304,
        '经度': 121.4737,
        '边界框': '[100, 200, 300, 400]'
    }
    
    mapping = adapter.auto_detect_fields(sample)
    print(f"检测到字段映射: {mapping}")
    
    adapted = adapter.adapt_record(sample)
    print(f"适配后的数据: {adapted}")
