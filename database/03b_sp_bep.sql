-- ============================================================================
-- PROJECT: HE THONG QUAN LY DAT MON TAI NHA HANG (GOI B1 - 9 BANG)
-- FILE:    03b_sp_bep.sql
-- OWNER:   Thanh vien 2 (Leader) - Phan he Bep, May trang thai & Ngoai le PIN
-- CHAY:    Chay bang user postgres tren database nhahang_db
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. HAM TAM XAC THUC PIN QUAN LY (H2)
-- TODO: Khi merge Chot 2, giu 1 ban duy nhat trong file cua TV1
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_xac_thuc_pin_quan_ly(
    p_ma_nv INT,
    p_pin   TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_pin_hash TEXT;
BEGIN
    IF p_ma_nv IS NULL OR p_pin IS NULL OR LENGTH(TRIM(p_pin)) = 0 THEN
        RETURN FALSE;
    END IF;

    SELECT pin_hash
    INTO v_pin_hash
    FROM nhan_vien
    WHERE ma_nv = p_ma_nv
      AND vai_tro = 'QUAN_LY'
      AND is_active = TRUE;

    IF v_pin_hash IS NULL THEN
        RETURN FALSE;
    END IF;

    RETURN (v_pin_hash = crypt(p_pin, v_pin_hash));
END;
$$;

-- ----------------------------------------------------------------------------
-- 2. VIEW MAN HINH BEP (KDS) - Chi loc mon can_che_bien = TRUE
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- 3. TRIGGER 1: KHOA MAY TRANG THAI MON AN (trg_ctgm_may_trang_thai)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tfn_ctgm_may_trang_thai()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_can_che_bien BOOLEAN;
    v_la_quan_ly   BOOLEAN;
BEGIN
    -- Neu khong doi trang_thai (VD: TV3 gan ma_hd khi thanh toan hoac TV1 giam SL) -> cho qua
    IF NEW.trang_thai IS NOT DISTINCT FROM OLD.trang_thai THEN
        RETURN NEW;
    END IF;

    -- 1. Chan chuyen doi tu trang thai ket thuc
    IF OLD.trang_thai IN ('DA_HUY', 'HUY_HAO_HUT') THEN
        RAISE EXCEPTION 'Không thể thay đổi trạng thái của món đã hủy (%).', OLD.trang_thai
            USING ERRCODE = 'P0001';
    END IF;

    -- 2. Chan doi trang thai khi mon da duoc thanh toan tren hoa don
    IF OLD.ma_hd IS NOT NULL THEN
        RAISE EXCEPTION 'Món đã thanh toán trên hóa đơn #%, không thể thay đổi trạng thái.', OLD.ma_hd
            USING ERRCODE = 'P0001';
    END IF;

    SELECT can_che_bien INTO v_can_che_bien
    FROM mon_an
    WHERE ma_mon = OLD.ma_mon;

    -- 3. Kiem tra duong chuyen hop le theo tung trang thai cu
    IF OLD.trang_thai = 'CHO_CHE_BIEN' THEN
        IF NEW.trang_thai = 'DA_LEN_MON' AND v_can_che_bien = TRUE THEN
            RAISE EXCEPTION 'Món cần chế biến không được chuyển trực tiếp từ CHO_CHE_BIEN sang DA_LEN_MON.'
                USING ERRCODE = 'P0001';
        ELSIF NEW.trang_thai NOT IN ('DANG_CHE_BIEN', 'DA_HUY') THEN
            RAISE EXCEPTION 'Chuyển trạng thái không hợp lệ từ % sang %.', OLD.trang_thai, NEW.trang_thai
                USING ERRCODE = 'P0001';
        END IF;

    ELSIF OLD.trang_thai = 'DANG_CHE_BIEN' THEN
        IF NEW.trang_thai NOT IN ('DA_LEN_MON', 'HUY_HAO_HUT') THEN
            RAISE EXCEPTION 'Món đang chế biến chỉ được chuyển sang DA_LEN_MON hoặc HUY_HAO_HUT (có Quản lý duyệt).'
                USING ERRCODE = 'P0001';
        END IF;

    ELSIF OLD.trang_thai = 'DA_LEN_MON' THEN
        -- Mon khong che bien (Khan uot) chua thanh toan van cho phep huy thuong -> DA_HUY
        IF NEW.trang_thai = 'DA_HUY' AND v_can_che_bien = FALSE THEN
            RETURN NEW;
        ELSIF NEW.trang_thai <> 'HUY_HAO_HUT' THEN
            RAISE EXCEPTION 'Món đã lên bàn chỉ được hủy ngoại lệ sang HUY_HAO_HUT (có Quản lý duyệt).'
                USING ERRCODE = 'P0001';
        END IF;
    END IF;

    -- 4. Neu chuyen sang HUY_HAO_HUT: bat buoc co ma_nv_duyet la QUAN_LY dang hoat dong + ma_ly_do
    IF NEW.trang_thai = 'HUY_HAO_HUT' THEN
        IF NEW.ma_nv_duyet IS NULL OR NEW.ma_ly_do IS NULL THEN
            RAISE EXCEPTION 'Hủy ngoại lệ (HUY_HAO_HUT) bắt buộc có người duyệt Quản lý và mã lý do.'
                USING ERRCODE = 'P0001';
        END IF;

        SELECT EXISTS (
            SELECT 1 FROM nhan_vien
            WHERE ma_nv = NEW.ma_nv_duyet
              AND vai_tro = 'QUAN_LY'
              AND is_active = TRUE
        ) INTO v_la_quan_ly;

        IF NOT v_la_quan_ly THEN
            RAISE EXCEPTION 'Người duyệt #% không có vai trò QUAN_LY đang hoạt động.', NEW.ma_nv_duyet
                USING ERRCODE = 'P0001';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_ctgm_may_trang_thai ON chi_tiet_goi_mon;
CREATE TRIGGER trg_ctgm_may_trang_thai
    BEFORE UPDATE ON chi_tiet_goi_mon
    FOR EACH ROW
    EXECUTE FUNCTION tfn_ctgm_may_trang_thai();

-- ----------------------------------------------------------------------------
-- 4. TRIGGER 2: BAO VE AUDIT LOG BAT BIEN (trg_nhat_ky_bat_bien)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION tfn_nhat_ky_bat_bien()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Bảng nhat_ky_thao_tac là bất biến, cấm thực hiện %.', TG_OP
        USING ERRCODE = 'P0001';
END;
$$;

DROP TRIGGER IF EXISTS trg_nhat_ky_bat_bien ON nhat_ky_thao_tac;
CREATE TRIGGER trg_nhat_ky_bat_bien
    BEFORE UPDATE OR DELETE ON nhat_ky_thao_tac
    FOR EACH ROW
    EXECUTE FUNCTION tfn_nhat_ky_bat_bien();

-- ----------------------------------------------------------------------------
-- 5. SP 1: BEP NHAN NAU (CHO_CHE_BIEN -> DANG_CHE_BIEN)
-- Thu tu khoa chuan H1: phieu_goi_mon -> chi_tiet_goi_mon
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_bep_nhan_nau(
    p_ma_ct INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_phieu       INT;
    v_trang_thai_pgm VARCHAR(20);
    v_ct             RECORD;
    v_ma_nv          INT;
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;

    -- Doc ma_phieu khong khoa
    SELECT ma_phieu INTO v_ma_phieu
    FROM chi_tiet_goi_mon
    WHERE ma_ct = p_ma_ct;

    IF v_ma_phieu IS NULL THEN
        RAISE EXCEPTION 'Không tìm thấy dòng chi tiết gọi món #%.', p_ma_ct USING ERRCODE = 'P0001';
    END IF;

    -- Khoa theo dung thu tu H1: phieu_goi_mon -> chi_tiet_goi_mon
    SELECT trang_thai INTO v_trang_thai_pgm
    FROM phieu_goi_mon
    WHERE ma_phieu = v_ma_phieu
    FOR UPDATE;

    IF v_trang_thai_pgm <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phiếu #% đã đóng (%), bếp không thể nhận nấu.', v_ma_phieu, v_trang_thai_pgm
            USING ERRCODE = 'P0001';
    END IF;

    SELECT ct.ma_ct, ct.trang_thai, ct.ma_mon, m.can_che_bien, m.ten_mon
    INTO v_ct
    FROM chi_tiet_goi_mon ct
    JOIN mon_an m ON m.ma_mon = ct.ma_mon
    WHERE ct.ma_ct = p_ma_ct
    FOR UPDATE OF ct;

    IF v_ct.can_che_bien = FALSE THEN
        RAISE EXCEPTION 'Món "%" không cần chế biến, không thuộc luồng bếp.', v_ct.ten_mon
            USING ERRCODE = 'P0001';
    END IF;

    IF v_ct.trang_thai <> 'CHO_CHE_BIEN' THEN
        RAISE EXCEPTION 'Chỉ có thể nhận nấu món đang CHO_CHE_BIEN (hiện tại: %).', v_ct.trang_thai
            USING ERRCODE = 'P0001';
    END IF;

    UPDATE chi_tiet_goi_mon
    SET trang_thai            = 'DANG_CHE_BIEN',
        thoi_gian_bat_dau_nau = NOW()
    WHERE ma_ct = p_ma_ct;

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, db_user, chi_tiet
    )
    VALUES (
        'chi_tiet_goi_mon', p_ma_ct, 'BEP_NHAN_NAU', 'THANH_CONG',
        jsonb_build_object('trang_thai', v_ct.trang_thai),
        jsonb_build_object('trang_thai', 'DANG_CHE_BIEN'),
        v_ma_nv, current_user,
        format('Bếp nhận nấu món "%s" (phiếu #%s)', v_ct.ten_mon, v_ma_phieu)
    );
END;
$$;

-- ----------------------------------------------------------------------------
-- 6. SP 2: BEP HOAN THANH MON (DANG_CHE_BIEN -> DA_LEN_MON)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_bep_hoan_thanh_mon(
    p_ma_ct INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_phieu       INT;
    v_trang_thai_pgm VARCHAR(20);
    v_ct             RECORD;
    v_ma_nv          INT;
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;

    SELECT ma_phieu INTO v_ma_phieu
    FROM chi_tiet_goi_mon
    WHERE ma_ct = p_ma_ct;

    IF v_ma_phieu IS NULL THEN
        RAISE EXCEPTION 'Không tìm thấy dòng chi tiết gọi món #%.', p_ma_ct USING ERRCODE = 'P0001';
    END IF;

    -- Khoa theo dung thu tu H1: phieu_goi_mon -> chi_tiet_goi_mon
    SELECT trang_thai INTO v_trang_thai_pgm
    FROM phieu_goi_mon
    WHERE ma_phieu = v_ma_phieu
    FOR UPDATE;

    IF v_trang_thai_pgm <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phiếu #% đã đóng (%), không thể cập nhật hoàn thành món.', v_ma_phieu, v_trang_thai_pgm
            USING ERRCODE = 'P0001';
    END IF;

    SELECT ct.ma_ct, ct.trang_thai, m.ten_mon
    INTO v_ct
    FROM chi_tiet_goi_mon ct
    JOIN mon_an m ON m.ma_mon = ct.ma_mon
    WHERE ct.ma_ct = p_ma_ct
    FOR UPDATE OF ct;

    IF v_ct.trang_thai <> 'DANG_CHE_BIEN' THEN
        RAISE EXCEPTION 'Chỉ có thể hoàn thành món đang DANG_CHE_BIEN (hiện tại: %).', v_ct.trang_thai
            USING ERRCODE = 'P0001';
    END IF;

    UPDATE chi_tiet_goi_mon
    SET trang_thai           = 'DA_LEN_MON',
        thoi_gian_hoan_thanh = NOW()
    WHERE ma_ct = p_ma_ct;

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, db_user, chi_tiet
    )
    VALUES (
        'chi_tiet_goi_mon', p_ma_ct, 'BEP_HOAN_THANH', 'THANH_CONG',
        jsonb_build_object('trang_thai', v_ct.trang_thai),
        jsonb_build_object('trang_thai', 'DA_LEN_MON'),
        v_ma_nv, current_user,
        format('Bếp hoàn thành món "%s" (phiếu #%s)', v_ct.ten_mon, v_ma_phieu)
    );
END;
$$;

-- ----------------------------------------------------------------------------
-- 7. SP 3: HUY MON NGOAI LE CO PIN QUAN LY (Kich ban 2, H2, H4)
-- SECURITY DEFINER de Quan ly co the nhap PIN duyet ngay tren may Phuc vu/Bep
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_huy_mon_ngoai_le(
    p_ma_ct       INT,
    p_ma_nv_duyet INT,
    p_pin         TEXT,
    p_ma_ly_do    VARCHAR,
    p_ghi_chu     TEXT DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_ma_phieu INT;
    v_ct       RECORD;
    v_ma_nv    INT;
    v_db_role  VARCHAR(100);
BEGIN
    v_ma_nv   := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    v_db_role := COALESCE(NULLIF(current_setting('app.db_role', true), ''), session_user);

    -- 1. Xac thuc PIN Quan ly ngay dau thu tuc (H2)
    IF NOT fn_xac_thuc_pin_quan_ly(p_ma_nv_duyet, p_pin) THEN
        RAISE EXCEPTION 'Mã PIN Quản lý không hợp lệ hoặc tài khoản duyệt không có quyền QUAN_LY.'
            USING ERRCODE = 'P0001';
    END IF;

    -- 2. Kiem tra ma ly do hop le (H4)
    IF p_ma_ly_do IS NULL OR p_ma_ly_do NOT IN ('SAI_MON', 'MON_LOI', 'KHACH_DOI_Y', 'KHACH_BO_VE', 'QUAN_TANG') THEN
        RAISE EXCEPTION 'Mã lý do hủy ngoại lệ không hợp lệ: %.', COALESCE(p_ma_ly_do, 'NULL')
            USING ERRCODE = 'P0001';
    END IF;

    SELECT ma_phieu INTO v_ma_phieu
    FROM chi_tiet_goi_mon
    WHERE ma_ct = p_ma_ct;

    IF v_ma_phieu IS NULL THEN
        RAISE EXCEPTION 'Không tìm thấy dòng chi tiết gọi món #%.', p_ma_ct USING ERRCODE = 'P0001';
    END IF;

    -- 3. Khoa theo dung thu tu H1: phieu_goi_mon -> chi_tiet_goi_mon
    PERFORM 1 FROM phieu_goi_mon WHERE ma_phieu = v_ma_phieu FOR UPDATE;

    SELECT ct.ma_ct, ct.trang_thai, ct.ma_hd, ct.so_luong, ct.don_gia_ban, m.ten_mon
    INTO v_ct
    FROM chi_tiet_goi_mon ct
    JOIN mon_an m ON m.ma_mon = ct.ma_mon
    WHERE ct.ma_ct = p_ma_ct
    FOR UPDATE OF ct;

    IF v_ct.ma_hd IS NOT NULL THEN
        RAISE EXCEPTION 'Món đã thanh toán trên hóa đơn #%, không thể hủy ngoại lệ.', v_ct.ma_hd
            USING ERRCODE = 'P0001';
    END IF;

    IF v_ct.trang_thai NOT IN ('DANG_CHE_BIEN', 'DA_LEN_MON') THEN
        RAISE EXCEPTION 'Chỉ dùng hủy ngoại lệ cho món DANG_CHE_BIEN hoặc DA_LEN_MON (hiện tại: %).', v_ct.trang_thai
            USING ERRCODE = 'P0001';
    END IF;

    -- 4. Cap nhat sang HUY_HAO_HUT (0d tren hoa don, luu vet bao cao)
    UPDATE chi_tiet_goi_mon
    SET trang_thai    = 'HUY_HAO_HUT',
        ma_nv_duyet   = p_ma_nv_duyet,
        ma_ly_do      = p_ma_ly_do,
        ghi_chu_ly_do = p_ghi_chu
    WHERE ma_ct = p_ma_ct;

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, ma_nv_duyet,
        db_user, ma_ly_do, chi_tiet
    )
    VALUES (
        'chi_tiet_goi_mon', p_ma_ct, 'HUY_MON_NGOAI_LE', 'THANH_CONG',
        jsonb_build_object('trang_thai', v_ct.trang_thai, 'so_luong', v_ct.so_luong, 'don_gia_ban', v_ct.don_gia_ban),
        jsonb_build_object('trang_thai', 'HUY_HAO_HUT', 'ma_ly_do', p_ma_ly_do, 'ghi_chu_ly_do', p_ghi_chu),
        COALESCE(v_ma_nv, p_ma_nv_duyet), p_ma_nv_duyet,
        v_db_role, p_ma_ly_do,
        format('Hủy ngoại lệ món "%s" (SL: %s) - Lý do: %s', v_ct.ten_mon, v_ct.so_luong, p_ma_ly_do)
    );
END;
$$;

-- ----------------------------------------------------------------------------
-- 8. SP 4: GHI NHAT KY THAT BAI (Chay o Transaction doc lap thu 2 tu BaseBus)
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- 9. PHAN QUYEN THUC CHAT CHO PHAN HE BEP & NGOAI LE (RBAC)
-- ----------------------------------------------------------------------------
-- Quyen toi thieu tren bang de role_bep chay SP SECURITY INVOKER (giu dung current_user = 'role_bep')
GRANT SELECT ON ban, mon_an, phieu_goi_mon, chi_tiet_goi_mon TO role_bep;
GRANT UPDATE (trang_thai) ON phieu_goi_mon TO role_bep; -- Can de SELECT ... FOR UPDATE tren phieu
GRANT UPDATE (trang_thai, thoi_gian_bat_dau_nau, thoi_gian_hoan_thanh) ON chi_tiet_goi_mon TO role_bep;
GRANT INSERT ON nhat_ky_thao_tac TO role_bep;
GRANT USAGE, SELECT ON SEQUENCE nhat_ky_thao_tac_ma_log_seq TO role_bep;

-- View man hinh bep: CHI role_bep va role_quanly
REVOKE ALL ON vw_man_hinh_bep FROM PUBLIC, app_pool, role_phucvu, role_thungan;
GRANT SELECT ON vw_man_hinh_bep TO role_bep, role_quanly;

-- 2 SP Bep: CHI role_bep va role_quanly (role_phucvu / role_thungan goi se bi chan 42501!)
REVOKE ALL ON PROCEDURE sp_bep_nhan_nau(INT) FROM PUBLIC, app_pool, role_phucvu, role_thungan;
GRANT EXECUTE ON PROCEDURE sp_bep_nhan_nau(INT) TO role_bep, role_quanly;

REVOKE ALL ON PROCEDURE sp_bep_hoan_thanh_mon(INT) FROM PUBLIC, app_pool, role_phucvu, role_thungan;
GRANT EXECUTE ON PROCEDURE sp_bep_hoan_thanh_mon(INT) TO role_bep, role_quanly;

-- SP Huy ngoai le: cho 4 role goi (bao ve bang PIN Quan ly ben trong)
REVOKE ALL ON PROCEDURE sp_huy_mon_ngoai_le(INT, INT, TEXT, VARCHAR, TEXT) FROM PUBLIC, app_pool;
GRANT EXECUTE ON PROCEDURE sp_huy_mon_ngoai_le(INT, INT, TEXT, VARCHAR, TEXT)
    TO role_quanly, role_bep, role_phucvu, role_thungan;

-- SP Ghi log that bai: CHI app_pool
REVOKE ALL ON PROCEDURE sp_ghi_nhat_ky_that_bai(VARCHAR, INT, VARCHAR, TEXT) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_ghi_nhat_ky_that_bai(VARCHAR, INT, VARCHAR, TEXT) TO app_pool;

-- Ham PIN: chan PUBLIC, cap cho role_quanly (cac SP SECURITY DEFINER tu goi duoc)
REVOKE ALL ON FUNCTION fn_xac_thuc_pin_quan_ly(INT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_xac_thuc_pin_quan_ly(INT, TEXT) TO role_quanly;