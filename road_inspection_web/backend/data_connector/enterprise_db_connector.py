#!/usr/bin/env python3
"""
企业数据库连接器
支持多种数据库类型：MySQL、Oracle、SQL Server、PostgreSQL
"""

import os
import sys
import json
import logging
from datetime import datetime
from typing import List, Dict, Optional
from pathlib import Path

import pandas as pd
import pymysql
import sqlalchemy
from sqlalchemy import create_engine, text

# 配置日志
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


class EnterpriseDBConnector:
    """
    企业数据库连接器
    支持从企业现有数据库读取道路病害数据
    """
    
    def __init__(self, db_config: Dict):
        """
        初始化数据库连接
        
        Args:
            db_config: 数据库配置
                {
                    'type': 'mysql',  # mysql, oracle, postgresql, mssql
                    'host': 'localhost',
                    'port': 3306,
                    'database': 'road_db',
                    'username': 'user',
                    'password': 'pass',
                    'charset': 'utf8mb4'
                }
        """
        self.db_config = db_config
        self.engine = None
        self.connection = None
        
    def connect(self):
        """建立数据库连接"""
        try:
            db_type = self.db_config.get('type', 'mysql')
            host = self.db_config['host']
            port = self.db_config['port']
            database = self.db_config['database']
            username = self.db_config['username']
            password = self.db_config['password']
            
            # 构建连接字符串
            if db_type == 'mysql':
                connection_string = f"mysql+pymysql://{username}:{password}@{host}:{port}/{database}?charset=utf8mb4"
            elif db_type == 'oracle':
                connection_string = f"oracle+cx_oracle://{username}:{password}@{host}:{port}/{database}"
            elif db_type == 'postgresql':
                connection_string = f"postgresql+psycopg2://{username}:{password}@{host}:{port}/{database}"
            elif db_type == 'mssql':
                connection_string = f"mssql+pyodbc://{username}:{password}@{host}:{port}/{database}?driver=ODBC+Driver+17+for+SQL+Server"
            else:
                raise ValueError(f"不支持的数据库类型: {db_type}")
            
            self.engine = create_engine(connection_string, pool_pre_ping=True)
            self.connection = self.engine.connect()
            
            logger.info(f"成功连接到 {db_type} 数据库: {host}:{port}/{database}")
            return True
            
        except Exception as e:
            logger.error(f"数据库连接失败: {e}")
            return False
    
    def disconnect(self):
        """断开数据库连接"""
        if self.connection:
            self.connection.close()
        if self.engine:
            self.engine.dispose()
        logger.info("数据库连接已关闭")
    
    def get_table_schema(self, table_name: str) -> Dict:
        """
        获取表结构信息
        
        Args:
            table_name: 表名
        
        Returns:
            表结构信息
        """
        try:
            query = f"""
                SELECT 
                    COLUMN_NAME as column_name,
                    DATA_TYPE as data_type,
                    IS_NULLABLE as is_nullable,
                    COLUMN_COMMENT as column_comment
                FROM INFORMATION_SCHEMA.COLUMNS
                WHERE TABLE_NAME = '{table_name}'
                AND TABLE_SCHEMA = '{self.db_config['database']}'
            """
            
            df = pd.read_sql(query, self.connection)
            
            return {
                'table_name': table_name,
                'columns': df.to_dict('records')
            }
            
        except Exception as e:
            logger.error(f"获取表结构失败: {e}")
            return {}
    
    def read_disease_records(self, table_name: str = 'road_disease',
                             date_from: str = None,
                             date_to: str = None,
                             road_type: str = None,
                             limit: int = 1000) -> pd.DataFrame:
        """
        读取病害记录
        
        Args:
            table_name: 病害记录表名
            date_from: 开始日期 (YYYY-MM-DD)
            date_to: 结束日期 (YYYY-MM-DD)
            road_type: 道路类型筛选
            limit: 最大返回记录数
        
        Returns:
            病害记录DataFrame
        """
        try:
            # 构建查询条件
            conditions = []
            if date_from:
                conditions.append(f"create_time >= '{date_from}'")
            if date_to:
                conditions.append(f"create_time <= '{date_to}'")
            if road_type:
                conditions.append(f"road_type = '{road_type}'")
            
            where_clause = " AND ".join(conditions) if conditions else "1=1"
            
            query = f"""
                SELECT * FROM {table_name}
                WHERE {where_clause}
                ORDER BY create_time DESC
                LIMIT {limit}
            """
            
            df = pd.read_sql(query, self.connection)
            logger.info(f"成功读取 {len(df)} 条病害记录")
            
            return df
            
        except Exception as e:
            logger.error(f"读取病害记录失败: {e}")
            return pd.DataFrame()
    
    def read_unlabeled_images(self, table_name: str = 'road_inspection_images',
                              limit: int = 1000) -> pd.DataFrame:
        """
        读取未标注的图像数据
        
        Args:
            table_name: 图像记录表名
            limit: 最大返回记录数
        
        Returns:
            图像记录DataFrame
        """
        try:
            query = f"""
                SELECT 
                    id,
                    image_path,
                    image_url,
                    road_name,
                    road_type,
                    location_lat,
                    location_lng,
                    create_time,
                    has_label,
                    label_data
                FROM {table_name}
                WHERE (has_label = 0 OR has_label IS NULL)
                ORDER BY create_time DESC
                LIMIT {limit}
            """
            
            df = pd.read_sql(query, self.connection)
            logger.info(f"成功读取 {len(df)} 条未标注图像记录")
            
            return df
            
        except Exception as e:
            logger.error(f"读取未标注图像失败: {e}")
            return pd.DataFrame()
    
    def sync_to_local_db(self, local_db_path: str = './data/synced_data.db',
                         tables: List[str] = None) -> bool:
        """
        同步企业数据到本地SQLite数据库
        
        Args:
            local_db_path: 本地数据库路径
            tables: 要同步的表列表
        
        Returns:
            同步是否成功
        """
        try:
            import sqlite3
            
            if tables is None:
                tables = ['road_disease', 'road_info', 'inspection_records']
            
            # 创建本地数据库
            conn = sqlite3.connect(local_db_path)
            
            for table in tables:
                logger.info(f"正在同步表: {table}")
                
                # 读取数据
                df = pd.read_sql(f"SELECT * FROM {table}", self.connection)
                
                # 写入本地数据库
                df.to_sql(table, conn, if_exists='replace', index=False)
                
                logger.info(f"表 {table} 同步完成，共 {len(df)} 条记录")
            
            conn.close()
            logger.info(f"数据同步完成，保存到: {local_db_path}")
            
            return True
            
        except Exception as e:
            logger.error(f"数据同步失败: {e}")
            return False
    
    def export_to_training_format(self, output_dir: str = './training_data',
                                  labeled_only: bool = True) -> Dict:
        """
        导出数据为训练格式
        
        Args:
            output_dir: 输出目录
            labeled_only: 是否只导出已标注数据
        
        Returns:
            导出统计信息
        """
        try:
            os.makedirs(output_dir, exist_ok=True)
            os.makedirs(f"{output_dir}/images", exist_ok=True)
            os.makedirs(f"{output_dir}/labels", exist_ok=True)
            
            # 读取病害记录
            query = """
                SELECT 
                    r.id,
                    r.image_path,
                    r.image_url,
                    r.disease_type,
                    r.disease_name,
                    r.location_lat,
                    r.location_lng,
                    r.description,
                    r.treatment_method,
                    r.treatment_result,
                    r.create_time
                FROM road_disease r
            """
            
            if labeled_only:
                query += " WHERE r.has_label = 1"
            
            df = pd.read_sql(query, self.connection)
            
            # 导出为CSV
            df.to_csv(f"{output_dir}/disease_records.csv", index=False, encoding='utf-8-sig')
            
            # 生成YOLO格式标注
            self._generate_yolo_labels(df, output_dir)
            
            # 生成数据集配置文件
            self._generate_dataset_config(output_dir, len(df))
            
            logger.info(f"数据导出完成: {output_dir}")
            
            return {
                'total_records': len(df),
                'output_dir': output_dir,
                'has_labels': labeled_only
            }
            
        except Exception as e:
            logger.error(f"数据导出失败: {e}")
            return {}
    
    def _generate_yolo_labels(self, df: pd.DataFrame, output_dir: str):
        """生成YOLO格式标注文件"""
        # 病害类型映射
        disease_classes = {
            '裂缝': 0, '横向裂缝': 0, '纵向裂缝': 0, '网状裂缝': 0,
            '坑洞': 1, ' pothole': 1,
            '车辙': 2, 'rutting': 2,
            '龟裂': 3, 'alligator_crack': 3,
            '修补': 4, 'patch': 4,
        }
        
        labels_dir = f"{output_dir}/labels"
        
        for idx, row in df.iterrows():
            if pd.isna(row['disease_type']):
                continue
            
            # 获取病害类别
            disease_type = str(row['disease_type']).strip()
            class_id = disease_classes.get(disease_type, 0)
            
            # 生成标注文件名
            image_name = os.path.basename(str(row['image_path']))
            label_name = os.path.splitext(image_name)[0] + '.txt'
            label_path = os.path.join(labels_dir, label_name)
            
            # 如果有位置信息，生成YOLO格式标注
            if not pd.isna(row['location_lat']) and not pd.isna(row['location_lng']):
                # 这里需要根据实际图像尺寸计算归一化坐标
                # 简化示例：使用中心点和默认尺寸
                x_center = 0.5
                y_center = 0.5
                width = 0.3
                height = 0.3
                
                with open(label_path, 'w') as f:
                    f.write(f"{class_id} {x_center} {y_center} {width} {height}\n")
    
    def _generate_dataset_config(self, output_dir: str, num_samples: int):
        """生成数据集配置文件"""
        config = {
            'path': output_dir,
            'train': 'images/train',
            'val': 'images/val',
            'test': 'images/test',
            'names': {
                0: 'crack',
                1: 'pothole',
                2: 'rutting',
                3: 'alligator_crack',
                4: 'patch'
            },
            'nc': 5,
            'source': 'enterprise_db',
            'total_samples': num_samples,
            'export_time': datetime.now().isoformat()
        }
        
        config_path = f"{output_dir}/dataset.yaml"
        with open(config_path, 'w', encoding='utf-8') as f:
            import yaml
            yaml.dump(config, f, default_flow_style=False, allow_unicode=True)
        
        logger.info(f"数据集配置已生成: {config_path}")


# ==================== 便捷函数 ====================

def create_connector_from_env() -> EnterpriseDBConnector:
    """从环境变量创建数据库连接器"""
    db_config = {
        'type': os.getenv('DB_TYPE', 'mysql'),
        'host': os.getenv('DB_HOST', 'localhost'),
        'port': int(os.getenv('DB_PORT', '3306')),
        'database': os.getenv('DB_NAME', 'road_db'),
        'username': os.getenv('DB_USER', 'root'),
        'password': os.getenv('DB_PASS', ''),
        'charset': 'utf8mb4'
    }
    
    return EnterpriseDBConnector(db_config)


def test_connection(db_config: Dict) -> bool:
    """测试数据库连接"""
    connector = EnterpriseDBConnector(db_config)
    success = connector.connect()
    if success:
        connector.disconnect()
    return success


if __name__ == '__main__':
    # 测试示例
    print("企业数据库连接器测试")
    print("=" * 60)
    
    # 示例配置（请根据实际情况修改）
    test_config = {
        'type': 'mysql',
        'host': 'localhost',
        'port': 3306,
        'database': 'road_inspection',
        'username': 'root',
        'password': 'password',
        'charset': 'utf8mb4'
    }
    
    connector = EnterpriseDBConnector(test_config)
    
    if connector.connect():
        # 获取表结构
        schema = connector.get_table_schema('road_disease')
        print(f"表结构: {json.dumps(schema, indent=2, ensure_ascii=False)}")
        
        # 读取病害记录
        df = connector.read_disease_records(limit=10)
        print(f"\n病害记录样例:")
        print(df.head())
        
        connector.disconnect()
    else:
        print("数据库连接失败，请检查配置")
