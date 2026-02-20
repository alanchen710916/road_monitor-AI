#!/usr/bin/env python3
import sys
import os

# 添加当前目录到路径
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from backend.data_connector.data_format_converter import DataFormatConverter

print("开始转换 CrackForest 数据集...")

converter = DataFormatConverter(output_dir='./datasets')
output_path = converter.crackforest_to_yolo(
    crackforest_dir='D:\\Alan Chen\\创新公司业务\\奕朗化工\\凯赛生物\\菏泽贸易公司业务\\上海埃万思创生物材料\\道路养护\\聚氨酯道路\\道理智能app\\CrackForest-dataset',  # 修改为您的实际路径
    output_name='crackforest_yolo'
)

print(f"转换完成！输出目录: {output_path}")