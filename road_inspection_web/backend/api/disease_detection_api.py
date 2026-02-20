#!/usr/bin/env python3
"""
道路病害检测 API 服务
基于 Flask 的 RESTful API
"""

import os
import sys
import base64
import io
import json
import time
from datetime import datetime
from pathlib import Path

import cv2
import numpy as np
from flask import Flask, request, jsonify
from flask_cors import CORS
from werkzeug.utils import secure_filename

# 添加项目路径
sys.path.append(str(Path(__file__).parent.parent.parent))

# 导入推理模块
try:
    from ai_model.inference.model_inference import create_detector, RoadDiseaseDetector
    AI_AVAILABLE = True
except ImportError:
    AI_AVAILABLE = False
    print("警告: AI模型模块未安装，将使用模拟检测")

# Flask应用
app = Flask(__name__)
CORS(app)  # 启用跨域

# 配置
UPLOAD_FOLDER = './uploads'
RESULT_FOLDER = './results'
ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'bmp', 'gif'}
MAX_CONTENT_LENGTH = 16 * 1024 * 1024  # 16MB

app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER
app.config['MAX_CONTENT_LENGTH'] = MAX_CONTENT_LENGTH

# 创建目录
os.makedirs(UPLOAD_FOLDER, exist_ok=True)
os.makedirs(RESULT_FOLDER, exist_ok=True)

# 全局检测器
detector = None


def get_detector():
    """获取或创建检测器实例"""
    global detector
    if detector is None:
        if AI_AVAILABLE:
            # 尝试加载模型
            model_paths = [
                './ai_model/models/best.pt',
                './runs/train/crack_detection/weights/best.pt',
                './models/best.pt',
            ]
            
            for model_path in model_paths:
                if os.path.exists(model_path):
                    print(f"加载模型: {model_path}")
                    detector = create_detector(model_path)
                    break
            
            if detector is None:
                print("未找到模型文件，使用模拟检测器")
                detector = create_detector(use_simple=True)
        else:
            detector = create_detector(use_simple=True)
    
    return detector


def allowed_file(filename):
    """检查文件类型是否允许"""
    return '.' in filename and \
           filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


def decode_base64_image(base64_string):
    """解码Base64图像"""
    try:
        # 移除data URL前缀
        if ',' in base64_string:
            base64_string = base64_string.split(',')[1]
        
        img_data = base64.b64decode(base64_string)
        nparr = np.frombuffer(img_data, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        return img
    except Exception as e:
        print(f"Base64解码失败: {e}")
        return None


# ==================== API路由 ====================

@app.route('/api/health', methods=['GET'])
def health_check():
    """健康检查接口"""
    return jsonify({
        'status': 'ok',
        'timestamp': datetime.now().isoformat(),
        'ai_available': AI_AVAILABLE
    })


@app.route('/api/detect', methods=['POST'])
def detect_disease():
    """
    病害检测接口
    
    请求格式:
    {
        "image": "base64编码的图像" 或 文件上传
    }
    
    响应格式:
    {
        "success": true,
        "inference_time": 0.123,
        "num_detections": 2,
        "detections": [
            {
                "class": 0,
                "name": "裂缝",
                "confidence": 0.92,
                "bbox": [x1, y1, x2, y2],
                "severity": "high"
            }
        ],
        "road_condition": {
            "score": 85,
            "level": "良好",
            "description": "..."
        }
    }
    """
    try:
        start_time = time.time()
        
        # 获取图像
        image = None
        
        # 方式1: Base64编码图像
        if request.json and 'image' in request.json:
            base64_img = request.json['image']
            image = decode_base64_image(base64_img)
        
        # 方式2: 文件上传
        elif 'image' in request.files:
            file = request.files['image']
            if file and allowed_file(file.filename):
                # 保存上传的文件
                filename = secure_filename(file.filename)
                filepath = os.path.join(app.config['UPLOAD_FOLDER'], 
                                       f"{int(time.time())}_{filename}")
                file.save(filepath)
                
                # 读取图像
                image = cv2.imread(filepath)
                
                # 清理临时文件
                os.remove(filepath)
        
        if image is None:
            return jsonify({
                'success': False,
                'error': '无法读取图像，请检查图像格式'
            }), 400
        
        # 执行检测
        det = get_detector()
        result = det.detect(image)
        
        # 分析道路状况
        if hasattr(det, 'analyze_road_condition'):
            road_condition = det.analyze_road_condition(result['detections'])
            result['road_condition'] = road_condition
        
        # 添加总耗时
        result['total_time'] = round(time.time() - start_time, 3)
        
        return jsonify(result)
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/detect/batch', methods=['POST'])
def detect_batch():
    """批量检测接口"""
    try:
        if 'images' not in request.files:
            return jsonify({
                'success': False,
                'error': '未找到图像文件'
            }), 400
        
        files = request.files.getlist('images')
        results = []
        
        det = get_detector()
        
        for file in files:
            if file and allowed_file(file.filename):
                # 读取图像
                img_data = file.read()
                nparr = np.frombuffer(img_data, np.uint8)
                image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
                
                if image is not None:
                    result = det.detect(image)
                    results.append({
                        'filename': file.filename,
                        'result': result
                    })
        
        return jsonify({
            'success': True,
            'num_images': len(results),
            'results': results
        })
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/detect/url', methods=['POST'])
def detect_from_url():
    """从URL检测图像"""
    try:
        data = request.json
        if not data or 'url' not in data:
            return jsonify({
                'success': False,
                'error': '请提供图像URL'
            }), 400
        
        import requests
        
        # 下载图像
        response = requests.get(data['url'], timeout=10)
        if response.status_code != 200:
            return jsonify({
                'success': False,
                'error': '无法下载图像'
            }), 400
        
        # 解码图像
        nparr = np.frombuffer(response.content, np.uint8)
        image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        if image is None:
            return jsonify({
                'success': False,
                'error': '无法解码图像'
            }), 400
        
        # 执行检测
        det = get_detector()
        result = det.detect(image)
        
        return jsonify(result)
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


@app.route('/api/model/info', methods=['GET'])
def model_info():
    """获取模型信息"""
    det = get_detector()
    
    info = {
        'model_type': 'YOLOv8' if AI_AVAILABLE else 'Simple',
        'ai_available': AI_AVAILABLE,
        'disease_types': RoadDiseaseDetector.DISEASE_TYPES if AI_AVAILABLE else {
            0: {'name': '裂缝', 'en': 'crack'},
            1: {'name': '坑洞', 'en': 'pothole'},
            2: {'name': '车辙', 'en': 'rutting'},
        }
    }
    
    return jsonify(info)


@app.route('/api/stats', methods=['GET'])
def get_stats():
    """获取检测统计信息"""
    # 这里可以连接数据库获取真实统计
    return jsonify({
        'total_detections': 12580,
        'today_detections': 128,
        'avg_inference_time': 0.15,
        'model_accuracy': 0.92
    })


# ==================== 前端演示页面 ====================

@app.route('/')
def index():
    """API文档页面"""
    return """
    <!DOCTYPE html>
    <html>
    <head>
        <title>道路病害检测 API</title>
        <style>
            body { font-family: Arial, sans-serif; max-width: 800px; margin: 0 auto; padding: 20px; }
            h1 { color: #333; }
            h2 { color: #666; border-bottom: 1px solid #ddd; padding-bottom: 10px; }
            .endpoint { background: #f5f5f5; padding: 15px; margin: 10px 0; border-radius: 5px; }
            .method { color: #fff; background: #4CAF50; padding: 3px 8px; border-radius: 3px; font-size: 12px; }
            .method.post { background: #2196F3; }
            code { background: #f0f0f0; padding: 2px 5px; border-radius: 3px; }
            pre { background: #f0f0f0; padding: 15px; border-radius: 5px; overflow-x: auto; }
        </style>
    </head>
    <body>
        <h1>🛣️ 道路病害检测 API</h1>
        <p>基于YOLOv8的道路病害智能检测服务</p>
        
        <h2>API 端点</h2>
        
        <div class="endpoint">
            <span class="method">GET</span> <code>/api/health</code>
            <p>健康检查</p>
        </div>
        
        <div class="endpoint">
            <span class="method post">POST</span> <code>/api/detect</code>
            <p>单张图像病害检测</p>
            <pre>{
  "image": "base64编码的图像字符串"
}</pre>
        </div>
        
        <div class="endpoint">
            <span class="method post">POST</span> <code>/api/detect/batch</code>
            <p>批量图像检测</p>
        </div>
        
        <div class="endpoint">
            <span class="method">GET</span> <code>/api/model/info</code>
            <p>获取模型信息</p>
        </div>
        
        <div class="endpoint">
            <span class="method">GET</span> <code>/api/stats</code>
            <p>获取检测统计</p>
        </div>
        
        <h2>使用示例</h2>
        <pre>curl -X POST http://localhost:5000/api/detect \\
  -H "Content-Type: application/json" \\
  -d '{"image": "data:image/jpeg;base64,/9j/4AAQ..."}'</pre>
    </body>
    </html>
    """


# ==================== 启动服务 ====================

def run_server(host='0.0.0.0', port=5000, debug=False):
    """启动API服务"""
    print("=" * 60)
    print("道路病害检测 API 服务")
    print("=" * 60)
    print(f"服务地址: http://{host}:{port}")
    print(f"API文档: http://{host}:{port}/")
    print(f"健康检查: http://{host}:{port}/api/health")
    print("=" * 60)
    
    # 预加载模型
    get_detector()
    
    app.run(host=host, port=port, debug=debug)


if __name__ == '__main__':
    import argparse
    
    parser = argparse.ArgumentParser(description='道路病害检测API服务')
    parser.add_argument('--host', type=str, default='0.0.0.0',
                        help='服务主机地址')
    parser.add_argument('--port', type=int, default=5000,
                        help='服务端口')
    parser.add_argument('--debug', action='store_true',
                        help='调试模式')
    
    args = parser.parse_args()
    
    run_server(host=args.host, port=args.port, debug=args.debug)
