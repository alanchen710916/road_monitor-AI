# 🚀 AI 模型整合快速开始

## 一句话说明

把你的 `best.pt` 模型文件放到 `ai_model/models/` 目录，启动后端 API，配置 ngrok，更新前端地址，就可以用手机测试 AI 检测了。

---

## 3 分钟快速设置

### 第 1 步：运行自动配置脚本

```bash
cd road_inspection_app
python setup_ai_model.py
```

这个脚本会自动：
- 查找你的训练好的模型文件
- 复制到正确位置
- 创建后端 API 文件
- 检查依赖

### 第 2 步：启动后端服务

在 VSC 终端中：

```bash
python backend/api/disease_detection_api.py
```

看到以下输出表示成功：
```
============================================================
道路病害检测 API 服务
============================================================
服务地址: http://0.0.0.0:5000
API文档: http://0.0.0.0:5000/
============================================================
✓ 模型加载成功
```

### 第 3 步：启动 ngrok（新开一个终端）

```bash
ngrok http 5000
```

复制显示的 HTTPS 地址，例如：
```
Forwarding  https://abc123.ngrok-free.dev -> http://localhost:5000
```

### 第 4 步：更新前端配置

编辑 `index.html`，找到第 1350 行：

```javascript
// 修改为你的 ngrok 地址
const AI_API_BASE_URL = 'https://abc123.ngrok-free.dev';
```

### 第 5 步：部署前端

```bash
# 如果你有 GitHub Pages
# 提交修改并推送到 GitHub
```

或者使用其他静态托管服务部署 `index.html`。

### 第 6 步：手机测试

1. 手机浏览器访问部署的网页
2. 点击"游客访问"
3. 点击"拍照巡检"
4. 拍摄道路照片
5. 查看 AI 检测结果

---

## 📁 文件结构

整合后的项目结构：

```
road_inspection_app/
├── backend/
│   └── api/
│       └── disease_detection_api.py   # 后端 API
├── ai_model/
│   └── models/
│       └── best.pt                     # 你的 YOLOv8 模型 ⭐
├── index.html                          # 前端页面
├── setup_ai_model.py                   # 自动配置脚本
└── AI_SETUP_README.md                  # 详细说明
```

---

## 🔍 测试 API

后端启动后，可以测试是否正常工作：

```bash
# 健康检查
curl http://localhost:5000/api/health

# 应该返回：
# {"status": "ok", "model_loaded": true}
```

---

## ⚠️ 常见问题

### Q: 找不到模型文件？

**A**: 手动复制模型文件：
```bash
mkdir -p ai_model/models
cp /path/to/your/best.pt ai_model/models/
```

### Q: 模型加载失败？

**A**: 检查是否安装了 ultralytics：
```bash
pip install ultralytics torch opencv-python flask flask-cors
```

### Q: 前端无法连接后端？

**A**: 
1. 确保后端正在运行
2. 确保 ngrok 正在运行
3. 更新前端 `AI_API_BASE_URL` 为最新的 ngrok 地址

### Q: ngrok 地址变了？

**A**: 免费版 ngrok 每次重启会变化，需要重新更新前端配置。

---

## 📞 需要帮助？

查看详细文档：
- `AI_MODEL_INTEGRATION_GUIDE.md` - 完整整合指南
- `AI_SETUP_README.md` - 设置说明

---

## ✅ 检查清单

- [ ] 运行 `setup_ai_model.py`
- [ ] 启动后端 API
- [ ] 启动 ngrok
- [ ] 更新前端 API 地址
- [ ] 部署前端
- [ ] 手机测试拍照检测
