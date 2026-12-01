-- ============================================================================
-- FILE: 00_day1_roles_and_helpers.sql (Chay bang user postgres tren nhahang_db)
-- MUC DICH: Khoi tao app_pool (NOINHERIT), 4 Role, ham dang nhap, ghi log loi
--           va 4 tai khoan mau de TV2 test khung ASP.NET 3 lop trong Ngay 1
-- ============================================================================

-- 1. Tao 4 Group Role (NOLOGIN) va 1 Login Role app_pool (NOINHERIT)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_phucvu')  THEN CREATE ROLE role_phucvu  NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_bep')     THEN CREATE ROLE role_bep     NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_thungan') THEN CREATE ROLE role_thungan NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_quanly')  THEN CREATE ROLE role_quanly  NOLOGIN; END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_pool') THEN
        CREATE ROLE app_pool LOGIN PASSWORD 'AppPool@2026' NOINHERIT;
    END IF;
END $$;

-- Gan app_pool lam thanh vien cua 4 role (nhung vi NOINHERIT nen phai SET LOCAL ROLE moi co quyen)
GRANT role_phucvu, role_bep, role_thungan, role_quanly TO app_pool;

-- Cap quyen ket noi database & truy cap schema public
GRANT CONNECT ON DATABASE nhahang_db TO app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
GRANT USAGE ON SCHEMA public TO app_pool, role_phucvu, role_bep, role_thungan, role_quanly;

-- 2. View mau cho Bep (de test phan quyen that trong Ngay 1)
CREATE OR REPLACE VIEW vw_man_hinh_bep AS
SELECT
    ct.ma_ct,
    ct.ma_phieu,
    b.ten_ban,
    m.ten_mon,
    ct.so_luong,
    ct.trang_thai,
    ct.ghi_chu,
    ct.thoi_gian_goi
FROM chi_tiet_goi_mon ct
JOIN phieu_goi_mon p ON p.ma_phieu = ct.ma_phieu
JOIN ban b           ON b.ma_ban = p.ma_ban
JOIN mon_an m        ON m.ma_mon = ct.ma_mon
WHERE m.can_che_bien = TRUE
  AND ct.trang_thai IN ('CHO_CHE_BIEN', 'DANG_CHE_BIEN')
ORDER BY ct.thoi_gian_goi ASC;

-- Chi cap quyen xem Man hinh Bep cho role_bep va role_quanly (KHONG cap cho role_phucvu!)
REVOKE ALL ON vw_man_hinh_bep FROM PUBLIC, app_pool, role_phucvu, role_thungan;
GRANT SELECT ON vw_man_hinh_bep TO role_bep, role_quanly;

-- Cap quyen doc/ghi co ban cho role_quanly (phuc vu EF Core CRUD danh muc)
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA public TO role_quanly;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO role_quanly;
REVOKE UPDATE, DELETE ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac FROM role_quanly;

-- 3. Ham dang nhap (SECURITY DEFINER de app_pool goi duoc truoc khi co JWT)
CREATE OR REPLACE FUNCTION fn_dang_nhap(p_tai_khoan VARCHAR, p_mat_khau TEXT)
RETURNS TABLE (
    ma_nv   INT,
    ho_ten  VARCHAR,
    vai_tro VARCHAR
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    RETURN QUERY
    SELECT nv.ma_nv, nv.ho_ten, nv.vai_tro
    FROM nhan_vien nv
    WHERE nv.tai_khoan = p_tai_khoan
      AND nv.is_active = TRUE
      AND nv.mat_khau_hash = crypt(p_mat_khau, nv.mat_khau_hash);
END;
$$;

REVOKE ALL ON FUNCTION fn_dang_nhap(VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_dang_nhap(VARCHAR, TEXT) TO app_pool;

-- 4. Thu tuc ghi nhat ky that bai (Chay o Transaction doc lap thu 2 - Nhanh D)
CREATE OR REPLACE PROCEDURE sp_ghi_nhat_ky_that_bai(
    p_bang      VARCHAR,
    p_ma_bg     INT,
    p_hanh_dong VARCHAR,
    p_chi_tiet  TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_ma_nv   INT;
    v_db_role VARCHAR(100);
BEGIN
    v_ma_nv   := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    v_db_role := COALESCE(NULLIF(current_setting('app.db_role', true), ''), current_user);

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        ma_nv_thuc_hien, db_user, chi_tiet
    )
    VALUES (
        p_bang, p_ma_bg, p_hanh_dong, 'THAT_BAI',
        v_ma_nv, v_db_role, p_chi_tiet
    );
END;
$$;

REVOKE ALL ON PROCEDURE sp_ghi_nhat_ky_that_bai(VARCHAR, INT, VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_ghi_nhat_ky_that_bai(VARCHAR, INT, VARCHAR, TEXT) TO app_pool;

-- 5. Nap 4 nhan vien mau de test Login ngay (Mat khau deu la '123456', PIN Quan ly la '9999')
INSERT INTO nhan_vien (ho_ten, tai_khoan, mat_khau_hash, pin_hash, vai_tro)
VALUES
    (N'Nguyễn Văn An',  'pv_an',     crypt('123456', gen_salt('bf')), NULL,                           'PHUC_VU'),
    (N'Trần Văn Cường', 'bep_cuong', crypt('123456', gen_salt('bf')), NULL,                           'BEP'),
    (N'Lê Thị Bình',    'tn_binh',   crypt('123456', gen_salt('bf')), NULL,                           'THU_NGAN'),
    (N'Phạm Thị Chi',   'ql_chi',    crypt('123456', gen_salt('bf')), crypt('9999', gen_salt('bf')),  'QUAN_LY')
ON CONFLICT (tai_khoan) DO NOTHING;