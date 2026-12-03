-- ============================================================================
-- FILE: 04_views_roles.sql (TONG HOP & CHOT PHAN QUYEN RBAC TOAN HE THONG)
-- CHAY: Sau 01_schema_tables, 00_day1_roles_and_helpers, 02_common_functions,
--       03a_sp_pos, 03b_sp_bep, 03c_sp_thungan
-- ============================================================================

-- 1. Dam bao 4 Group Role (NOLOGIN), Login User app_pool (NOINHERIT) & quyen CONNECT
--    LUU Y: Giu dung mat khau 'AppPool@2026' khop 00_day1_roles_and_helpers.sql & appsettings.json
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_phucvu')  THEN CREATE ROLE role_phucvu  NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_bep')     THEN CREATE ROLE role_bep     NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_thungan') THEN CREATE ROLE role_thungan NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_quanly')  THEN CREATE ROLE role_quanly  NOLOGIN; END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_pool') THEN
        CREATE ROLE app_pool LOGIN PASSWORD 'AppPool@2026' NOINHERIT;
    ELSE
        ALTER ROLE app_pool LOGIN NOINHERIT;
    END IF;

    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I TO app_pool, role_phucvu, role_bep, role_thungan, role_quanly',
        current_database()
    );
END
$$;

GRANT role_phucvu, role_bep, role_thungan, role_quanly TO app_pool;

-- 2. Lam sach quyen Schema / Table / View / Sequence va cap lai dung chuan RBAC
--    (KHONG anh huong quyen EXECUTE tren FUNCTION/PROCEDURE da cap o 00, 03a, 03b, 03c)
REVOKE ALL ON SCHEMA public FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;

-- BAT BUOC cap USAGE ON SCHEMA public cho ca app_pool (de goi fn_dang_nhap & sp_ghi_nhat_ky_that_bai)
GRANT USAGE ON SCHEMA public TO app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public
    TO role_phucvu, role_bep, role_thungan, role_quanly;

-- 3. Cap quyen toi thieu tren 9 bang cho tung Role (Security Invoker; khong mo pin_hash cho nhan vien)
-- 3.1. role_phucvu
GRANT SELECT ON danh_muc, mon_an, ban, phieu_goi_mon, chi_tiet_goi_mon TO role_phucvu;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_phucvu;
GRANT INSERT, UPDATE ON phieu_goi_mon, chi_tiet_goi_mon TO role_phucvu;
REVOKE UPDATE ON ban FROM role_phucvu;
GRANT UPDATE (trang_thai) ON ban TO role_phucvu;
GRANT INSERT ON nhat_ky_thao_tac TO role_phucvu;

-- 3.2. role_bep
GRANT SELECT ON danh_muc, mon_an, ban, phieu_goi_mon, chi_tiet_goi_mon TO role_bep;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_bep;
GRANT UPDATE (trang_thai) ON phieu_goi_mon TO role_bep; -- Bat buoc cho SELECT ... FOR UPDATE trong SP Bep
GRANT UPDATE (trang_thai, thoi_gian_bat_dau_nau, thoi_gian_hoan_thanh) ON chi_tiet_goi_mon TO role_bep;
GRANT INSERT ON nhat_ky_thao_tac TO role_bep;

-- 3.3. role_thungan
GRANT SELECT ON danh_muc, mon_an, ban, phieu_goi_mon, chi_tiet_goi_mon, hoa_don, chi_tiet_hoa_don TO role_thungan;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_thungan;
GRANT INSERT ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac TO role_thungan;
GRANT UPDATE ON chi_tiet_goi_mon, phieu_goi_mon TO role_thungan;
REVOKE UPDATE ON ban FROM role_thungan;
GRANT UPDATE (trang_thai) ON ban TO role_thungan;
REVOKE UPDATE, DELETE ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac FROM role_thungan;

-- 3.4. role_quanly
GRANT SELECT ON ALL TABLES IN SCHEMA public TO role_quanly;
GRANT INSERT, UPDATE ON ban, danh_muc, mon_an, nhan_vien TO role_quanly;
GRANT INSERT, UPDATE ON chi_tiet_goi_mon, phieu_goi_mon TO role_quanly;
GRANT INSERT ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac TO role_quanly;
REVOKE UPDATE, DELETE ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac FROM role_quanly;

-- 4. Khang dinh lai quyen tren 3 Views (vi REVOKE ALL ON ALL TABLES cung thu hoi quyen tren View)
REVOKE ALL ON vw_man_hinh_bep FROM PUBLIC, app_pool, role_phucvu, role_thungan;
GRANT SELECT ON vw_man_hinh_bep TO role_bep, role_quanly;

REVOKE ALL ON vw_top_mon_ban_chay, vw_bao_cao_hao_hut_theo_ly_do
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan;
GRANT SELECT ON vw_top_mon_ban_chay, vw_bao_cao_hao_hut_theo_ly_do TO role_quanly;

-- 5. Khang dinh lai quyen tren 2 ham he thong cua app_pool & ham xac thuc PIN
REVOKE ALL ON FUNCTION fn_dang_nhap(VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_dang_nhap(VARCHAR, TEXT) TO app_pool;

REVOKE ALL ON PROCEDURE sp_ghi_nhat_ky_that_bai(VARCHAR, INT, VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_ghi_nhat_ky_that_bai(VARCHAR, INT, VARCHAR, TEXT) TO app_pool;

REVOKE ALL ON FUNCTION fn_xac_thuc_pin_quan_ly(INT, TEXT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
GRANT EXECUTE ON FUNCTION fn_xac_thuc_pin_quan_ly(INT, TEXT)
    TO role_phucvu, role_bep, role_thungan, role_quanly;