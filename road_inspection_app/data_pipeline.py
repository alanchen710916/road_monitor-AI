#!/usr/bin/env python3
"""
道路养护智能巡检APP - 企业数据接入管道
整合所有数据处理组件，提供一站式数据接入方案
"""

import os
import sys
import json
import argparse
from pathlib import Path
from typing import Dict, List, Optional
from datetime import datetime
import logging

# 配置日志
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


class DataPipeline:
    """数据接入管道主类"""
    
    def __init__(self, config_path: str = None):
        """
        初始化数据管道
        
        Args:
            config_path: 配置文件路径
        """
        self.config = self._load_config(config_path)
        self.output_dir = Path(self.config.get('output_dir', './pipeline_output'))
        self.output_dir.mkdir(parents=True, exist_ok=True)
        
        # 初始化各组件
        self.connector = None
        self.converter = None
        self.labeling_tool = None
        self.media_processor = None
        
        logger.info("数据管道初始化完成")
    
    def _load_config(self, config_path: str) -> Dict:
        """加载配置文件"""
        default_config = {
            'output_dir': './pipeline_output',
            'database': {
                'enabled': False,
                'type': 'mysql',
                'host': 'localhost',
                'port': 3306,
                'database': 'road_inspection',
                'username': '',
                'password': ''
            },
            'labeling': {
                'enabled': True,
                'model_path': './models/yolov8n-seg.pt',
                'confidence_threshold': 0.5,
                'auto_label_unlabeled': True
            },
            'media': {
                'enabled': True,
                'process_audio': True,
                'process_video': True,
                'frame_interval': 30
            },
            'training': {
                'enabled': False,
                'model_size': 'm',
                'epochs': 100,
                'batch_size': 16,
                'img_size': 640
            }
        }
        
        if config_path and os.path.exists(config_path):
            with open(config_path, 'r', encoding='utf-8') as f:
                user_config = json.load(f)
                default_config.update(user_config)
        
        return default_config
    
    def run_full_pipeline(self, input_source: str, source_type: str = 'auto'):
        """
        运行完整数据接入管道
        
        Args:
            input_source: 输入数据源（文件路径/目录/数据库配置）
            source_type: 数据源类型 (auto/db/file/dir)
        
        Returns:
            处理结果汇总
        """
        logger.info("=" * 60)
        logger.info("开始运行数据接入管道")
        logger.info("=" * 60)
        
        results = {
            'start_time': datetime.now().isoformat(),
            'input_source': input_source,
            'source_type': source_type,
            'steps': []
        }
        
        try:
            # 步骤1: 数据提取
            logger.info("\n[步骤1/5] 数据提取...")
            raw_data_dir = self._extract_data(input_source, source_type)
            results['steps'].append({
                'name': '数据提取',
                'status': 'success',
                'output_dir': str(raw_data_dir)
            })
            
            # 步骤2: 多媒体处理
            if self.config['media']['enabled']:
                logger.info("\n[步骤2/5] 多媒体数据处理...")
                media_results = self._process_media(raw_data_dir)
                results['steps'].append({
                    'name': '多媒体处理',
                    'status': 'success',
                    'results': media_results
                })
            
            # 步骤3: 自动标注
            if self.config['labeling']['enabled']:
                logger.info("\n[步骤3/5] 自动标注...")
                labeled_dir = self._auto_label(raw_data_dir)
                results['steps'].append({
                    'name': '自动标注',
                    'status': 'success',
                    'output_dir': str(labeled_dir)
                })
            
            # 步骤4: 格式转换
            logger.info("\n[步骤4/5] 格式转换...")
            converted_dir = self._convert_format(raw_data_dir)
            results['steps'].append({
                'name': '格式转换',
                'status': 'success',
                'output_dir': str(converted_dir)
            })
            
            # 步骤5: 数据集准备
            logger.info("\n[步骤5/5] 数据集准备...")
            dataset_info = self._prepare_dataset(converted_dir)
            results['steps'].append({
                'name': '数据集准备',
                'status': 'success',
                'dataset_info': dataset_info
            })
            
            results['status'] = 'success'
            logger.info("\n" + "=" * 60)
            logger.info("数据接入管道运行完成！")
            logger.info("=" * 60)
            
        except Exception as e:
            logger.error(f"管道运行失败: {e}")
            results['status'] = 'failed'
            results['error'] = str(e)
        
        results['end_time'] = datetime.now().isoformat()
        
        # 保存结果报告
        self._save_report(results)
        
        return results
    
    def _extract_data(self, source: str, source_type: str) -> Path:
        """提取数据"""
        output_dir = self.output_dir / '01_raw_data'
        output_dir.mkdir(parents=True, exist_ok=True)
        
        if source_type == 'auto':
            # 自动检测源类型
            if os.path.isfile(source):
                if source.endswith('.json') or source.endswith('.csv'):
                    source_type = 'file'
                else:
                    source_type = 'file'
            elif os.path.isdir(source):
                source_type = 'dir'
            else:
                raise ValueError(f"无法识别数据源类型: {source}")
        
        if source_type == 'db':
            # 从数据库提取
            from backend.data_connector.enterprise_db_connector import EnterpriseDBConnector
            
            db_config = self.config['database']
            self.connector = EnterpriseDBConnector(db_config)
            self.connector.connect()
            
            query = f"""
                SELECT * FROM disease_records 
                WHERE image_path IS NOT NULL
                ORDER BY detect_time DESC
            """
            
            self.connector.sync_to_training_format(query, str(output_dir))
            
        elif source_type == 'file':
            # 复制文件到工作目录
            import shutil
            dst = output_dir / Path(source).name
            shutil.copy(source, dst)
            
        elif source_type == 'dir':
            # 复制目录内容
            import shutil
            for item in Path(source).iterdir():
                if item.is_file():
                    shutil.copy(item, output_dir / item.name)
                elif item.is_dir():
                    shutil.copytree(item, output_dir / item.name, dirs_exist_ok=True)
        
        logger.info(f"数据已提取到: {output_dir}")
        return output_dir
    
    def _process_media(self, data_dir: Path) -> Dict:
        """处理多媒体数据"""
        from backend.data_labeling.media_processor import MediaBatchProcessor
        
        self.media_processor = MediaBatchProcessor(
            output_dir=str(self.output_dir / '02_media_processed')
        )
        
        results = self.media_processor.process_directory(
            input_dir=str(data_dir),
            process_audio=self.config['media']['process_audio'],
            process_video=self.config['media']['process_video']
        )
        
        logger.info(f"多媒体处理完成: {results['summary']['processed_files']} 个文件")
        return results
    
    def _auto_label(self, data_dir: Path) -> Path:
        """自动标注"""
        from backend.data_labeling.labeling_tool import SemiAutoLabelingTool
        
        output_dir = self.output_dir / '03_auto_labeled'
        output_dir.mkdir(parents=True, exist_ok=True)
        
        self.labeling_tool = SemiAutoLabelingTool(
            model_path=self.config['labeling']['model_path']
        )
        
        # 查找未标注的图片
        image_dir = data_dir / 'images'
        if not image_dir.exists():
            image_dir = data_dir
        
        results = self.labeling_tool.batch_label_directory(
            input_dir=str(image_dir),
            output_dir=str(output_dir),
            confidence_threshold=self.config['labeling']['confidence_threshold']
        )
        
        logger.info(f"自动标注完成: {len(results)} 张图片")
        return output_dir
    
    def _convert_format(self, data_dir: Path) -> Path:
        """格式转换"""
        from backend.data_connector.data_format_converter import DataFormatConverter
        
        output_dir = self.output_dir / '04_converted'
        output_dir.mkdir(parents=True, exist_ok=True)
        
        self.converter = DataFormatConverter(output_dir=str(output_dir))
        
        # 检测输入格式并转换
        json_files = list(data_dir.glob('*.json'))
        csv_files = list(data_dir.glob('*.csv'))
        
        if json_files:
            # 假设是COCO格式
            for json_file in json_files:
                images_dir = data_dir / 'images'
                if images_dir.exists():
                    self.converter.coco_to_yolo(
                        coco_json=str(json_file),
                        images_dir=str(images_dir),
                        output_name=json_file.stem
                    )
        elif csv_files:
            # 企业CSV格式
            for csv_file in csv_files:
                self.converter.enterprise_to_yolo(
                    data_source=str(csv_file),
                    output_name=csv_file.stem
                )
        
        logger.info(f"格式转换完成: {output_dir}")
        return output_dir
    
    def _prepare_dataset(self, converted_dir: Path) -> Dict:
        """准备训练数据集"""
        # 查找转换后的数据集
        datasets = [d for d in converted_dir.iterdir() if d.is_dir()]
        
        if not datasets:
            raise ValueError("未找到转换后的数据集")
        
        dataset_dir = datasets[0]
        
        # 统计数据集信息
        train_images = list((dataset_dir / 'images' / 'train').glob('*')) if (dataset_dir / 'images' / 'train').exists() else []
        val_images = list((dataset_dir / 'images' / 'val').glob('*')) if (dataset_dir / 'images' / 'val').exists() else []
        
        info = {
            'dataset_dir': str(dataset_dir),
            'data_yaml': str(dataset_dir / 'data.yaml'),
            'train_images': len(train_images),
            'val_images': len(val_images),
            'total_images': len(train_images) + len(val_images)
        }
        
        logger.info(f"数据集准备完成: {info['total_images']} 张图片")
        return info
    
    def _save_report(self, results: Dict):
        """保存处理报告"""
        report_path = self.output_dir / 'pipeline_report.json'
        with open(report_path, 'w', encoding='utf-8') as f:
            json.dump(results, f, indent=2, ensure_ascii=False)
        
        logger.info(f"处理报告已保存: {report_path}")
    
    def start_labeling_ui(self, data_dir: str = None):
        """
        启动标注审核界面
        
        Args:
            data_dir: 标注数据目录，默认使用管道输出
        """
        if data_dir is None:
            data_dir = self.output_dir / '03_auto_labeled'
        
        import http.server
        import socketserver
        import webbrowser
        
        ui_dir = Path(__file__).parent / 'web_labeling_tool'
        
        if not ui_dir.exists():
            logger.error(f"标注界面目录不存在: {ui_dir}")
            return
        
        port = 8080
        
        class Handler(http.server.SimpleHTTPRequestHandler):
            def __init__(self, *args, **kwargs):
                super().__init__(*args, directory=str(ui_dir), **kwargs)
        
        with socketserver.TCPServer(("", port), Handler) as httpd:
            url = f"http://localhost:{port}"
            logger.info(f"标注界面已启动: {url}")
            webbrowser.open(url)
            
            try:
                httpd.serve_forever()
            except KeyboardInterrupt:
                logger.info("标注界面已关闭")
    
    def train_model(self, dataset_dir: str = None):
        """
        训练模型
        
        Args:
            dataset_dir: 数据集目录，默认使用管道输出
        """
        if dataset_dir is None:
            dataset_dir = self.output_dir / '04_converted'
            # 查找子目录
            subdirs = [d for d in dataset_dir.iterdir() if d.is_dir()]
            if subdirs:
                dataset_dir = subdirs[0]
        
        data_yaml = Path(dataset_dir) / 'data.yaml'
        
        if not data_yaml.exists():
            logger.error(f"数据集配置文件不存在: {data_yaml}")
            return
        
        from ai_model.training.train_yolov8 import train_model
        
        logger.info("开始训练模型...")
        results = train_model(
            data_yaml=str(data_yaml),
            model_size=self.config['training']['model_size'],
            epochs=self.config['training']['epochs'],
            batch_size=self.config['training']['batch_size'],
            img_size=self.config['training']['img_size']
        )
        
        logger.info(f"模型训练完成: {results}")
        return results


def main():
    """命令行入口"""
    parser = argparse.ArgumentParser(
        description='道路养护智能巡检APP - 企业数据接入管道'
    )
    
    parser.add_argument(
        'source',
        help='数据源（文件/目录路径或数据库配置）'
    )
    
    parser.add_argument(
        '--type', '-t',
        choices=['auto', 'db', 'file', 'dir'],
        default='auto',
        help='数据源类型 (默认: auto)'
    )
    
    parser.add_argument(
        '--config', '-c',
        help='配置文件路径'
    )
    
    parser.add_argument(
        '--output', '-o',
        default='./pipeline_output',
        help='输出目录 (默认: ./pipeline_output)'
    )
    
    parser.add_argument(
        '--label-ui',
        action='store_true',
        help='启动标注审核界面'
    )
    
    parser.add_argument(
        '--train',
        action='store_true',
        help='处理完成后训练模型'
    )
    
    args = parser.parse_args()
    
    # 创建管道实例
    pipeline = DataPipeline(config_path=args.config)
    pipeline.config['output_dir'] = args.output
    
    if args.label_ui:
        # 仅启动标注界面
        pipeline.start_labeling_ui()
    else:
        # 运行完整管道
        results = pipeline.run_full_pipeline(
            input_source=args.source,
            source_type=args.type
        )
        
        # 如果需要训练
        if args.train and results['status'] == 'success':
            pipeline.train_model()
        
        # 提示启动标注界面
        print("\n" + "=" * 60)
        print("数据处理完成！")
        print("=" * 60)
        print(f"输出目录: {args.output}")
        print("\n建议下一步操作:")
        print("1. 运行标注审核界面进行人工校验:")
        print(f"   python data_pipeline.py --label-ui")
        print("2. 审核完成后训练模型:")
        print(f"   python data_pipeline.py {args.source} --train")
        print("=" * 60)


if __name__ == '__main__':
    main()
