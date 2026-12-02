-- ============================================================================
-- FILE: 04_views_roles.sql (PHAN A - NGAY 1: PHAN QUYEN RBAC & APP_POOL)
-- ============================================================================

-- 1. Tao 4 Group Role (NOLOGIN), Login User app_pool (NOINHERIT) & cap quyen CONNECT dong theo DB hien tai
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_phucvu')  THEN CREATE ROLE role_phucvu  NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_bep')     THEN CREATE ROLE role_bep     NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_thungan') THEN CREATE ROLE role_thungan NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_quanly')  THEN CREATE ROLE role_quanly  NOLOGIN; END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_pool') THEN
        CREATE ROLE app_pool LOGIN PASSWORD 'MatKhauPool@123' NOINHERIT;
    ELSE
        ALTER ROLE app_pool LOGIN PASSWORD 'MatKhauPool@123' NOINHERIT;
    END IF;

    EXECUTE format('GRANT CONNECT ON DATABASE %I TO app_pool', current_database());
END
$$;

GRANT role_phucvu, role_bep, role_thungan, role_quanly TO app_pool;

-- 2. Thu hoi toan bo quyen mac dinh tren schema public de lam sach
REVOKE ALL ON SCHEMA public FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;

GRANT USAGE ON SCHEMA public TO role_phucvu, role_bep, role_thungan, role_quanly;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public
    TO role_phucvu, role_bep, role_thungan, role_quanly;

-- 3. Cap quyen toi thieu tren 9 bang cho tung Role (Security Invoker; khong mo pin_hash cho nhan vien)
-- 3.1. role_phucvu
GRANT SELECT ON danh_muc, mon_an, ban, phieu_goi_mon, chi_tiet_goi_mon TO role_phucvu;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_phucvu;
GRANT INSERT, UPDATE ON phieu_goi_mon, chi_tiet_goi_mon TO role_phucvu;
GRANT UPDATE ON ban TO role_phucvu;
GRANT INSERT ON nhat_ky_thao_tac TO role_phucvu;

-- 3.2. role_bep
GRANT SELECT ON danh_muc, mon_an, ban, phieu_goi_mon, chi_tiet_goi_mon TO role_bep;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_bep;
GRANT UPDATE ON chi_tiet_goi_mon TO role_bep;
GRANT INSERT ON nhat_ky_thao_tac TO role_bep;

-- 3.3. role_thungan
GRANT SELECT ON danh_muc, mon_an, ban, phieu_goi_mon, chi_tiet_goi_mon, hoa_don, chi_tiet_hoa_don TO role_thungan;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_thungan;
GRANT INSERT ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac TO role_thungan;
GRANT UPDATE ON chi_tiet_goi_mon, phieu_goi_mon, ban TO role_thungan;

-- 3.4. role_quanly
GRANT SELECT ON ALL TABLES IN SCHEMA public TO role_quanly;
GRANT INSERT, UPDATE ON ban, danh_muc, mon_an, nhan_vien TO role_quanly;
GRANT INSERT, UPDATE ON chi_tiet_goi_mon, phieu_goi_mon TO role_quanly;
GRANT INSERT ON nhat_ky_thao_tac TO role_quanly;

-- 4. Khoa quyen goi ham xac thuc PIN
REVOKE EXECUTE ON FUNCTION fn_xac_thuc_pin_quan_ly(INT, TEXT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
GRANT EXECUTE ON FUNCTION fn_xac_thuc_pin_quan_ly(INT, TEXT)
    TO role_phucvu, role_bep, role_thungan, role_quanly;