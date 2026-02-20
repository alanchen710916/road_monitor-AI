-- ============================================================
-- 道路养护智能巡检APP数据库初始化脚本
-- 数据库: PostgreSQL 14+ with PostGIS 3.0+
-- 执行方式: psql -U postgres -f database_init.sql
-- ============================================================

-- 创建数据库
DROP DATABASE IF EXISTS road_maintenance_db;
CREATE DATABASE road_maintenance_db 
    WITH ENCODING = 'UTF8' 
    LC_COLLATE = 'zh_CN.UTF-8' 
    LC_CTYPE = 'zh_CN.UTF-8';

-- 连接数据库
\c road_maintenance_db;

-- 启用PostGIS扩展
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- 创建schema
CREATE SCHEMA IF NOT EXISTS road_data;
SET search_path TO road_data, public;

-- ============================================================
-- 1. 道路主表
-- ============================================================
CREATE TABLE road (
    road_id VARCHAR(32) PRIMARY KEY,
    road_code VARCHAR(20) NOT NULL,
    road_name VARCHAR(100) NOT NULL,
    road_alias VARCHAR(200),
    road_type VARCHAR(20) NOT NULL CHECK (road_type IN ('NATIONAL_HIGHWAY', 'MUNICIPAL', 'RURAL', 'EXPRESSWAY', 'OTHER')),
    road_level VARCHAR(20) CHECK (road_level IN ('EXPRESSWAY', 'ARTERIAL', 'COLLECTOR', 'LOCAL', 'HIGHWAY_CLASS1', 'HIGHWAY_CLASS2', 'HIGHWAY_CLASS3', 'HIGHWAY_CLASS4')),
    admin_province VARCHAR(50),
    admin_city VARCHAR(50),
    admin_district VARCHAR(50),
    admin_dept VARCHAR(100),
    start_point VARCHAR(100),
    end_point VARCHAR(100),
    total_length DECIMAL(10, 3),
    design_speed INTEGER,
    lane_count INTEGER,
    pavement_type VARCHAR(50),
    build_date DATE,
    rebuild_date DATE,
    status VARCHAR(20) DEFAULT 'ACTIVE',
    data_source VARCHAR(50),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    geometry GEOMETRY(LINESTRING, 4326),
    
    CONSTRAINT uk_road_code UNIQUE (road_code)
);

CREATE INDEX idx_road_code ON road(road_code);
CREATE INDEX idx_road_type ON road(road_type);
CREATE INDEX idx_road_level ON road(road_level);
CREATE INDEX idx_road_admin_dept ON road(admin_dept);
CREATE INDEX idx_road_admin_district ON road(admin_district);
CREATE INDEX idx_road_geometry ON road USING GIST(geometry);
CREATE INDEX idx_road_name_trgm ON road USING GIN(road_name gin_trgm_ops);

COMMENT ON TABLE road IS '道路主表';
COMMENT ON COLUMN road.road_id IS '道路ID，主键';
COMMENT ON COLUMN road.road_code IS '道路编码，如G104、S123等';
COMMENT ON COLUMN road.road_name IS '道路名称';
COMMENT ON COLUMN road.road_type IS '道路类型：国省干线/市政道路/农村公路/高速公路';
COMMENT ON COLUMN road.road_level IS '道路等级';
COMMENT ON COLUMN road.total_length IS '总长度(公里)';
COMMENT ON COLUMN road.geometry IS '道路中心线几何';

-- ============================================================
-- 2. 道路路段表
-- ============================================================
CREATE TABLE road_section (
    section_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id) ON DELETE CASCADE,
    section_code VARCHAR(32),
    section_name VARCHAR(100),
    start_mileage DECIMAL(10, 3) NOT NULL,
    end_mileage DECIMAL(10, 3) NOT NULL,
    length DECIMAL(10, 3),
    direction VARCHAR(10) CHECK (direction IN ('上行', '下行', '双向')),
    lane_count INTEGER,
    lane_width DECIMAL(5, 2),
    shoulder_width DECIMAL(5, 2),
    median_width DECIMAL(5, 2),
    pavement_structure VARCHAR(200),
    surface_layer VARCHAR(50),
    middle_layer VARCHAR(50),
    bottom_layer VARCHAR(50),
    base_course VARCHAR(50),
    subbase VARCHAR(50),
    build_date DATE,
    last_maintain_date DATE,
    pci DECIMAL(5, 2),
    rqi DECIMAL(5, 2),
    rdi DECIMAL(5, 2),
    pssi DECIMAL(5, 2),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    geometry GEOMETRY(LINESTRING, 4326),
    
    CONSTRAINT chk_mileage CHECK (end_mileage > start_mileage)
);

CREATE INDEX idx_section_road ON road_section(road_id);
CREATE INDEX idx_section_code ON road_section(section_code);
CREATE INDEX idx_section_mileage ON road_section(road_id, start_mileage, end_mileage);
CREATE INDEX idx_section_status ON road_section(status);
CREATE INDEX idx_section_geometry ON road_section USING GIST(geometry);
CREATE INDEX idx_section_geom_gist ON road_section USING GIST(geometry);

COMMENT ON TABLE road_section IS '道路路段表';
COMMENT ON COLUMN road_section.section_id IS '路段ID，主键';
COMMENT ON COLUMN road_section.road_id IS '所属道路ID';
COMMENT ON COLUMN road_section.start_mileage IS '起点桩号';
COMMENT ON COLUMN road_section.end_mileage IS '终点桩号';
COMMENT ON COLUMN road_section.pci IS '路面状况指数(0-100)';
COMMENT ON COLUMN road_section.rqi IS '行驶质量指数(0-100)';
COMMENT ON COLUMN road_section.rdi IS '车辙深度指数(0-100)';
COMMENT ON COLUMN road_section.pssi IS '结构强度指数(0-100)';

-- ============================================================
-- 3. 道路档案表
-- ============================================================
CREATE TABLE road_archive (
    archive_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id) ON DELETE CASCADE,
    
    -- 建设信息
    build_date DATE,
    build_unit VARCHAR(100),
    design_unit VARCHAR(100),
    construction_unit VARCHAR(100),
    supervision_unit VARCHAR(100),
    investment DECIMAL(15, 2),
    contract_period INTEGER,
    actual_period INTEGER,
    quality_grade VARCHAR(20),
    
    -- 设计信息
    design_speed INTEGER,
    design_axle_load VARCHAR(20),
    design_traffic_volume INTEGER,
    lane_count INTEGER,
    lane_width DECIMAL(5, 2),
    cross_slope DECIMAL(5, 2),
    longitudinal_slope DECIMAL(5, 2),
    min_curve_radius DECIMAL(10, 2),
    max_longitudinal_slope DECIMAL(5, 2),
    
    -- 路面信息
    structure_type VARCHAR(50),
    surface_layer VARCHAR(50),
    surface_thickness DECIMAL(5, 1),
    middle_layer VARCHAR(50),
    middle_thickness DECIMAL(5, 1),
    bottom_layer VARCHAR(50),
    bottom_thickness DECIMAL(5, 1),
    base_course VARCHAR(50),
    base_thickness DECIMAL(5, 1),
    subbase VARCHAR(50),
    subbase_thickness DECIMAL(5, 1),
    
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT uk_archive_road UNIQUE (road_id)
);

CREATE INDEX idx_archive_road ON road_archive(road_id);
CREATE INDEX idx_archive_build_date ON road_archive(build_date);

COMMENT ON TABLE road_archive IS '道路档案表';

-- ============================================================
-- 4. 养护记录表
-- ============================================================
CREATE TABLE maintain_record (
    record_id VARCHAR(32) PRIMARY KEY,
    archive_id VARCHAR(32) REFERENCES road_archive(archive_id),
    section_id VARCHAR(32) REFERENCES road_section(section_id),
    maintain_date DATE NOT NULL,
    maintain_type VARCHAR(30) CHECK (maintain_type IN ('DAILY', 'MINOR_REPAIR', 'MEDIUM_REPAIR', 'MAJOR_REPAIR', 'REHABILITATION', 'PREVENTIVE', 'EMERGENCY')),
    maintain_content VARCHAR(500),
    start_mileage DECIMAL(10, 3),
    end_mileage DECIMAL(10, 3),
    length DECIMAL(10, 3),
    area DECIMAL(10, 2),
    maintain_unit VARCHAR(100),
    cost DECIMAL(12, 2),
    supervision_unit VARCHAR(100),
    quality_grade VARCHAR(20),
    before_pci DECIMAL(5, 2),
    after_pci DECIMAL(5, 2),
    photos TEXT,
    remark VARCHAR(500),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_maintain_archive ON maintain_record(archive_id);
CREATE INDEX idx_maintain_section ON maintain_record(section_id);
CREATE INDEX idx_maintain_date ON maintain_record(maintain_date);
CREATE INDEX idx_maintain_type ON maintain_record(maintain_type);

COMMENT ON TABLE maintain_record IS '养护记录表';

-- ============================================================
-- 5. 病害记录表
-- ============================================================
CREATE TABLE disease (
    disease_id VARCHAR(32) PRIMARY KEY,
    section_id VARCHAR(32) NOT NULL REFERENCES road_section(section_id),
    disease_code VARCHAR(32),
    disease_type VARCHAR(30) NOT NULL CHECK (disease_type IN ('CRACK_ALLIGATOR', 'CRACK_BLOCK', 'CRACK_LONGITUDINAL', 'CRACK_TRANSVERSE', 'DEFORMATION_RUTTING', 'DEFORMATION_WAVE', 'DEFORMATION_SINKING', 'SURFACE_LOOSENING', 'SURFACE_POTHOLE', 'SURFACE_BLEEDING', 'SURFACE_POLISHING', 'SURFACE_PATCHING', 'OTHER')),
    disease_name VARCHAR(50),
    severity VARCHAR(10) CHECK (severity IN ('LIGHT', 'MEDIUM', 'SEVERE')),
    start_mileage DECIMAL(10, 3),
    end_mileage DECIMAL(10, 3),
    lane_position VARCHAR(20),
    area DECIMAL(10, 2),
    length DECIMAL(10, 2),
    width DECIMAL(5, 2),
    depth DECIMAL(5, 2),
    quantity DECIMAL(10, 2),
    unit VARCHAR(10),
    discover_date DATE NOT NULL,
    discoverer VARCHAR(50),
    discover_method VARCHAR(20),
    description VARCHAR(500),
    cause_analysis VARCHAR(500),
    suggestion VARCHAR(500),
    status VARCHAR(20) DEFAULT 'DISCOVERED' CHECK (status IN ('DISCOVERED', 'REPORTED', 'ASSIGNED', 'PROCESSING', 'REPAIRED', 'VERIFIED', 'CLOSED')),
    repair_date DATE,
    repair_method VARCHAR(100),
    repair_cost DECIMAL(12, 2),
    repair_unit VARCHAR(100),
    longitude DECIMAL(12, 8),
    latitude DECIMAL(12, 8),
    photos TEXT,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    geometry GEOMETRY(POINT, 4326)
);

CREATE INDEX idx_disease_section ON disease(section_id);
CREATE INDEX idx_disease_type ON disease(disease_type);
CREATE INDEX idx_disease_severity ON disease(severity);
CREATE INDEX idx_disease_discover_date ON disease(discover_date);
CREATE INDEX idx_disease_status ON disease(status);
CREATE INDEX idx_disease_geometry ON disease USING GIST(geometry);

COMMENT ON TABLE disease IS '病害记录表';
COMMENT ON COLUMN disease.disease_type IS '病害类型';
COMMENT ON COLUMN disease.severity IS '严重程度：轻度/中度/重度';
COMMENT ON COLUMN disease.status IS '状态：已发现/已上报/已分派/处理中/已修复/已验收/已关闭';

-- ============================================================
-- 6. 养护单位表
-- ============================================================
CREATE TABLE maintain_unit (
    unit_id VARCHAR(32) PRIMARY KEY,
    unit_code VARCHAR(32),
    unit_name VARCHAR(100) NOT NULL,
    unit_type VARCHAR(20) CHECK (unit_type IN ('ADMIN', 'MAINTAIN', 'SUPERVISION', 'CONSTRUCTION')),
    province VARCHAR(50),
    city VARCHAR(50),
    district VARCHAR(50),
    address VARCHAR(200),
    contact_person VARCHAR(50),
    contact_phone VARCHAR(20),
    emergency_phone VARCHAR(20),
    email VARCHAR(100),
    qualification_level VARCHAR(20),
    business_scope VARCHAR(500),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_unit_type ON maintain_unit(unit_type);
CREATE INDEX idx_unit_district ON maintain_unit(province, city, district);

COMMENT ON TABLE maintain_unit IS '养护单位表';

-- ============================================================
-- 7. 道路与养护单位关联表
-- ============================================================
CREATE TABLE road_maintain_unit (
    id SERIAL PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id) ON DELETE CASCADE,
    unit_id VARCHAR(32) NOT NULL REFERENCES maintain_unit(unit_id),
    unit_role VARCHAR(20) NOT NULL CHECK (unit_role IN ('ADMIN', 'MAINTAIN', 'SUPERVISION')),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20) DEFAULT 'ACTIVE',
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT uk_road_unit_role UNIQUE (road_id, unit_id, unit_role)
);

CREATE INDEX idx_rmu_road ON road_maintain_unit(road_id);
CREATE INDEX idx_rmu_unit ON road_maintain_unit(unit_id);

-- ============================================================
-- 8. 交通量记录表
-- ============================================================
CREATE TABLE traffic_record (
    record_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id),
    section_id VARCHAR(32) REFERENCES road_section(section_id),
    record_date DATE NOT NULL,
    station_name VARCHAR(100),
    station_mileage DECIMAL(10, 3),
    vehicle_count INTEGER,
    small_car_count INTEGER,
    medium_car_count INTEGER,
    large_car_count INTEGER,
    heavy_truck_count INTEGER,
    adt DECIMAL(10, 2),
    aadt DECIMAL(10, 2),
    growth_rate DECIMAL(5, 2),
    congestion_index DECIMAL(5, 2),
    data_source VARCHAR(50),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_traffic_road ON traffic_record(road_id);
CREATE INDEX idx_traffic_section ON traffic_record(section_id);
CREATE INDEX idx_traffic_date ON traffic_record(record_date);

COMMENT ON TABLE traffic_record IS '交通量记录表';

-- ============================================================
-- 9. 检测记录表
-- ============================================================
CREATE TABLE inspection_record (
    record_id VARCHAR(32) PRIMARY KEY,
    road_id VARCHAR(32) NOT NULL REFERENCES road(road_id),
    section_id VARCHAR(32) REFERENCES road_section(section_id),
    inspect_date DATE NOT NULL,
    inspect_type VARCHAR(20) CHECK (inspect_type IN ('ROUTINE', 'SPECIAL', 'EMERGENCY')),
    inspect_unit VARCHAR(100),
    inspect_method VARCHAR(50),
    pci DECIMAL(5, 2),
    rqi DECIMAL(5, 2),
    rdi DECIMAL(5, 2),
    pssi DECIMAL(5, 2),
    sri DECIMAL(5, 2),
    pbi DECIMAL(5, 2),
    sci DECIMAL(5, 2),
    tci DECIMAL(5, 2),
    mqi DECIMAL(5, 2),
    overall_grade VARCHAR(10),
    report_file VARCHAR(200),
    remark VARCHAR(500),
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_inspection_road ON inspection_record(road_id);
CREATE INDEX idx_inspection_section ON inspection_record(section_id);
CREATE INDEX idx_inspection_date ON inspection_record(inspect_date);

COMMENT ON TABLE inspection_record IS '检测记录表';
COMMENT ON COLUMN inspection_record.mqi IS '公路技术状况指数(0-100)';

-- ============================================================
-- 10. 用户表
-- ============================================================
CREATE TABLE app_user (
    user_id VARCHAR(32) PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(100) NOT NULL,
    real_name VARCHAR(50),
    phone VARCHAR(20),
    email VARCHAR(100),
    id_card VARCHAR(18),
    department VARCHAR(100),
    unit_id VARCHAR(32) REFERENCES maintain_unit(unit_id),
    role VARCHAR(20) CHECK (role IN ('ADMIN', 'INSPECTOR', 'MAINTAINER', 'SUPERVISOR', 'VIEWER')),
    status VARCHAR(20) DEFAULT 'ACTIVE',
    last_login_time TIMESTAMP,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    update_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_user_unit ON app_user(unit_id);
CREATE INDEX idx_user_role ON app_user(role);

-- ============================================================
-- 11. 操作日志表
-- ============================================================
CREATE TABLE operation_log (
    log_id BIGSERIAL PRIMARY KEY,
    user_id VARCHAR(32) REFERENCES app_user(user_id),
    operation_type VARCHAR(50) NOT NULL,
    operation_desc VARCHAR(200),
    target_table VARCHAR(50),
    target_id VARCHAR(32),
    old_value TEXT,
    new_value TEXT,
    ip_address VARCHAR(50),
    device_info VARCHAR(200),
    operation_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_log_user ON operation_log(user_id);
CREATE INDEX idx_log_type ON operation_log(operation_type);
CREATE INDEX idx_log_time ON operation_log(operation_time);

-- ============================================================
-- 12. 同步日志表
-- ============================================================
CREATE TABLE sync_log (
    log_id BIGSERIAL PRIMARY KEY,
    data_source VARCHAR(50) NOT NULL,
    sync_time TIMESTAMP NOT NULL,
    status VARCHAR(20),
    inserted_count INTEGER DEFAULT 0,
    updated_count INTEGER DEFAULT 0,
    error_message TEXT,
    create_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_sync_data_source ON sync_log(data_source);
CREATE INDEX idx_sync_time ON sync_log(sync_time);

-- ============================================================
-- 创建触发器函数：自动更新update_time
-- ============================================================
CREATE OR REPLACE FUNCTION update_update_time()
RETURNS TRIGGER AS $$
BEGIN
    NEW.update_time = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 为需要自动更新update_time的表创建触发器
CREATE TRIGGER trg_road_update_time BEFORE UPDATE ON road
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_road_section_update_time BEFORE UPDATE ON road_section
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_road_archive_update_time BEFORE UPDATE ON road_archive
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_disease_update_time BEFORE UPDATE ON disease
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_maintain_unit_update_time BEFORE UPDATE ON maintain_unit
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

CREATE TRIGGER trg_app_user_update_time BEFORE UPDATE ON app_user
    FOR EACH ROW EXECUTE FUNCTION update_update_time();

-- ============================================================
-- 创建空间查询函数
-- ============================================================

-- 函数：根据经纬度查询最近路段
CREATE OR REPLACE FUNCTION find_nearest_section(
    p_lng DECIMAL(12, 8),
    p_lat DECIMAL(12, 8),
    p_radius INTEGER DEFAULT 100
)
RETURNS TABLE (
    section_id VARCHAR,
    road_id VARCHAR,
    road_code VARCHAR,
    road_name VARCHAR,
    start_mileage DECIMAL,
    end_mileage DECIMAL,
    direction VARCHAR,
    distance DECIMAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.section_id,
        s.road_id,
        r.road_code,
        r.road_name,
        s.start_mileage,
        s.end_mileage,
        s.direction,
        ST_Distance(
            s.geometry::geography,
            ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography
        )::DECIMAL as distance
    FROM road_section s
    JOIN road r ON s.road_id = r.road_id
    WHERE ST_DWithin(
        s.geometry::geography,
        ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography,
        p_radius
    )
    ORDER BY distance
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- 函数：根据桩号查询位置
CREATE OR REPLACE FUNCTION get_location_by_mileage(
    p_road_code VARCHAR,
    p_mileage DECIMAL
)
RETURNS TABLE (
    longitude DECIMAL,
    latitude DECIMAL,
    section_id VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ST_X(ST_LineInterpolatePoint(s.geometry, 
            (p_mileage - s.start_mileage) / (s.end_mileage - s.start_mileage)
        ))::DECIMAL,
        ST_Y(ST_LineInterpolatePoint(s.geometry, 
            (p_mileage - s.start_mileage) / (s.end_mileage - s.start_mileage)
        ))::DECIMAL,
        s.section_id
    FROM road_section s
    JOIN road r ON s.road_id = r.road_id
    WHERE r.road_code = p_road_code
      AND s.start_mileage <= p_mileage
      AND s.end_mileage >= p_mileage
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- ============================================================
-- 插入测试数据
-- ============================================================

-- 插入测试道路
INSERT INTO road (road_id, road_code, road_name, road_type, road_level, admin_province, admin_city, admin_district, total_length, lane_count, design_speed, status)
VALUES 
('R001', 'G104', '京福线', 'NATIONAL_HIGHWAY', 'HIGHWAY_CLASS1', '江苏省', '南京市', '鼓楼区', 125.6, 4, 80, 'ACTIVE'),
('R002', 'S001', '南京绕城公路', 'NATIONAL_HIGHWAY', 'HIGHWAY_CLASS1', '江苏省', '南京市', '栖霞区', 80.5, 6, 100, 'ACTIVE'),
('R003', '市政001', '中山北路', 'MUNICIPAL', 'ARTERIAL', '江苏省', '南京市', '鼓楼区', 3.2, 6, 60, 'ACTIVE');

-- 插入测试路段
INSERT INTO road_section (section_id, road_id, section_code, section_name, start_mileage, end_mileage, length, direction, lane_count, pci, rqi, status)
VALUES 
('S001', 'R001', 'SEC001', 'G104南京段K0-K10', 0, 10, 10, '上行', 4, 85.5, 88.2, 'ACTIVE'),
('S002', 'R001', 'SEC002', 'G104南京段K10-K20', 10, 20, 10, '上行', 4, 82.3, 85.6, 'ACTIVE'),
('S003', 'R003', 'SEC003', '中山北路鼓楼段', 0, 3.2, 3.2, '双向', 6, 90.1, 92.5, 'ACTIVE');

-- 插入测试养护单位
INSERT INTO maintain_unit (unit_id, unit_code, unit_name, unit_type, province, city, district, contact_person, contact_phone)
VALUES 
('U001', 'UNIT001', '南京市公路事业发展中心', 'ADMIN', '江苏省', '南京市', '鼓楼区', '张三', '025-12345678'),
('U002', 'UNIT002', '南京市市政设施管理局', 'ADMIN', '江苏省', '南京市', '玄武区', '李四', '025-87654321'),
('U003', 'UNIT003', 'XX养护工程有限公司', 'MAINTAIN', '江苏省', '南京市', '建邺区', '王五', '025-11223344');

-- 插入测试用户
INSERT INTO app_user (user_id, username, password, real_name, phone, department, unit_id, role, status)
VALUES 
('USER001', 'inspector1', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', '巡检员张三', '13800138001', '养护科', 'U001', 'INSPECTOR', 'ACTIVE'),
('USER002', 'admin1', '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy', '管理员李四', '13800138002', '信息科', 'U001', 'ADMIN', 'ACTIVE');

-- ============================================================
-- 权限设置
-- ============================================================

-- 创建只读角色
DROP ROLE IF EXISTS road_readonly;
CREATE ROLE road_readonly;
GRANT USAGE ON SCHEMA road_data TO road_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA road_data TO road_readonly;

-- 创建读写角色
DROP ROLE IF EXISTS road_readwrite;
CREATE ROLE road_readwrite;
GRANT USAGE ON SCHEMA road_data TO road_readwrite;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA road_data TO road_readwrite;

-- 创建管理员角色
DROP ROLE IF EXISTS road_admin;
CREATE ROLE road_admin;
GRANT ALL PRIVILEGES ON SCHEMA road_data TO road_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA road_data TO road_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA road_data TO road_admin;

-- ============================================================
-- 查询优化统计信息
-- ============================================================
ANALYZE road;
ANALYZE road_section;
ANALYZE disease;

-- ============================================================
-- 初始化完成
-- ============================================================
SELECT '数据库初始化完成！' AS message;
