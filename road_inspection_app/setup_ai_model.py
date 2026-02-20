#!/usr/bin/env python3
"""
AI 模型整合脚本
自动配置 YOLOv8 模型到 APP 系统
"""

import os
import shutil
import sys
from pathlib import Path

def print_step(step_num, message):
    """打印步骤信息"""
    print(f"\n{'='*60}")
    print(f"步骤 {step_num}: {message}")
    print('='*60)

def find_model_file():
    """查找训练好的模型文件"""
    possible_paths = [
        # YOLOv8 默认训练输出路径
        'runs/segment/train/weights/best.pt',
        'runs/segment/train2/weights/best.pt',
        'runs/segment/train3/weights/best.pt',
        'runs/detect/train/weights/best.pt',
        'runs/detect/train2/weights/best.pt',
        # 用户自定义路径
        'runs/segment/models/crack_model/weights/best.pt',
        'models/best.pt',
        'best.pt',
    ]
    
    for path in possible_paths:
        if os.path.exists(path):
            return path
    
    return None

def setup_model():
    """设置模型文件"""
    print_step(1, "查找训练好的模型文件")
    
    model_path = find_model_file()
    
    if model_path is None:
        print("❌ 未找到模型文件！")
        print("\n请确保你已经训练好模型，或者手动指定模型路径。")
        print("常见路径:")
        print("  - runs/segment/train/weights/best.pt")
        print("  - runs/detect/train/weights/best.pt")
        return False
    
    print(f"✓ 找到模型: {model_path}")
    
    # 创建模型目录
    model_dir = 'ai_model/models'
    os.makedirs(model_dir, exist_ok=True)
    
    # 复制模型文件
    target_path = os.path.join(model_dir, 'best.pt')
    
    if os.path.exists(target_path):
        print(f"⚠️ 目标位置已有模型文件，正在备份...")
        backup_path = target_path + '.backup'
        shutil.move(target_path, backup_path)
        print(f"  已备份到: {backup_path}")
    
    shutil.copy2(model_path, target_path)
    print(f"✓ 模型已复制到: {target_path}")
    
    return True

def setup_backend():
    """设置后端 API"""
    print_step(2, "设置后端 API")
    
    # 创建目录结构
    dirs = [
        'backend/api',
        'ai_model/inference',
        'uploads',
        'results'
    ]
    
    for dir_path in dirs:
        os.makedirs(dir_path, exist_ok=True)
        print(f"✓ 创建目录: {dir_path}")

def check_dependencies():
    """检查依赖包"""
    print_step(3, "检查 Python 依赖")
    
    required_packages = [
        'flask',
        'flask-cors',
        'opencv-python',
        'numpy',
        'ultralytics',
        'torch',
        'pillow'
    ]
    
    missing = []
    
    for package in required_packages:
        try:
            if package == 'opencv-python':
                import cv2
            elif package == 'flask-cors':
                import flask_cors
            elif package == 'pillow':
                from PIL import Image
            else:
                __import__(package.replace('-', '_'))
            print(f"✓ {package} 已安装")
        except ImportError:
            print(f"❌ {package} 未安装")
            missing.append(package)
    
    if missing:
        print(f"\n请安装缺失的依赖:")
        print(f"pip install {' '.join(missing)}")
        return False
    
    return True

def create_api_file():
    """创建后端 API 文件"""
    print_step(4, "创建后端 API 文件")
    
    api_content = '''#!/usr/bin/env python3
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
        try:
            from ultralytics import YOLO
            
            # 查找模型文件
            model_paths = [
                './ai_model/models/best.pt',
                './runs/segment/train/weights/best.pt',
                './runs/detect/train/weights/best.pt',
                './models/best.pt',
            ]
            
            model_path = None
            for path in model_paths:
                if os.path.exists(path):
                    model_path = path
                    break
            
            if model_path:
                print(f"正在加载模型: {model_path}")
                detector = YOLO(model_path)
                print("✓ 模型加载成功")
            else:
                print("❌ 未找到模型文件")
                detector = None
        except Exception as e:
            print(f"模型加载失败: {e}")
            detector = None
    
    return detector


def allowed_file(filename):
    """检查文件类型是否允许"""
    return '.' in filename and \\
           filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


def decode_base64_image(base64_string):
    """解码Base64图像"""
    try:
        if ',' in base64_string:
            base64_string = base64_string.split(',')[1]
        
        img_data = base64.b64decode(base64_string)
        nparr = np.frombuffer(img_data, np.uint8)
        img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        return img
    except Exception as e:
        print(f"Base64解码失败: {e}")
        return None


# 病害类型定义
DISEASE_TYPES = {
    0: {'name': '裂缝', 'en': 'crack', 'severity': 'high'},
    1: {'name': '坑洞', 'en': 'pothole', 'severity': 'high'},
    2: {'name': '车辙', 'en': 'rutting', 'severity': 'medium'},
}


@app.route('/api/health', methods=['GET'])
def health_check():
    """健康检查接口"""
    det = get_detector()
    return jsonify({
        'status': 'ok',
        'model_loaded': det is not None,
        'timestamp': datetime.now().isoformat()
    })


@app.route('/api/detect', methods=['POST'])
def detect_disease():
    """病害检测接口"""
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
                img_data = file.read()
                nparr = np.frombuffer(img_data, np.uint8)
                image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        
        if image is None:
            return jsonify({
                'success': False,
                'error': '无法读取图像，请检查图像格式'
            }), 400
        
        # 执行检测
        model = get_detector()
        
        if model is None:
            return jsonify({
                'success': False,
                'error': '模型未加载'
            }), 500
        
        results = model(image, conf=0.25, iou=0.45, verbose=False)
        
        inference_time = time.time() - start_time
        
        # 解析结果
        detections = []
        
        for result in results:
            if result.boxes is not None:
                boxes = result.boxes.xyxy.cpu().numpy()
                confs = result.boxes.conf.cpu().numpy()
                classes = result.boxes.cls.cpu().numpy().astype(int)
                
                for box, conf_val, cls in zip(boxes, confs, classes):
                    disease_info = DISEASE_TYPES.get(cls, 
                        {'name': '未知病害', 'en': 'unknown', 'severity': 'medium'})
                    
                    detection = {
                        'class': int(cls),
                        'name': disease_info['name'],
                        'name_en': disease_info['en'],
                        'severity': disease_info['severity'],
                        'confidence': float(conf_val),
                        'bbox': [float(x) for x in box],
                        'area': float((box[2] - box[0]) * (box[3] - box[1]))
                    }
                    detections.append(detection)
        
        # 分析道路状况
        road_condition = analyze_road_condition(detections)
        
        return jsonify({
            'success': True,
            'inference_time': round(inference_time, 3),
            'num_detections': len(detections),
            'detections': detections,
            'road_condition': road_condition
        })
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500


def analyze_road_condition(detections):
    """分析道路整体状况"""
    if not detections:
        return {
            'score': 100,
            'level': '优秀',
            'description': '道路状况良好，未检测到病害'
        }
    
    severity_count = {'high': 0, 'medium': 0, 'low': 0}
    
    for det in detections:
        severity = det.get('severity', 'low')
        severity_count[severity] += 1
    
    base_score = 100
    base_score -= severity_count['high'] * 15
    base_score -= severity_count['medium'] * 8
    base_score -= severity_count['low'] * 3
    
    score = max(0, base_score)
    
    if score >= 90:
        level = '优秀'
        description = '道路状况良好'
    elif score >= 75:
        level = '良好'
        description = '道路有轻微病害，建议日常维护'
    elif score >= 60:
        level = '一般'
        description = '道路有明显病害，建议安排维修'
    else:
        level = '较差'
        description = '道路病害严重，需要紧急维修'
    
    return {
        'score': score,
        'level': level,
        'description': description,
        'total_diseases': len(detections)
    }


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
            .endpoint { background: #f5f5f5; padding: 15px; margin: 10px 0; border-radius: 5px; }
            .method { color: #fff; background: #2196F3; padding: 3px 8px; border-radius: 3px; font-size: 12px; }
        </style>
    </head>
    <body>
        <h1>🛣️ 道路病害检测 API</h1>
        <p>基于YOLOv8的道路病害智能检测服务</p>
        
        <div class="endpoint">
            <span class="method">GET</span> /api/health - 健康检查
        </div>
        <div class="endpoint">
            <span class="method">POST</span> /api/detect - 图像检测
        </div>
    </body>
    </html>
    """


if __name__ == '__main__':
    print("="*60)
    print("道路病害检测 API 服务")
    print("="*60)
    print("服务地址: http://0.0.0.0:5000")
    print("API文档: http://0.0.0.0:5000/")
    print("="*60)
    
    # 预加载模型
    get_detector()
    
    app.run(host='0.0.0.0', port=5000, debug=False)
'''
    
    api_path = 'backend/api/disease_detection_api.py'
    with open(api_path, 'w', encoding='utf-8') as f:
        f.write(api_content)
    
    print(f"✓ API 文件已创建: {api_path}")


def create_readme():
    """创建使用说明"""
    print_step(5, "创建使用说明")
    
    readme = '''# AI 模型整合完成！

## 🚀 快速启动

### 1. 启动后端 API

在 VSC 终端中执行：

```bash
python backend/api/disease_detection_api.py
```

### 2. 启动 ngrok（新终端）

```bash
ngrok http 5000
```

### 3. 更新前端 API 地址

编辑 `index.html` 第 1350 行：

```javascript
const AI_API_BASE_URL = 'https://你的ngrok地址.ngrok-free.dev';
```

### 4. 部署前端

将修改后的 `index.html` 部署到 GitHub Pages 或其他静态托管服务。

### 5. 手机测试

- 访问部署的网页
- 点击"游客访问"
- 点击"拍照巡检"
- 查看 AI 检测结果

## 📋 测试 API

```bash
# 健康检查
curl http://localhost:5000/api/health

# 检测图像
curl -X POST http://localhost:5000/api/detect -F "image=@test.jpg"
```

## 🔧 故障排除

- **模型加载失败**: 检查 `ai_model/models/best.pt` 是否存在
- **API 无法访问**: 检查防火墙和端口占用
- **前端无法连接**: 更新 ngrok 地址到前端配置
'''
    
    with open('AI_SETUP_README.md', 'w', encoding='utf-8') as f:
        f.write(readme)
    
    print("✓ 使用说明已创建: AI_SETUP_README.md")


def main():
    """主函数"""
    print("="*60)
    print("AI 模型整合工具")
    print("将 YOLOv8 模型整合到道路检测 APP")
    print("="*60)
    
    # 步骤 1: 设置模型
    if not setup_model():
        print("\n❌ 模型设置失败，请检查模型文件路径")
        return
    
    # 步骤 2: 设置后端
    setup_backend()
    
    # 步骤 3: 检查依赖
    if not check_dependencies():
        print("\n⚠️ 请先安装缺失的依赖包")
    
    # 步骤 4: 创建 API 文件
    create_api_file()
    
    # 步骤 5: 创建说明
    create_readme()
    
    print("\n" + "="*60)
    print("✅ 整合完成！")
    print("="*60)
    print("\n下一步：")
    print("1. 启动后端: python backend/api/disease_detection_api.py")
    print("2. 启动 ngrok: ngrok http 5000")
    print("3. 更新前端 API 地址")
    print("4. 部署并测试")
    print("\n详细说明请查看: AI_SETUP_README.md")


if __name__ == '__main__':
    main()
