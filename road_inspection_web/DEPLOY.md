# 部署指南

本文档介绍如何将道路养护智能巡检系统部署到不同环境。

---

## 目录

1. [本地开发环境](#1-本地开发环境)
2. [GitHub Pages 部署](#2-github-pages-部署)
3. [静态服务器部署](#3-静态服务器部署)
4. [Docker 部署](#4-docker-部署)
5. [HTTPS 配置](#5-https-配置)

---

## 1. 本地开发环境

### 1.1 使用 Python

```bash
# Python 3
python -m http.server 8080

# 或 Python 2
python -m SimpleHTTPServer 8080
```

访问：`http://localhost:8080`

### 1.2 使用 Node.js

```bash
# 安装 http-server
npm install -g http-server

# 启动服务
http-server -p 8080

# 或带缓存控制
http-server -p 8080 -c-1
```

### 1.3 使用 VS Code

安装 **Live Server** 插件，右键点击 `index.html` 选择 "Open with Live Server"

---

## 2. GitHub Pages 部署

### 2.1 创建仓库

1. 在 GitHub 创建新仓库
2. 将代码推送到仓库

```bash
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/username/repo.git
git push -u origin main
```

### 2.2 启用 GitHub Pages

1. 进入仓库 **Settings**
2. 找到 **Pages** 选项
3. **Source** 选择 "Deploy from a branch"
4. **Branch** 选择 "main" / "root"
5. 点击 **Save**

### 2.3 访问应用

等待几分钟后，访问：`https://username.github.io/repo-name`

---

## 3. 静态服务器部署

### 3.1 Nginx 配置

```nginx
server {
    listen 80;
    server_name your-domain.com;
    
    location / {
        root /var/www/road-inspection;
        index index.html;
        try_files $uri $uri/ /index.html;
    }
    
    # 启用 gzip
    gzip on;
    gzip_types text/plain text/css application/json application/javascript;
}
```

### 3.2 Apache 配置

```apache
<VirtualHost *:80>
    ServerName your-domain.com
    DocumentRoot /var/www/road-inspection
    
    <Directory /var/www/road-inspection>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>
</VirtualHost>
```

---

## 4. Docker 部署

### 4.1 Dockerfile

```dockerfile
FROM nginx:alpine

COPY . /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
```

### 4.2 构建和运行

```bash
# 构建镜像
docker build -t road-inspection-app .

# 运行容器
docker run -d -p 8080:80 road-inspection-app
```

### 4.3 Docker Compose

```yaml
version: '3'
services:
  app:
    build: .
    ports:
      - "8080:80"
    restart: unless-stopped
```

```bash
docker-compose up -d
```

---

## 5. HTTPS 配置

### 5.1 使用 Let's Encrypt

```bash
# 安装 certbot
sudo apt install certbot python3-certbot-nginx

# 获取证书
sudo certbot --nginx -d your-domain.com

# 自动续期
sudo certbot renew --dry-run
```

### 5.2 Nginx HTTPS 配置

```nginx
server {
    listen 443 ssl http2;
    server_name your-domain.com;
    
    ssl_certificate /etc/letsencrypt/live/your-domain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/your-domain.com/privkey.pem;
    
    location / {
        root /var/www/road-inspection;
        index index.html;
    }
}

server {
    listen 80;
    server_name your-domain.com;
    return 301 https://$server_name$request_uri;
}
```

---

## 注意事项

1. **HTTPS 必需**：摄像头和定位功能需要 HTTPS 环境
2. **API Key**：部署前替换为自己的高德地图 API Key
3. **域名白名单**：在高德地图控制台配置域名白名单
4. **浏览器兼容**：建议使用 Chrome 或 Edge 浏览器

---

*部署指南结束*
