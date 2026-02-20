// 道路养护智能巡检APP - 主JavaScript文件

// ==================== 全局变量 ====================
let currentUser = null;
let currentPosition = { lat: 31.2304, lng: 121.4737 };
let currentStream = null;
let map = null;
let currentPhoto = null;
let currentAnalysis = null;

// ==================== 数据存储 ====================
const Storage = {
    // 用户相关
    getUsers() {
        const users = localStorage.getItem('ri_users');
        return users ? JSON.parse(users) : [];
    },
    
    saveUsers(users) {
        localStorage.setItem('ri_users', JSON.stringify(users));
    },
    
    getCurrentUser() {
        const user = localStorage.getItem('ri_current_user');
        return user ? JSON.parse(user) : null;
    },
    
    saveCurrentUser(user) {
        localStorage.setItem('ri_current_user', JSON.stringify(user));
    },
    
    clearCurrentUser() {
        localStorage.removeItem('ri_current_user');
    },
    
    // 巡检记录相关
    getInspections() {
        const inspections = localStorage.getItem('ri_inspections');
        return inspections ? JSON.parse(inspections) : [];
    },
    
    saveInspections(inspections) {
        localStorage.setItem('ri_inspections', JSON.stringify(inspections));
    },
    
    addInspection(inspection) {
        const inspections = this.getInspections();
        inspections.unshift(inspection);
        this.saveInspections(inspections);
    },
    
    // 道路数据
    getRoadData() {
        return {
            code: 'G104',
            name: 'G104京福线',
            stake: 'K12+345',
            address: '上海市浦东新区世纪大道',
            buildYear: '2015',
            maintainUnit: '上海市公路事业发展中心',
            pavementType: '沥青混凝土',
            asphaltType: 'SBS改性沥青',
            gradation: 'AC-13C'
        };
    }
};

// ==================== 工具函数 ====================
const Utils = {
    // 生成唯一ID
    generateId() {
        return Date.now().toString(36) + Math.random().toString(36).substr(2);
    },
    
    // 格式化日期时间
    formatDateTime(date = new Date()) {
        const d = new Date(date);
        return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')} ${String(d.getHours()).padStart(2,'0')}:${String(d.getMinutes()).padStart(2,'0')}`;
    },
    
    // 格式化日期
    formatDate(date = new Date()) {
        const d = new Date(date);
        return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
    },
    
    // 显示Toast
    showToast(message, duration = 2000) {
        const toast = document.getElementById('toast');
        toast.textContent = message;
        toast.classList.add('show');
        setTimeout(() => {
            toast.classList.remove('show');
        }, duration);
    },
    
    // 显示加载
    showLoading(text = '加载中...') {
        document.getElementById('loadingText').textContent = text;
        document.getElementById('loadingOverlay').classList.add('active');
    },
    
    // 隐藏加载
    hideLoading() {
        document.getElementById('loadingOverlay').classList.remove('active');
    },
    
    // 计算桩号
    calculateStake(lat, lng) {
        // 简化的桩号计算（实际应根据道路数据计算）
        const km = Math.floor(Math.random() * 100);
        const m = Math.floor(Math.random() * 1000);
        return `K${String(km).padStart(2,'0')}+${String(m).padStart(3,'0')}`;
    },
    
    // 获取单位名称
    getUnitName(unitCode) {
        const units = {
            'shanghai': '上海市公路事业发展中心',
            'jiangsu': '江苏省公路事业发展中心',
            'anhui': '安徽省公路事业发展中心',
            'other': '其他单位'
        };
        return units[unitCode] || '未知单位';
    },
    
    // 病害类型名称
    getDiseaseTypeName(type) {
        const types = {
            'crack-transverse': '横向裂缝',
            'crack-longitudinal': '纵向裂缝',
            'crack-mesh': '网状裂缝',
            'crack-block': '块状裂缝',
            'pothole': '坑洞',
            'rut': '车辙',
            'loose': '松散',
            'peeling': '剥落'
        };
        return types[type] || '未知病害';
    },
    
    // 严重程度名称
    getSeverityName(severity) {
        const severities = {
            'light': '轻微',
            'medium': '中等',
            'severe': '严重',
            'critical': '极严重'
        };
        return severities[severity] || '未知';
    }
};

// ==================== 用户系统 ====================
const UserSystem = {
    // 初始化
    init() {
        this.bindEvents();
        this.checkLoginStatus();
    },
    
    // 绑定事件
    bindEvents() {
        // 登录/注册切换
        document.querySelectorAll('.tab-btn').forEach(btn => {
            btn.addEventListener('click', (e) => {
                const tab = e.target.dataset.tab;
                this.switchTab(tab);
            });
        });
        
        // 登录表单
        document.getElementById('loginForm').addEventListener('submit', (e) => {
            e.preventDefault();
            this.login();
        });
        
        // 注册表单
        document.getElementById('registerForm').addEventListener('submit', (e) => {
            e.preventDefault();
            this.register();
        });
    },
    
    // 切换标签
    switchTab(tab) {
        document.querySelectorAll('.tab-btn').forEach(btn => {
            btn.classList.toggle('active', btn.dataset.tab === tab);
        });
        
        if (tab === 'login') {
            document.getElementById('loginForm').style.display = 'block';
            document.getElementById('registerForm').style.display = 'none';
        } else {
            document.getElementById('loginForm').style.display = 'none';
            document.getElementById('registerForm').style.display = 'block';
        }
    },
    
    // 检查登录状态
    checkLoginStatus() {
        const user = Storage.getCurrentUser();
        if (user) {
            currentUser = user;
            this.showMainApp();
        }
    },
    
    // 登录
    login() {
        const username = document.getElementById('loginUsername').value.trim();
        const password = document.getElementById('loginPassword').value;
        
        if (!username || !password) {
            Utils.showToast('请填写完整信息');
            return;
        }
        
        const users = Storage.getUsers();
        const user = users.find(u => (u.username === username || u.phone === username) && u.password === password);
        
        if (user) {
            currentUser = user;
            Storage.saveCurrentUser(user);
            Utils.showToast('登录成功');
            this.showMainApp();
        } else {
            Utils.showToast('用户名或密码错误');
        }
    },
    
    // 注册
    register() {
        const username = document.getElementById('regUsername').value.trim();
        const phone = document.getElementById('regPhone').value.trim();
        const unit = document.getElementById('regUnit').value;
        const password = document.getElementById('regPassword').value;
        const passwordConfirm = document.getElementById('regPasswordConfirm').value;
        
        if (!username || !phone || !unit || !password) {
            Utils.showToast('请填写完整信息');
            return;
        }
        
        if (password.length < 6) {
            Utils.showToast('密码长度不能少于6位');
            return;
        }
        
        if (password !== passwordConfirm) {
            Utils.showToast('两次输入的密码不一致');
            return;
        }
        
        const users = Storage.getUsers();
        
        if (users.find(u => u.username === username)) {
            Utils.showToast('用户名已存在');
            return;
        }
        
        if (users.find(u => u.phone === phone)) {
            Utils.showToast('手机号已注册');
            return;
        }
        
        const newUser = {
            id: Utils.generateId(),
            username,
            phone,
            unit,
            unitName: Utils.getUnitName(unit),
            password,
            createdAt: new Date().toISOString(),
            avatar: '👤'
        };
        
        users.push(newUser);
        Storage.saveUsers(users);
        
        currentUser = newUser;
        Storage.saveCurrentUser(newUser);
        
        Utils.showToast('注册成功');
        this.showMainApp();
    },
    
    // 显示主应用
    showMainApp() {
        document.getElementById('loginPage').style.display = 'none';
        document.getElementById('mainContainer').style.display = 'flex';
        document.getElementById('bottomNav').style.display = 'flex';
        
        // 更新用户信息
        this.updateUserInfo();
        
        // 初始化首页
        HomePage.init();
        
        // 先显示默认位置，然后异步获取真实位置
        useDefaultLocation();
        
        // 延迟获取定位，不阻塞页面显示
        setTimeout(() => {
            refreshLocation();
        }, 500);
    },
    
    // 更新用户信息显示
    updateUserInfo() {
        if (!currentUser) return;
        
        document.getElementById('currentUserName').textContent = currentUser.username;
        document.getElementById('profileUserName').textContent = currentUser.username;
        document.getElementById('profileUserUnit').textContent = currentUser.unitName;
        document.getElementById('profileUserPhone').textContent = currentUser.phone;
        document.getElementById('userAvatar').textContent = currentUser.avatar;
        
        // 更新管理员菜单显示
        PermissionManager.updateAdminMenu();
    },
    
    // 退出登录
    logout() {
        if (confirm('确定要退出登录吗？')) {
            currentUser = null;
            Storage.clearCurrentUser();
            document.getElementById('mainContainer').style.display = 'none';
            document.getElementById('bottomNav').style.display = 'none';
            document.getElementById('loginPage').style.display = 'flex';
            document.getElementById('loginForm').reset();
        }
    }
};

// ==================== 首页模块 ====================
const HomePage = {
    init() {
        this.updateStats();
        this.loadRecentRecords();
    },
    
    // 更新统计数据
    updateStats() {
        const inspections = Storage.getInspections();
        const today = Utils.formatDate();
        
        const todayInspections = inspections.filter(i => i.date === today);
        
        document.getElementById('statTotal').textContent = todayInspections.length;
        document.getElementById('statCrack').textContent = todayInspections.filter(i => i.diseaseType.includes('crack')).length;
        document.getElementById('statPothole').textContent = todayInspections.filter(i => i.diseaseType === 'pothole').length;
        document.getElementById('statOther').textContent = todayInspections.filter(i => !i.diseaseType.includes('crack') && i.diseaseType !== 'pothole').length;
    },
    
    // 加载最近记录
    loadRecentRecords() {
        const inspections = Storage.getInspections().slice(0, 3);
        const container = document.getElementById('recentRecords');
        
        if (inspections.length === 0) {
            container.innerHTML = '<div class="empty-state">暂无巡检记录</div>';
            return;
        }
        
        container.innerHTML = inspections.map(item => this.createRecordHTML(item)).join('');
    },
    
    // 创建记录HTML
    createRecordHTML(item) {
        const severityClass = item.severity;
        const syncStatus = item.synced ? 
            '<span class="sync-status">✓ 已同步</span>' : 
            '<span class="sync-status pending">⟳ 待同步</span>';
        
        return `
            <div class="record-item" onclick="viewInspection('${item.id}')">
                <div class="photo">🖼️</div>
                <div class="info">
                    <div class="header">
                        <h4>${item.roadName} ${item.stake}</h4>
                        <span class="badge ${severityClass}">${Utils.getSeverityName(item.severity)}</span>
                    </div>
                    <div class="type">${Utils.getDiseaseTypeName(item.diseaseType)}</div>
                    <div class="footer">
                        <span class="time">${item.time}</span>
                        ${syncStatus}
                    </div>
                </div>
            </div>
        `;
    }
};

// ==================== 定位功能 ====================
let locationTimeoutId = null;
let watchPositionId = null;

// 检查是否在HTTPS环境
function isSecureContext() {
    return window.isSecureContext || location.protocol === 'https:' || location.hostname === 'localhost';
}

function refreshLocation() {
    // 如果已经在定位中，先取消
    if (locationTimeoutId) {
        clearTimeout(locationTimeoutId);
        locationTimeoutId = null;
    }
    
    // 检查HTTPS环境（定位API需要HTTPS）
    if (!isSecureContext()) {
        console.log('非HTTPS环境，使用IP定位备用方案');
        useIPLocation();
        return;
    }
    
    Utils.showLoading('正在定位...');
    
    // 设置超时处理 - 10秒后自动使用备用方案
    locationTimeoutId = setTimeout(() => {
        Utils.hideLoading();
        useIPLocation();
        locationTimeoutId = null;
    }, 10000);
    
    if (!navigator.geolocation) {
        clearTimeout(locationTimeoutId);
        locationTimeoutId = null;
        Utils.hideLoading();
        useIPLocation();
        return;
    }
    
    // 尝试获取位置 - 先尝试高精度
    navigator.geolocation.getCurrentPosition(
        (position) => {
            // 成功获取位置，清除超时
            if (locationTimeoutId) {
                clearTimeout(locationTimeoutId);
                locationTimeoutId = null;
            }
            
            currentPosition = {
                lat: position.coords.latitude,
                lng: position.coords.longitude,
                accuracy: position.coords.accuracy
            };
            
            console.log('定位成功:', currentPosition);
            
            // 根据真实位置获取道路信息
            updateLocationByRealPosition(currentPosition);
        },
        (error) => {
            console.log('高精度定位失败，尝试低精度:', error);
            
            // 尝试低精度定位
            navigator.geolocation.getCurrentPosition(
                (position) => {
                    if (locationTimeoutId) {
                        clearTimeout(locationTimeoutId);
                        locationTimeoutId = null;
                    }
                    
                    currentPosition = {
                        lat: position.coords.latitude,
                        lng: position.coords.longitude,
                        accuracy: position.coords.accuracy
                    };
                    
                    console.log('低精度定位成功:', currentPosition);
                    updateLocationByRealPosition(currentPosition);
                },
                (error2) => {
                    // 都失败了，使用IP定位
                    if (locationTimeoutId) {
                        clearTimeout(locationTimeoutId);
                        locationTimeoutId = null;
                    }
                    Utils.hideLoading();
                    useIPLocation();
                },
                {
                    enableHighAccuracy: false,
                    timeout: 5000,
                    maximumAge: Infinity
                }
            );
        },
        { 
            enableHighAccuracy: true,   // 先尝试高精度
            timeout: 6000,              // 6秒超时
            maximumAge: 300000          // 允许使用5分钟内的缓存位置
        }
    );
}

// 根据真实位置更新显示
function updateLocationByRealPosition(position) {
    // 使用真实坐标
    const lat = position.lat;
    const lng = position.lng;
    
    // 根据坐标计算桩号（简化算法）
    const km = Math.floor(Math.abs(lng - 121) * 100);  // 经度差换算
    const m = Math.floor(Math.abs(lat - 31) * 1000);   // 纬度差换算
    const stake = `K${String(km).padStart(2, '0')}+${String(m).padStart(3, '0')}`;
    
    // 更新显示
    const roadNameEl = document.getElementById('roadName');
    const roadCoordsEl = document.getElementById('roadCoords');
    
    if (roadNameEl) {
        roadNameEl.textContent = `当前位置 ${stake}`;
    }
    if (roadCoordsEl) {
        roadCoordsEl.textContent = `${lat.toFixed(6)}, ${lng.toFixed(6)} (精度: ${Math.round(position.accuracy || 0)}米)`;
    }
    
    Utils.hideLoading();
    Utils.showToast(`定位成功！精度: ${Math.round(position.accuracy || 0)}米`);
    
    // 更新地图中心
    if (map) {
        map.setView([lat, lng], 16);
        // 添加/更新标记
        updateMapMarker(lat, lng);
    }
}

// 使用IP定位作为备用方案
async function useIPLocation() {
    Utils.showLoading('正在通过IP定位...');
    
    try {
        // 使用免费的IP定位服务
        const response = await fetch('https://ipapi.co/json/');
        const data = await response.json();
        
        if (data.latitude && data.longitude) {
            currentPosition = {
                lat: data.latitude,
                lng: data.longitude,
                accuracy: 5000  // IP定位精度约5公里
            };
            
            console.log('IP定位成功:', currentPosition, '城市:', data.city);
            
            // 更新显示
            const roadNameEl = document.getElementById('roadName');
            const roadAddressEl = document.getElementById('roadAddress');
            const roadCoordsEl = document.getElementById('roadCoords');
            
            if (roadNameEl) roadNameEl.textContent = `📍 ${data.city || '当前位置'}`;
            if (roadAddressEl) roadAddressEl.textContent = `${data.region || ''} ${data.city || ''}`;
            if (roadCoordsEl) roadCoordsEl.textContent = `${currentPosition.lat.toFixed(6)}, ${currentPosition.lng.toFixed(6)} (IP定位)`;
            
            Utils.hideLoading();
            Utils.showToast(`IP定位: ${data.city || '未知城市'}`);
            
            // 更新地图
            if (map) {
                map.setView([currentPosition.lat, currentPosition.lng], 12);
                updateMapMarker(currentPosition.lat, currentPosition.lng);
            }
            return;
        }
    } catch (e) {
        console.log('IP定位失败:', e);
    }
    
    // IP定位也失败了，使用默认位置
    Utils.hideLoading();
    useDefaultLocation('定位失败，使用默认位置');
}

// 更新高德地图标记（兼容旧代码调用）
function updateMapMarker(lat, lng) {
    if (amap) {
        updateAmapMarker([lng, lat]);
    }
}

// 使用默认位置
function useDefaultLocation(message) {
    const roadData = Storage.getRoadData();
    updateLocationDisplay(roadData);
    Utils.showToast(message || '使用默认位置');
}

// 更新位置显示
function updateLocationDisplay(roadData) {
    const roadNameEl = document.getElementById('roadName');
    const roadAddressEl = document.getElementById('roadAddress');
    const roadCoordsEl = document.getElementById('roadCoords');
    const buildYearEl = document.getElementById('buildYear');
    const maintainUnitEl = document.getElementById('maintainUnit');
    const pavementTypeEl = document.getElementById('pavementType');
    
    if (roadNameEl) roadNameEl.textContent = `${roadData.name} ${roadData.stake}`;
    if (roadAddressEl) roadAddressEl.textContent = roadData.address;
    if (roadCoordsEl) roadCoordsEl.textContent = `${currentPosition.lat.toFixed(6)}, ${currentPosition.lng.toFixed(6)}`;
    if (buildYearEl) buildYearEl.textContent = roadData.buildYear;
    if (maintainUnitEl) maintainUnitEl.textContent = roadData.maintainUnit;
    if (pavementTypeEl) pavementTypeEl.textContent = roadData.pavementType;
}

// ==================== 页面切换 ====================
function showPage(page) {
    // 隐藏所有页面
    document.querySelectorAll('.page').forEach(p => {
        if (p.id !== 'cameraPage' && p.id !== 'analysisPage' && p.id !== 'loginPage') {
            p.classList.remove('active');
        }
    });
    
    // 显示选中页面
    const pageMap = {
        'home': 'homePage',
        'map': 'mapPage',
        'records': 'recordsPage',
        'profile': 'profilePage'
    };
    
    const targetPage = document.getElementById(pageMap[page]);
    if (targetPage) {
        targetPage.classList.add('active');
    }
    
    // 更新导航状态
    document.querySelectorAll('.nav-item').forEach(item => {
        item.classList.remove('active');
        if (item.dataset.page === page) {
            item.classList.add('active');
        }
    });
    
    // 初始化地图
    if (page === 'map') {
        setTimeout(initMap, 100);
    }
    
    // 刷新记录列表
    if (page === 'records') {
        RecordsPage.load();
    }
    
    // 刷新个人中心
    if (page === 'profile') {
        ProfilePage.updateStats();
    }
}

// 打开地图页面
function openMapPage() {
    showPage('map');
    // 延迟初始化地图，确保DOM已渲染
    setTimeout(() => {
        initMap();
    }, 200);
}

// ==================== 高德地图功能 ====================
let amap = null;
let currentMarker = null;
let mapGeocoder = null;
let placeSearch = null;

// 初始化高德地图
function initMap() {
    if (amap) {
        // 地图已初始化，更新中心位置
        amap.setCenter([currentPosition.lng, currentPosition.lat]);
        amap.setZoom(16);
        updateAmapMarker([currentPosition.lng, currentPosition.lat]);
        return;
    }
    
    // 检查高德地图API是否加载
    if (typeof AMap === 'undefined') {
        console.log('高德地图API未加载，使用备用方案');
        showMapFallback();
        return;
    }
    
    try {
        // 创建地图实例
        amap = new AMap.Map('baiduMap', {
            zoom: 16,
            center: [currentPosition.lng, currentPosition.lat],
            viewMode: '2D'
        });
        
        // 添加地图控件
        amap.addControl(new AMap.Scale());
        amap.addControl(new AMap.ToolBar({
            position: 'RT'
        }));
        
        // 创建地理编码器
        AMap.plugin(['AMap.Geocoder', 'AMap.PlaceSearch'], function() {
            mapGeocoder = new AMap.Geocoder({
                radius: 1000,
                extensions: 'all'
            });
            
            placeSearch = new AMap.PlaceSearch({
                pageSize: 5,
                pageIndex: 1,
                city: '全国'
            });
            
            // 获取地址信息
            getAddressFromPoint([currentPosition.lng, currentPosition.lat]);
        });
        
        // 添加当前位置标记
        updateAmapMarker([currentPosition.lng, currentPosition.lat]);
        
        // 绑定点击事件
        amap.on('click', function(e) {
            const lnglat = e.lnglat;
            currentPosition = { lat: lnglat.lat, lng: lnglat.lng };
            updateAmapMarker([lnglat.lng, lnglat.lat]);
            getAddressFromPoint([lnglat.lng, lnglat.lat]);
        });
        
        console.log('高德地图初始化成功');
        
    } catch (e) {
        console.error('高德地图初始化失败:', e);
        showMapFallback();
    }
}

// 更新高德地图标记
function updateAmapMarker(lnglat) {
    if (currentMarker) {
        amap.remove(currentMarker);
    }
    
    // 创建标记
    currentMarker = new AMap.Marker({
        position: lnglat,
        title: '当前位置'
    });
    
    amap.add(currentMarker);
    
    // 添加信息窗口
    const infoWindow = new AMap.InfoWindow({
        content: '<div style="padding:10px;">📍 当前位置<br>点击地图可移动标记</div>',
        offset: new AMap.Pixel(0, -30)
    });
    infoWindow.open(amap, lnglat);
}

// 根据坐标获取地址
function getAddressFromPoint(lnglat) {
    if (!mapGeocoder) return;
    
    mapGeocoder.getAddress(lnglat, function(status, result) {
        if (status === 'complete' && result.regeocode) {
            const address = result.regeocode.formattedAddress;
            const poi = result.regeocode.pois && result.regeocode.pois[0] ? 
                result.regeocode.pois[0].name : '';
            
            // 更新地图信息面板
            document.getElementById('panelRoadName').textContent = poi || address.substring(0, 20);
            document.getElementById('panelRoadStake').textContent = address;
            document.getElementById('panelLng').textContent = lnglat[0].toFixed(6);
            document.getElementById('panelLat').textContent = lnglat[1].toFixed(6);
            document.getElementById('panelAddress').textContent = address;
            
            // 同时更新首页位置信息
            const roadNameEl = document.getElementById('roadName');
            const roadAddressEl = document.getElementById('roadAddress');
            const roadCoordsEl = document.getElementById('roadCoords');
            
            if (roadNameEl) roadNameEl.textContent = `📍 ${poi || address.substring(0, 20)}`;
            if (roadAddressEl) roadAddressEl.textContent = address;
            if (roadCoordsEl) roadCoordsEl.textContent = `${lnglat[1].toFixed(6)}, ${lnglat[0].toFixed(6)}`;
        }
    });
}

// 搜索位置
function searchLocation() {
    const keyword = document.getElementById('mapSearchInput').value.trim();
    if (!keyword) {
        Utils.showToast('请输入搜索关键词');
        return;
    }
    
    if (!amap || !placeSearch) {
        Utils.showToast('地图未加载');
        return;
    }
    
    Utils.showLoading('搜索中...');
    
    placeSearch.search(keyword, function(status, result) {
        Utils.hideLoading();
        if (status === 'complete' && result.info === 'OK' && result.poiList && result.poiList.pois.length > 0) {
            const poi = result.poiList.pois[0];
            const lnglat = [poi.location.lng, poi.location.lat];
            
            currentPosition = { lat: poi.location.lat, lng: poi.location.lng };
            amap.setCenter(lnglat);
            amap.setZoom(16);
            updateAmapMarker(lnglat);
            
            document.getElementById('panelRoadName').textContent = poi.name;
            document.getElementById('panelRoadStake').textContent = poi.address || '';
            document.getElementById('panelLng').textContent = poi.location.lng.toFixed(6);
            document.getElementById('panelLat').textContent = poi.location.lat.toFixed(6);
            document.getElementById('panelAddress').textContent = poi.address || '';
        } else {
            Utils.showToast('未找到相关位置');
        }
    });
}

// 切换地图类型（普通/卫星）
let isSatellite = false;
function toggleMapType() {
    if (!amap) return;
    
    isSatellite = !isSatellite;
    if (isSatellite) {
        amap.setLayers([new AMap.TileLayer.Satellite()]);
        Utils.showToast('已切换到卫星地图');
    } else {
        amap.setLayers([new AMap.TileLayer()]);
        Utils.showToast('已切换到普通地图');
    }
}

// 定位到我的位置
function locateMe() {
    if (!amap) {
        Utils.showToast('地图未加载');
        return;
    }
    
    Utils.showLoading('正在定位...');
    
    // 使用高德地图定位插件
    AMap.plugin('AMap.Geolocation', function() {
        const geolocation = new AMap.Geolocation({
            enableHighAccuracy: true,
            timeout: 10000,
            buttonOffset: new AMap.Pixel(10, 20),
            zoomToAccuracy: true,
            panToLocation: true
        });
        
        amap.addControl(geolocation);
        
        geolocation.getCurrentPosition(function(status, result) {
            Utils.hideLoading();
            if (status === 'complete') {
                const lnglat = [result.position.lng, result.position.lat];
                currentPosition = { lat: result.position.lat, lng: result.position.lng };
                amap.setCenter(lnglat);
                amap.setZoom(18);
                updateAmapMarker(lnglat);
                getAddressFromPoint(lnglat);
                Utils.showToast('定位成功');
            } else {
                Utils.showToast('定位失败: ' + result.message);
            }
        });
    });
}

// 地图备用方案（当高德地图API无法加载时）
function showMapFallback() {
    const mapContainer = document.getElementById('baiduMap');
    if (mapContainer) {
        mapContainer.innerHTML = `
            <div style="width:100%; height:100%; display:flex; align-items:center; justify-content:center; background:#f5f5f5; flex-direction:column;">
                <div style="font-size:64px; margin-bottom:16px;">🗺️</div>
                <p style="color:#666;">地图加载失败</p>
                <p style="color:#999; font-size:14px;">请检查高德地图API Key是否正确配置</p>
                <p style="color:#999; font-size:14px;">当前位置: ${currentPosition.lat.toFixed(4)}, ${currentPosition.lng.toFixed(4)}</p>
            </div>
        `;
    }
}

// ==================== 相机功能 ====================
let currentFacingMode = 'environment'; // 'environment' = 后置, 'user' = 前置
let capturedPhotoData = null;
let isFlashOn = false;

async function showCamera() {
    // 重置相机状态
    resetCameraState();
    
    document.getElementById('cameraPage').classList.add('active');
    
    // 更新水印信息
    updateCameraWatermark();
    
    // 尝试启动相机
    await startCamera();
}

function resetCameraState() {
    // 显示预览区域，隐藏照片预览
    document.getElementById('cameraPreviewArea').style.display = 'block';
    document.getElementById('photoPreviewArea').style.display = 'none';
    document.getElementById('cameraControls').style.display = 'flex';
    document.getElementById('photoControls').style.display = 'none';
    
    capturedPhotoData = null;
}

function updateCameraWatermark() {
    const roadData = Storage.getRoadData();
    const now = new Date();
    const timeStr = `${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')} ${String(now.getHours()).padStart(2,'0')}:${String(now.getMinutes()).padStart(2,'0')}`;
    
    const watermarkText = `${roadData.name} ${roadData.stake}\n${timeStr}\n${currentPosition.lat.toFixed(6)}, ${currentPosition.lng.toFixed(6)}`;
    
    document.getElementById('cameraRoadInfo').textContent = `${roadData.name} ${roadData.stake}`;
    document.getElementById('cameraCoords').textContent = `${currentPosition.lat.toFixed(6)}, ${currentPosition.lng.toFixed(6)}`;
    document.getElementById('watermarkText').textContent = watermarkText;
}

async function startCamera() {
    try {
        // 停止之前的流
        if (currentStream) {
            currentStream.getTracks().forEach(track => track.stop());
        }
        
        const constraints = {
            video: {
                facingMode: currentFacingMode,
                width: { ideal: 1920 },
                height: { ideal: 1080 }
            },
            audio: false
        };
        
        const stream = await navigator.mediaDevices.getUserMedia(constraints);
        currentStream = stream;
        
        const video = document.getElementById('cameraVideo');
        video.srcObject = stream;
        
        // 等待视频准备好
        await new Promise((resolve) => {
            video.onloadedmetadata = () => {
                resolve();
            };
        });
        
        await video.play();
        
    } catch (err) {
        console.error('相机启动失败:', err);
        Utils.showToast('无法访问相机，请检查权限');
        
        // 显示模拟相机界面
        showCameraFallback();
    }
}

function showCameraFallback() {
    const previewArea = document.getElementById('cameraPreviewArea');
    previewArea.innerHTML = `
        <div style="width:100%; height:100%; display:flex; align-items:center; justify-content:center; background:#1a1a1a; color:white; flex-direction:column;">
            <div style="font-size:80px; margin-bottom:20px;">📷</div>
            <p style="font-size:16px; margin-bottom:8px;">相机模拟模式</p>
            <p style="font-size:13px; opacity:0.6;">点击拍照按钮继续体验</p>
            <div style="margin-top:30px; padding:15px 25px; background:rgba(255,255,255,0.1); border-radius:8px; font-size:12px; text-align:center;">
                <div>📍 ${Storage.getRoadData().name}</div>
                <div style="margin-top:5px; opacity:0.7;">${currentPosition.lat.toFixed(4)}, ${currentPosition.lng.toFixed(4)}</div>
            </div>
        </div>
    `;
}

function closeCamera() {
    document.getElementById('cameraPage').classList.remove('active');
    
    if (currentStream) {
        currentStream.getTracks().forEach(track => track.stop());
        currentStream = null;
    }
    
    // 恢复预览区域
    setTimeout(() => {
        resetCameraState();
        const previewArea = document.getElementById('cameraPreviewArea');
        if (previewArea && !document.getElementById('cameraVideo')) {
            previewArea.innerHTML = `
                <video id="cameraVideo" autoplay playsinline muted></video>
                <canvas id="cameraCanvas" style="display: none;"></canvas>
                <div class="camera-overlay">
                    <div class="grid-lines">
                        <div class="grid-line-h"></div>
                        <div class="grid-line-h"></div>
                        <div class="grid-line-v"></div>
                        <div class="grid-line-v"></div>
                    </div>
                    <div class="focus-frame" id="focusFrame"></div>
                    <div class="watermark-preview" id="watermarkPreview">
                        <div class="watermark-text" id="watermarkText"></div>
                    </div>
                </div>
            `;
        }
    }, 300);
}

async function takePhoto() {
    const video = document.getElementById('cameraVideo');
    const canvas = document.getElementById('cameraCanvas');
    
    // 如果没有视频或视频未准备好，使用模拟照片
    if (!video || !video.videoWidth) {
        capturedPhotoData = generateMockPhoto();
        showPhotoPreview();
        return;
    }
    
    // 设置canvas尺寸
    canvas.width = video.videoWidth;
    canvas.height = video.videoHeight;
    
    const ctx = canvas.getContext('2d');
    
    // 绘制视频帧
    ctx.drawImage(video, 0, 0, canvas.width, canvas.height);
    
    // 添加水印
    addWatermarkToCanvas(ctx, canvas.width, canvas.height);
    
    // 获取照片数据
    capturedPhotoData = canvas.toDataURL('image/jpeg', 0.9);
    
    // 显示照片预览
    showPhotoPreview();
}

function addWatermarkToCanvas(ctx, width, height) {
    const roadData = Storage.getRoadData();
    const now = new Date();
    const timeStr = `${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')} ${String(now.getHours()).padStart(2,'0')}:${String(now.getMinutes()).padStart(2,'0')}`;
    
    // 水印背景
    ctx.fillStyle = 'rgba(0, 0, 0, 0.6)';
    ctx.fillRect(20, height - 100, 280, 80);
    
    // 水印文字
    ctx.fillStyle = 'white';
    ctx.font = 'bold 16px Arial';
    ctx.fillText(`${roadData.name} ${roadData.stake}`, 30, height - 75);
    
    ctx.font = '14px Arial';
    ctx.fillText(timeStr, 30, height - 55);
    
    ctx.font = '12px Arial';
    ctx.fillStyle = 'rgba(255, 255, 255, 0.8)';
    ctx.fillText(`${currentPosition.lat.toFixed(6)}, ${currentPosition.lng.toFixed(6)}`, 30, height - 35);
}

function generateMockPhoto() {
    // 生成模拟照片（灰色背景带网格）
    const canvas = document.createElement('canvas');
    canvas.width = 640;
    canvas.height = 480;
    const ctx = canvas.getContext('2d');
    
    // 绘制沥青路面背景
    ctx.fillStyle = '#4a4a4a';
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    
    // 添加一些纹理
    for (let i = 0; i < 1000; i++) {
        ctx.fillStyle = Math.random() > 0.5 ? '#555' : '#404040';
        ctx.fillRect(
            Math.random() * canvas.width,
            Math.random() * canvas.height,
            2, 2
        );
    }
    
    // 绘制一条裂缝
    ctx.strokeStyle = '#222';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(100, 200);
    ctx.lineTo(540, 220);
    ctx.stroke();
    
    // 添加水印
    addWatermarkToCanvas(ctx, canvas.width, canvas.height);
    
    return canvas.toDataURL('image/jpeg', 0.9);
}

function showPhotoPreview() {
    // 隐藏预览区域，显示照片预览
    document.getElementById('cameraPreviewArea').style.display = 'none';
    document.getElementById('photoPreviewArea').style.display = 'block';
    document.getElementById('cameraControls').style.display = 'none';
    document.getElementById('photoControls').style.display = 'flex';
    
    // 显示照片
    document.getElementById('photoPreview').src = capturedPhotoData;
    
    // 添加水印信息到预览区域
    const roadData = Storage.getRoadData();
    const now = new Date();
    document.getElementById('photoWatermark').innerHTML = `
        <div>${roadData.name} ${roadData.stake}</div>
        <div>${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')} ${String(now.getHours()).padStart(2,'0')}:${String(now.getMinutes()).padStart(2,'0')}</div>
        <div>${currentPosition.lat.toFixed(6)}, ${currentPosition.lng.toFixed(6)}</div>
    `;
}

function retakePhoto() {
    resetCameraState();
    startCamera();
}

async function switchCamera() {
    currentFacingMode = currentFacingMode === 'environment' ? 'user' : 'environment';
    await startCamera();
}

function toggleFlash() {
    isFlashOn = !isFlashOn;
    Utils.showToast(isFlashOn ? '闪光灯已开启' : '闪光灯已关闭');
}

function openGallery() {
    // 创建文件输入元素
    const input = document.createElement('input');
    input.type = 'file';
    input.accept = 'image/*';
    input.onchange = (e) => {
        const file = e.target.files[0];
        if (file) {
            const reader = new FileReader();
            reader.onload = (event) => {
                capturedPhotoData = event.target.result;
                showPhotoPreview();
            };
            reader.readAsDataURL(file);
        }
    };
    input.click();
}

// ==================== AI分析功能 ====================
// 专家库 - 病害知识库
const ExpertLibrary = {
    // 图像分类 - 判断是否为道路照片
    imageCategories: {
        road: {
            keywords: ['road', 'pavement', 'asphalt', 'concrete', 'street', 'highway', '路面', '道路', '沥青', '水泥'],
            features: ['gray', 'black', 'texture', 'flat', 'uniform']
        },
        nonRoad: {
            keywords: ['person', 'people', 'face', 'portrait', 'landscape', 'sky', 'mountain', 'water', '人', '脸', '风景', '天空'],
            features: []
        }
    },
    
    // 病害类型库
    diseases: {
        'crack-transverse': {
            name: '横向裂缝',
            category: '裂缝类',
            description: '垂直于行车方向的裂缝，通常由温度收缩或基层反射引起',
            causes: [
                '温度应力导致沥青收缩产生拉应力',
                '下层水泥板接缝反射到面层',
                '荷载疲劳损伤累积'
            ],
            treatment: {
                method: '灌缝处理',
                material: '改性沥青灌缝胶',
                cost: 150,
                urgency: '一般',
                deadline: '建议30天内处理',
                steps: [
                    '清理裂缝内的杂物和灰尘',
                    '使用高压空气吹净裂缝',
                    '加热灌缝胶至适宜温度',
                    '将灌缝胶均匀灌入裂缝',
                    '待灌缝胶冷却固化后开放交通'
                ]
            }
        },
        'crack-longitudinal': {
            name: '纵向裂缝',
            category: '裂缝类',
            description: '平行于行车方向的裂缝',
            causes: [
                '路基不均匀沉降',
                '路面结构层间粘结不良',
                '施工接缝处理不当'
            ],
            treatment: {
                method: '开槽灌缝',
                material: '高粘度改性沥青',
                cost: 180,
                urgency: '中等',
                deadline: '建议15天内处理',
                steps: [
                    '沿裂缝开槽，宽度和深度根据裂缝大小确定',
                    '清除槽内杂物，保持干燥',
                    '涂刷粘结剂',
                    '灌入密封胶并刮平',
                    '养护至完全固化'
                ]
            }
        },
        'crack-mesh': {
            name: '网状裂缝',
            category: '裂缝类',
            description: '纵横交错的裂纹网络，呈龟背状',
            causes: [
                '路面老化，沥青变硬变脆',
                '温度变化频繁',
                '施工质量问题'
            ],
            treatment: {
                method: '局部修补或罩面',
                material: '超薄罩面沥青混凝土',
                cost: 350,
                urgency: '较高',
                deadline: '建议7天内处理',
                steps: [
                    '评估裂缝范围和深度',
                    '铣刨损坏区域',
                    '喷洒粘层油',
                    '铺设新沥青混凝土',
                    '压实并养护'
                ]
            }
        },
        'pothole': {
            name: '坑洞',
            category: '坑洞类',
            description: '路面局部破损形成的凹陷',
            causes: [
                '路面材料老化',
                '水损害',
                '重载车辆反复碾压',
                '施工质量缺陷'
            ],
            treatment: {
                method: '坑洞修补',
                material: '冷补沥青混合料',
                cost: 500,
                urgency: '高',
                deadline: '建议3天内处理',
                steps: [
                    '划定修补范围，切割成矩形',
                    '清除坑洞内松散材料',
                    '涂刷粘层油',
                    '填入沥青混合料',
                    '分层压实至平整'
                ]
            }
        },
        'rut': {
            name: '车辙',
            category: '变形类',
            description: '路面在行车轮迹处产生的纵向凹槽',
            causes: [
                '沥青混合料高温稳定性不足',
                '重载车辆频繁通行',
                '基层强度不足'
            ],
            treatment: {
                method: '车辙填补或铣刨重铺',
                material: '高模量沥青混合料',
                cost: 800,
                urgency: '中等',
                deadline: '建议14天内处理',
                steps: [
                    '测量车辙深度',
                    '铣刨车辙区域',
                    '检查基层状况',
                    '铺设抗车辙沥青混合料',
                    '压实成型'
                ]
            }
        },
        'loose': {
            name: '松散',
            category: '松散类',
            description: '路面集料与沥青粘结力下降，骨料脱落',
            causes: [
                '沥青老化失去粘结力',
                '水损害',
                '施工时沥青用量不足'
            ],
            treatment: {
                method: '封层或罩面',
                material: '稀浆封层或微表处',
                cost: 250,
                urgency: '中等',
                deadline: '建议14天内处理',
                steps: [
                    '清扫路面，清除松散材料',
                    '喷洒乳化沥青',
                    '撒布集料',
                    '碾压成型',
                    '开放交通'
                ]
            }
        }
    },
    
    // 分析图像
    analyzeImage(imageData) {
        // 1. 图像分类 - 判断是否为道路
        const isRoad = this.classifyImage(imageData);
        
        if (!isRoad) {
            return {
                isRoad: false,
                message: '检测到非道路照片，请拍摄道路路面照片',
                suggestion: '请对准道路路面进行拍摄，确保照片中主要显示路面情况'
            };
        }
        
        // 2. 病害识别（模拟）
        const disease = this.detectDisease(imageData);
        
        return {
            isRoad: true,
            ...disease
        };
    },
    
    // 图像分类
    classifyImage(imageData) {
        // 实际应用中这里应该使用TensorFlow.js等机器学习模型
        // 这里使用简化的模拟逻辑
        
        // 分析图像颜色分布
        const img = new Image();
        img.src = imageData;
        
        // 模拟判断：如果照片主要是灰色/黑色，认为是道路
        // 实际应该使用机器学习模型
        return true; // 简化处理，假设都是道路照片
    },
    
    // 病害检测（模拟）
    detectDisease(imageData) {
        // 模拟病害检测结果
        // 实际应用中应该使用训练好的深度学习模型
        
        const diseases = Object.keys(this.diseases);
        const randomDisease = diseases[Math.floor(Math.random() * diseases.length)];
        const diseaseInfo = this.diseases[randomDisease];
        
        const confidence = 0.7 + Math.random() * 0.25;
        
        return {
            diseaseType: randomDisease,
            diseaseName: diseaseInfo.name,
            category: diseaseInfo.category,
            confidence: confidence,
            length: (Math.random() * 5 + 0.5).toFixed(1),
            width: (Math.random() * 10 + 1).toFixed(1),
            severity: confidence > 0.9 ? 'severe' : confidence > 0.8 ? 'medium' : 'light',
            causes: diseaseInfo.causes,
            treatment: diseaseInfo.treatment,
            description: diseaseInfo.description
        };
    }
};

// 分析照片
function analyzePhoto() {
    if (!capturedPhotoData) {
        Utils.showToast('请先拍摄照片');
        return;
    }
    
    Utils.showLoading('AI正在分析...');
    
    // 模拟AI分析过程
    setTimeout(() => {
        // 使用专家库分析
        const analysis = ExpertLibrary.analyzeImage(capturedPhotoData);
        
        Utils.hideLoading();
        
        if (!analysis.isRoad) {
            // 非道路照片
            Utils.showToast(analysis.message);
            if (confirm(analysis.message + '\n\n' + analysis.suggestion + '\n\n是否重新拍摄？')) {
                retakePhoto();
            }
            return;
        }
        
        // 保存分析结果
        currentAnalysis = analysis;
        
        // 关闭相机，显示分析结果
        closeCamera();
        showAnalysis();
        
    }, 2000);
}

// 显示AI分析结果
function showAnalysis() {
    document.getElementById('analysisPage').classList.add('active');
    
    // 显示照片
    const analysisPhoto = document.getElementById('analysisPhoto');
    if (analysisPhoto && capturedPhotoData) {
        analysisPhoto.src = capturedPhotoData;
    }
    
    // 显示分析结果
    const resultList = document.getElementById('aiResultList');
    const confidenceClass = currentAnalysis.confidence > 0.9 ? 'confidence-high' : 
                           currentAnalysis.confidence > 0.8 ? 'confidence-medium' : 'confidence-low';
    
    resultList.innerHTML = `
        <div class="ai-result-item">
            <span class="label">病害类型</span>
            <span class="value">${currentAnalysis.diseaseName}</span>
        </div>
        <div class="ai-result-item">
            <span class="label">病害分类</span>
            <span class="value">${currentAnalysis.category}</span>
        </div>
        <div class="ai-result-item">
            <span class="label">AI置信度</span>
            <span class="value ${confidenceClass}">${(currentAnalysis.confidence * 100).toFixed(1)}%</span>
        </div>
        <div class="ai-result-item">
            <span class="label">病害长度</span>
            <span class="value">${currentAnalysis.length} 米</span>
        </div>
        <div class="ai-result-item">
            <span class="label">病害宽度</span>
            <span class="value">${currentAnalysis.width} 毫米</span>
        </div>
        <div class="ai-result-item">
            <span class="label">严重程度</span>
            <span class="value ${currentAnalysis.severity}">${Utils.getSeverityName(currentAnalysis.severity)}</span>
        </div>
    `;
    
    // 显示原因
    const causeList = document.getElementById('causeList');
    causeList.innerHTML = currentAnalysis.causes.map(cause => 
        `<div class="cause-item">${cause}</div>`
    ).join('');
    
    // 显示治理建议
    const treatmentInfo = document.getElementById('treatmentInfo');
    treatmentInfo.innerHTML = `
        <div class="info-row">
            <span class="label">推荐方案</span>
            <span class="value">${currentAnalysis.treatment.method}</span>
        </div>
        <div class="info-row">
            <span class="label">材料建议</span>
            <span class="value">${currentAnalysis.treatment.material}</span>
        </div>
        <div class="info-row">
            <span class="label">预计费用</span>
            <span class="value">¥${currentAnalysis.treatment.cost}/延米</span>
        </div>
        <div class="info-row">
            <span class="label">紧急程度</span>
            <span class="value">${currentAnalysis.treatment.urgency}</span>
        </div>
        <div class="urgency-notice">${currentAnalysis.treatment.deadline}</div>
        <div class="treatment-steps">
            <h4>施工步骤:</h4>
            ${currentAnalysis.treatment.steps.map((step, i) => `
                <div class="step-item">
                    <span class="step-number">${i + 1}</span>
                    <span class="step-text">${step}</span>
                </div>
            `).join('')}
        </div>
    `;
    
    // 绑定芯片选择事件
    document.querySelectorAll('#diseaseTypeChips .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#diseaseTypeChips .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
        });
    });
    
    document.querySelectorAll('#severityChips .chip').forEach(chip => {
        chip.addEventListener('click', () => {
            document.querySelectorAll('#severityChips .chip').forEach(c => c.classList.remove('active'));
            chip.classList.add('active');
        });
    });
}

function closeAnalysis() {
    document.getElementById('analysisPage').classList.remove('active');
}

function saveInspection() {
    const roadData = Storage.getRoadData();
    const selectedDiseaseChip = document.querySelector('#diseaseTypeChips .chip.active');
    const selectedSeverityChip = document.querySelector('#severityChips .chip.active');
    const note = document.getElementById('inspectionNote').value;
    
    const inspection = {
        id: Utils.generateId(),
        userId: currentUser.id,
        roadCode: roadData.code,
        roadName: roadData.name,
        stake: roadData.stake,
        latitude: currentPosition.lat,
        longitude: currentPosition.lng,
        diseaseType: selectedDiseaseChip ? selectedDiseaseChip.dataset.type : 'crack-transverse',
        severity: selectedSeverityChip ? selectedSeverityChip.dataset.severity : 'medium',
        note: note,
        photo: null,
        synced: false,
        date: Utils.formatDate(),
        time: Utils.formatDateTime()
    };
    
    Storage.addInspection(inspection);
    
    Utils.showToast('巡检记录已保存');
    closeAnalysis();
    HomePage.updateStats();
}

// ==================== 记录页面 ====================
const RecordsPage = {
    currentFilter: 'all',
    
    load() {
        this.updateStats();
        this.renderList();
        this.bindEvents();
    },
    
    updateStats() {
        const inspections = Storage.getInspections();
        const synced = inspections.filter(i => i.synced).length;
        const pending = inspections.filter(i => !i.synced).length;
        
        document.getElementById('recordsTotal').textContent = inspections.length;
        document.getElementById('recordsSynced').textContent = synced;
        document.getElementById('recordsPending').textContent = pending;
        document.getElementById('syncBadge').textContent = pending;
    },
    
    renderList() {
        let inspections = Storage.getInspections();
        
        if (this.currentFilter !== 'all') {
            inspections = inspections.filter(i => {
                if (this.currentFilter === 'crack') return i.diseaseType.includes('crack');
                if (this.currentFilter === 'pothole') return i.diseaseType === 'pothole';
                return !i.diseaseType.includes('crack') && i.diseaseType !== 'pothole';
            });
        }
        
        const container = document.getElementById('recordsList');
        
        if (inspections.length === 0) {
            container.innerHTML = '<div class="empty-state">暂无记录</div>';
            return;
        }
        
        container.innerHTML = inspections.map(item => this.createRecordHTML(item)).join('');
    },
    
    createRecordHTML(item) {
        const severityClass = item.severity;
        const syncStatus = item.synced ? 
            '<span class="sync-status">✓ 已同步</span>' : 
            '<span class="sync-status pending">⟳ 待同步</span>';
        
        return `
            <div class="record-item" onclick="viewInspection('${item.id}')">
                <div class="photo">🖼️</div>
                <div class="info">
                    <div class="header">
                        <h4>${item.roadName} ${item.stake}</h4>
                        <span class="badge ${severityClass}">${Utils.getSeverityName(item.severity)}</span>
                    </div>
                    <div class="type">${Utils.getDiseaseTypeName(item.diseaseType)}</div>
                    <div class="footer">
                        <span class="time">${item.time}</span>
                        ${syncStatus}
                    </div>
                </div>
            </div>
        `;
    },
    
    bindEvents() {
        document.querySelectorAll('.filter-btn').forEach(btn => {
            btn.addEventListener('click', (e) => {
                document.querySelectorAll('.filter-btn').forEach(b => b.classList.remove('active'));
                e.target.classList.add('active');
                this.currentFilter = e.target.dataset.filter;
                this.renderList();
            });
        });
    }
};

// ==================== 个人中心页面 ====================
const ProfilePage = {
    updateStats() {
        const inspections = Storage.getInspections().filter(i => i.userId === currentUser.id);
        const today = new Date();
        const monthStart = new Date(today.getFullYear(), today.getMonth(), 1);
        
        const monthCount = inspections.filter(i => new Date(i.date) >= monthStart).length;
        const workDays = new Set(inspections.map(i => i.date)).size;
        
        document.getElementById('profileMonthCount').textContent = monthCount;
        document.getElementById('profileTotalCount').textContent = inspections.length;
        document.getElementById('profileWorkDays').textContent = workDays;
    }
};

// ==================== 其他功能 ====================
function syncData() {
    Utils.showLoading('正在同步...');
    
    setTimeout(() => {
        const inspections = Storage.getInspections();
        inspections.forEach(i => i.synced = true);
        Storage.saveInspections(inspections);
        
        Utils.hideLoading();
        Utils.showToast('同步完成');
        RecordsPage.updateStats();
        RecordsPage.renderList();
    }, 1500);
}

function viewInspection(id) {
    Utils.showToast('查看详情功能开发中');
}

function showRoadDetail() {
    Utils.showToast('道路详情功能开发中');
}

function editProfile() {
    const newName = prompt('请输入新的用户名:', currentUser.username);
    if (newName && newName.trim()) {
        currentUser.username = newName.trim();
        Storage.saveCurrentUser(currentUser);
        
        const users = Storage.getUsers();
        const userIndex = users.findIndex(u => u.id === currentUser.id);
        if (userIndex >= 0) {
            users[userIndex] = currentUser;
            Storage.saveUsers(users);
        }
        
        UserSystem.updateUserInfo();
        Utils.showToast('资料已更新');
    }
}

function changePassword() {
    const oldPass = prompt('请输入原密码:');
    if (oldPass !== currentUser.password) {
        Utils.showToast('原密码错误');
        return;
    }
    
    const newPass = prompt('请输入新密码:');
    if (newPass && newPass.length >= 6) {
        currentUser.password = newPass;
        Storage.saveCurrentUser(currentUser);
        
        const users = Storage.getUsers();
        const userIndex = users.findIndex(u => u.id === currentUser.id);
        if (userIndex >= 0) {
            users[userIndex] = currentUser;
            Storage.saveUsers(users);
        }
        
        Utils.showToast('密码已修改');
    } else {
        Utils.showToast('密码长度不能少于6位');
    }
}

function showNotifications() {
    Utils.showToast('暂无新消息');
}

function showOfflineData() {
    Utils.showToast('离线数据管理功能开发中');
}

function showOfflineMap() {
    Utils.showToast('离线地图功能开发中');
}

function showHelp() {
    alert('使用帮助:\n\n1. 点击"快速巡检"进行拍照\n2. AI会自动分析病害类型\n3. 可以手动修正分析结果\n4. 巡检记录会自动保存\n5. 有网络时会自动同步');
}

function showFeedback() {
    const feedback = prompt('请输入您的意见和建议:');
    if (feedback) {
        Utils.showToast('感谢您的反馈！');
    }
}

function showAbout() {
    alert('道路养护智能巡检APP\n\n版本: 1.0.0\n开发者: alan.chen@avanfresca.com\n\n让道路巡检更智能、更高效');
}

function logout() {
    UserSystem.logout();
}

// ==================== 权限管理 ====================
const ADMIN_PHONE = '13601974715';

const PermissionManager = {
    // 检查是否为管理员
    isAdmin(user) {
        return user && user.phone === ADMIN_PHONE;
    },
    
    // 显示/隐藏管理员菜单
    updateAdminMenu() {
        const adminMenu = document.getElementById('adminMenu');
        if (adminMenu) {
            if (this.isAdmin(currentUser)) {
                adminMenu.style.display = 'block';
            } else {
                adminMenu.style.display = 'none';
            }
        }
    }
};

// ==================== 后台管理功能 ====================
function showAdminPanel() {
    document.getElementById('adminPage').classList.add('active');
    loadAdminInspections();
}

function switchAdminTab(tab) {
    document.querySelectorAll('.admin-tab').forEach(t => t.classList.remove('active'));
    document.querySelectorAll('.admin-panel').forEach(p => p.classList.remove('active'));
    
    document.querySelector(`.admin-tab[data-tab="${tab}"]`).classList.add('active');
    document.getElementById(`admin${tab.charAt(0).toUpperCase() + tab.slice(1)}Panel`).classList.add('active');
    
    if (tab === 'inspections') loadAdminInspections();
    if (tab === 'users') loadAdminUsers();
    if (tab === 'stats') loadAdminStats();
}

// 加载巡检记录（管理后台）
function loadAdminInspections() {
    const inspections = Storage.getInspections();
    const tbody = document.querySelector('#adminInspectionsTable tbody');
    
    if (inspections.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" style="text-align:center; padding:40px;">暂无巡检记录</td></tr>';
        return;
    }
    
    tbody.innerHTML = inspections.map(item => {
        const user = Storage.getUsers().find(u => u.id === item.userId);
        const userName = user ? user.username : '未知用户';
        
        return `
            <tr>
                <td>${item.time}</td>
                <td>${item.roadName} ${item.stake}</td>
                <td>${Utils.getDiseaseTypeName(item.diseaseType)}</td>
                <td>${userName}</td>
                <td>${item.synced ? '✓ 已同步' : '⟳ 待同步'}</td>
                <td class="action-btns">
                    <button class="view-btn" onclick="viewInspectionDetail('${item.id}')">查看</button>
                    <button class="process-btn" onclick="processInspection('${item.id}')">处理</button>
                </td>
            </tr>
        `;
    }).join('');
}

// 搜索巡检记录
function searchAdminInspections() {
    const keyword = document.getElementById('adminSearchInput').value.trim().toLowerCase();
    if (!keyword) {
        loadAdminInspections();
        return;
    }
    
    const inspections = Storage.getInspections().filter(item => {
        const user = Storage.getUsers().find(u => u.id === item.userId);
        const userName = user ? user.username : '';
        
        return item.roadName.toLowerCase().includes(keyword) ||
               item.stake.toLowerCase().includes(keyword) ||
               Utils.getDiseaseTypeName(item.diseaseType).includes(keyword) ||
               userName.toLowerCase().includes(keyword);
    });
    
    const tbody = document.querySelector('#adminInspectionsTable tbody');
    
    if (inspections.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" style="text-align:center; padding:40px;">未找到匹配记录</td></tr>';
        return;
    }
    
    tbody.innerHTML = inspections.map(item => {
        const user = Storage.getUsers().find(u => u.id === item.userId);
        const userName = user ? user.username : '未知用户';
        
        return `
            <tr>
                <td>${item.time}</td>
                <td>${item.roadName} ${item.stake}</td>
                <td>${Utils.getDiseaseTypeName(item.diseaseType)}</td>
                <td>${userName}</td>
                <td>${item.synced ? '✓ 已同步' : '⟳ 待同步'}</td>
                <td class="action-btns">
                    <button class="view-btn" onclick="viewInspectionDetail('${item.id}')">查看</button>
                    <button class="process-btn" onclick="processInspection('${item.id}')">处理</button>
                </td>
            </tr>
        `;
    }).join('');
}

// 导出巡检记录
function exportInspections() {
    const inspections = Storage.getInspections();
    
    // 生成CSV内容
    let csv = '时间,道路,桩号,病害类型,严重程度,上报人,经度,纬度,备注\n';
    
    inspections.forEach(item => {
        const user = Storage.getUsers().find(u => u.id === item.userId);
        const userName = user ? user.username : '未知';
        
        csv += `${item.time},${item.roadName},${item.stake},${Utils.getDiseaseTypeName(item.diseaseType)},${Utils.getSeverityName(item.severity)},${userName},${item.longitude},${item.latitude},"${item.note || ''}"\n`;
    });
    
    // 下载CSV文件
    const blob = new Blob(['\ufeff' + csv], { type: 'text/csv;charset=utf-8;' });
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `巡检记录_${Utils.formatDate()}.csv`;
    link.click();
    
    Utils.showToast('导出成功');
}

// 查看巡检详情
function viewInspectionDetail(id) {
    const inspection = Storage.getInspections().find(i => i.id === id);
    if (!inspection) return;
    
    const user = Storage.getUsers().find(u => u.id === inspection.userId);
    const userName = user ? user.username : '未知用户';
    
    document.getElementById('inspectionDetailBody').innerHTML = `
        <div class="detail-row">
            <span class="label">上报时间:</span>
            <span class="value">${inspection.time}</span>
        </div>
        <div class="detail-row">
            <span class="label">道路名称:</span>
            <span class="value">${inspection.roadName}</span>
        </div>
        <div class="detail-row">
            <span class="label">桩号:</span>
            <span class="value">${inspection.stake}</span>
        </div>
        <div class="detail-row">
            <span class="label">病害类型:</span>
            <span class="value">${Utils.getDiseaseTypeName(inspection.diseaseType)}</span>
        </div>
        <div class="detail-row">
            <span class="label">严重程度:</span>
            <span class="value">${Utils.getSeverityName(inspection.severity)}</span>
        </div>
        <div class="detail-row">
            <span class="label">上报人:</span>
            <span class="value">${userName}</span>
        </div>
        <div class="detail-row">
            <span class="label">坐标:</span>
            <span class="value">${inspection.latitude.toFixed(6)}, ${inspection.longitude.toFixed(6)}</span>
        </div>
        <div class="detail-row">
            <span class="label">备注:</span>
            <span class="value">${inspection.note || '无'}</span>
        </div>
    `;
    
    document.getElementById('inspectionDetailModal').classList.add('active');
}

// 处理巡检
function processInspection(id) {
    const inspection = Storage.getInspections().find(i => i.id === id);
    if (inspection) {
        inspection.synced = true;
        inspection.processedAt = new Date().toISOString();
        inspection.processedBy = currentUser.id;
        
        const inspections = Storage.getInspections();
        const index = inspections.findIndex(i => i.id === id);
        if (index >= 0) {
            inspections[index] = inspection;
            Storage.saveInspections(inspections);
        }
        
        Utils.showToast('已标记为已处理');
        loadAdminInspections();
    }
}

// 关闭弹窗
function closeModal() {
    document.getElementById('inspectionDetailModal').classList.remove('active');
}

// 专家库管理
function showExpertLibrary() {
    document.getElementById('adminPage').classList.add('active');
    switchAdminTab('expert');
}

function showDiseaseLibrary(category) {
    document.querySelector('.expert-categories').style.display = 'none';
    document.getElementById('expertDetail').style.display = 'block';
    
    const titles = {
        'crack': '裂缝类病害',
        'pothole': '坑洞类病害',
        'deformation': '变形类病害',
        'loose': '松散类病害'
    };
    
    document.getElementById('expertDetailTitle').textContent = titles[category] || '病害详情';
    
    // 获取该分类的病害
    const diseases = Object.entries(ExpertLibrary.diseases)
        .filter(([key, value]) => {
            if (category === 'crack') return value.category === '裂缝类';
            if (category === 'pothole') return value.category === '坑洞类';
            if (category === 'deformation') return value.category === '变形类';
            if (category === 'loose') return value.category === '松散类';
            return false;
        });
    
    document.getElementById('expertContent').innerHTML = diseases.map(([key, disease]) => `
        <div class="disease-item">
            <h4>${disease.name}</h4>
            <div class="description">${disease.description}</div>
            <div class="treatment">
                <strong>处理方法:</strong> ${disease.treatment.method}<br>
                <strong>材料:</strong> ${disease.treatment.material}<br>
                <strong>费用:</strong> ¥${disease.treatment.cost}/延米
            </div>
        </div>
    `).join('');
}

function hideExpertDetail() {
    document.querySelector('.expert-categories').style.display = 'grid';
    document.getElementById('expertDetail').style.display = 'none';
}

// 用户管理
function showUserManagement() {
    document.getElementById('adminPage').classList.add('active');
    switchAdminTab('users');
}

function loadAdminUsers() {
    const users = Storage.getUsers();
    const tbody = document.querySelector('#adminUsersTable tbody');
    
    if (users.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" style="text-align:center; padding:40px;">暂无用户</td></tr>';
        return;
    }
    
    tbody.innerHTML = users.map(user => {
        const inspections = Storage.getInspections().filter(i => i.userId === user.id);
        const isAdmin = PermissionManager.isAdmin(user);
        
        return `
            <tr>
                <td>${user.username}</td>
                <td>${user.phone}</td>
                <td>${user.unitName}</td>
                <td>${isAdmin ? '👑 管理员' : '👤 用户'}</td>
                <td>${inspections.length}</td>
                <td class="action-btns">
                    <button class="view-btn" onclick="viewUserDetail('${user.id}')">查看</button>
                    ${!isAdmin ? `<button class="process-btn" onclick="deleteUser('${user.id}')">删除</button>` : ''}
                </td>
            </tr>
        `;
    }).join('');
}

function searchUsers() {
    const keyword = document.getElementById('userSearchInput').value.trim().toLowerCase();
    if (!keyword) {
        loadAdminUsers();
        return;
    }
    
    const users = Storage.getUsers().filter(user => 
        user.username.toLowerCase().includes(keyword) ||
        user.phone.includes(keyword)
    );
    
    const tbody = document.querySelector('#adminUsersTable tbody');
    
    if (users.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" style="text-align:center; padding:40px;">未找到匹配用户</td></tr>';
        return;
    }
    
    tbody.innerHTML = users.map(user => {
        const inspections = Storage.getInspections().filter(i => i.userId === user.id);
        const isAdmin = PermissionManager.isAdmin(user);
        
        return `
            <tr>
                <td>${user.username}</td>
                <td>${user.phone}</td>
                <td>${user.unitName}</td>
                <td>${isAdmin ? '👑 管理员' : '👤 用户'}</td>
                <td>${inspections.length}</td>
                <td class="action-btns">
                    <button class="view-btn" onclick="viewUserDetail('${user.id}')">查看</button>
                    ${!isAdmin ? `<button class="process-btn" onclick="deleteUser('${user.id}')">删除</button>` : ''}
                </td>
            </tr>
        `;
    }).join('');
}

function addUser() {
    const username = prompt('请输入用户名:');
    if (!username) return;
    
    const phone = prompt('请输入手机号:');
    if (!phone) return;
    
    const unit = prompt('请输入单位代码 (shanghai/jiangsu/anhui/other):', 'shanghai');
    if (!unit) return;
    
    const password = prompt('请输入密码:');
    if (!password || password.length < 6) {
        Utils.showToast('密码长度不能少于6位');
        return;
    }
    
    const users = Storage.getUsers();
    
    if (users.find(u => u.phone === phone)) {
        Utils.showToast('该手机号已注册');
        return;
    }
    
    const newUser = {
        id: Utils.generateId(),
        username,
        phone,
        unit,
        unitName: Utils.getUnitName(unit),
        password,
        createdAt: new Date().toISOString(),
        avatar: '👤'
    };
    
    users.push(newUser);
    Storage.saveUsers(users);
    
    Utils.showToast('用户添加成功');
    loadAdminUsers();
}

function viewUserDetail(userId) {
    const user = Storage.getUsers().find(u => u.id === userId);
    if (!user) return;
    
    const inspections = Storage.getInspections().filter(i => i.userId === userId);
    
    alert(`用户详情:

用户名: ${user.username}
手机号: ${user.phone}
单位: ${user.unitName}
注册时间: ${new Date(user.createdAt).toLocaleString()}
巡检次数: ${inspections.length}`);
}

function deleteUser(userId) {
    if (!confirm('确定要删除该用户吗？此操作不可恢复！')) return;
    
    const user = Storage.getUsers().find(u => u.id === userId);
    if (PermissionManager.isAdmin(user)) {
        Utils.showToast('不能删除管理员账号');
        return;
    }
    
    let users = Storage.getUsers();
    users = users.filter(u => u.id !== userId);
    Storage.saveUsers(users);
    
    Utils.showToast('用户已删除');
    loadAdminUsers();
}

// 数据统计
function showDataExport() {
    document.getElementById('adminPage').classList.add('active');
    switchAdminTab('stats');
}

function loadAdminStats() {
    const inspections = Storage.getInspections();
    const users = Storage.getUsers();
    
    // 总巡检数
    document.getElementById('statsTotalInspections').textContent = inspections.length;
    
    // 总用户数
    document.getElementById('statsTotalUsers').textContent = users.length;
    
    // 本月巡检
    const today = new Date();
    const monthStart = new Date(today.getFullYear(), today.getMonth(), 1);
    const thisMonth = inspections.filter(i => new Date(i.date) >= monthStart).length;
    document.getElementById('statsThisMonth').textContent = thisMonth;
    
    // 待处理
    const pending = inspections.filter(i => !i.synced).length;
    document.getElementById('statsPending').textContent = pending;
    
    // 病害类型分布
    const diseaseStats = {};
    inspections.forEach(i => {
        const type = Utils.getDiseaseTypeName(i.diseaseType);
        diseaseStats[type] = (diseaseStats[type] || 0) + 1;
    });
    
    const diseaseChart = document.getElementById('diseaseChart');
    if (diseaseChart) {
        const total = inspections.length;
        diseaseChart.innerHTML = Object.entries(diseaseStats)
            .sort((a, b) => b[1] - a[1])
            .slice(0, 5)
            .map(([type, count]) => {
                const percent = total > 0 ? (count / total * 100).toFixed(1) : 0;
                return `
                    <div style="display:flex; align-items:center; margin-bottom:8px;">
                        <span style="width:80px; font-size:12px;">${type}</span>
                        <div style="flex:1; height:20px; background:#e8e8e8; border-radius:4px; overflow:hidden;">
                            <div style="width:${percent}%; height:100%; background:var(--primary-color);"></div>
                        </div>
                        <span style="width:50px; text-align:right; font-size:12px;">${count}</span>
                    </div>
                `;
            }).join('') || '<div style="text-align:center; color:#999;">暂无数据</div>';
    }
    
    // 巡检趋势（最近7天）
    const trendChart = document.getElementById('trendChart');
    if (trendChart) {
        const last7Days = [];
        for (let i = 6; i >= 0; i--) {
            const date = new Date();
            date.setDate(date.getDate() - i);
            const dateStr = Utils.formatDate(date);
            const count = inspections.filter(item => item.date === dateStr).length;
            last7Days.push({ date: dateStr.slice(5), count });
        }
        
        const maxCount = Math.max(...last7Days.map(d => d.count), 1);
        
        trendChart.innerHTML = `
            <div style="display:flex; align-items:flex-end; justify-content:space-around; height:100%; padding:10px;">
                ${last7Days.map(d => `
                    <div style="display:flex; flex-direction:column; align-items:center;">
                        <div style="width:30px; background:var(--primary-color); border-radius:4px 4px 0 0;" 
                             style="height:${(d.count / maxCount * 120)}px;"></div>
                        <span style="font-size:10px; margin-top:5px;">${d.date}</span>
                        <span style="font-size:10px; color:#999;">${d.count}</span>
                    </div>
                `).join('')}
            </div>
        `;
    }
}

// ==================== 初始化 ====================
document.addEventListener('DOMContentLoaded', () => {
    UserSystem.init();
});
