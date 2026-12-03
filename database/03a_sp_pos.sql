-- ============================================================================
-- PROJECT: HE THONG QUAN LY DAT MON TAI NHA HANG (GOI B1 - 9 BANG)
-- FILE:    03a_sp_pos.sql (Thanh vien 1 - Ngay 2)
-- NOI DUNG: 1 Trigger + 5 Stored Procedures phan he Ban & Goi mon (POS)
-- ============================================================================

-- ============================================================================
-- PHAN 1: TRIGGER CHOT GIA & KIEM SOAT CHI TIET GOI MON (BR03, BR05, H7)
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_trg_ctgm_chot_gia_va_kiem_soat()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_don_gia      NUMERIC(14, 0);
    v_tt_mon       VARCHAR(20);
    v_can_che_bien BOOLEAN;
    v_tt_phieu     VARCHAR(20);
BEGIN
    -- 1. Chan xoa vat ly (BR05)
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Khong duoc phep xoa vat ly chi tiet goi mon (ma_ct=%). Hay dung chuc nang huy mon.', OLD.ma_ct
            USING ERRCODE = 'P0001';
    END IF;

    -- 2. Xu ly BEFORE INSERT: Chot gia snapshot tu mon_an (BR03) & chong chen vao phieu da dong
    IF TG_OP = 'INSERT' THEN
        SELECT don_gia, trang_thai, can_che_bien
        INTO v_don_gia, v_tt_mon, v_can_che_bien
        FROM mon_an
        WHERE ma_mon = NEW.ma_mon;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Mon an (ma_mon=%) khong ton tai.', NEW.ma_mon
                USING ERRCODE = 'P0001';
        END IF;

        IF v_tt_mon <> 'DANG_BAN' THEN
            RAISE EXCEPTION 'Mon an (ma_mon=%) khong o trang thai DANG_BAN (hien tai: %).', NEW.ma_mon, v_tt_mon
                USING ERRCODE = 'P0001';
        END IF;

        SELECT trang_thai
        INTO v_tt_phieu
        FROM phieu_goi_mon
        WHERE ma_phieu = NEW.ma_phieu;

        IF NOT FOUND OR v_tt_phieu <> 'DANG_MO' THEN
            RAISE EXCEPTION 'Phieu goi mon (ma_phieu=%) khong ton tai hoac khong o trang thai DANG_MO.', NEW.ma_phieu
                USING ERRCODE = 'P0001';
        END IF;

        -- Khong tin gia tu Client: luon lay don_gia hien hanh tu mon_an
        NEW.don_gia_ban := v_don_gia;

        -- Bao ve BR04 ngay ca khi INSERT truc tiep tren pgAdmin
        IF v_can_che_bien = FALSE AND NEW.trang_thai = 'CHO_CHE_BIEN' THEN
            NEW.trang_thai := 'DA_LEN_MON';
            NEW.thoi_gian_hoan_thanh := COALESCE(NEW.thoi_gian_hoan_thanh, NOW());
        END IF;

        RETURN NEW;
    END IF;

    -- 3. Xu ly BEFORE UPDATE
    IF TG_OP = 'UPDATE' THEN
        -- Chan moi chinh sua neu dong mon da gan vao hoa don (BR05 / Nhanh D)
        IF OLD.ma_hd IS NOT NULL THEN
            RAISE EXCEPTION 'Dong mon (ma_ct=%) da thanh toan trong hoa don %, khong duoc chinh sua.', OLD.ma_ct, OLD.ma_hd
                USING ERRCODE = 'P0001';
        END IF;

        -- Chan chinh sua hoac hoi sinh dong mon da huy
        IF OLD.trang_thai IN ('DA_HUY', 'HUY_HAO_HUT') THEN
            RAISE EXCEPTION 'Dong mon (ma_ct=%) da o trang thai %, khong duoc chinh sua.', OLD.ma_ct, OLD.trang_thai
                USING ERRCODE = 'P0001';
        END IF;

        -- Chan sua cac cot bat bien / Snapshot Price (BR03)
        IF NEW.ma_phieu <> OLD.ma_phieu
           OR NEW.ma_mon <> OLD.ma_mon
           OR NEW.don_gia_ban <> OLD.don_gia_ban THEN
            RAISE EXCEPTION 'Khong duoc phep thay doi ma_phieu, ma_mon hoac don_gia_ban da chot (BR03).'
                USING ERRCODE = 'P0001';
        END IF;

        -- Chan tang so luong tren dong cu (H7 / BR12)
        IF NEW.so_luong > OLD.so_luong THEN
            RAISE EXCEPTION 'Khong duoc tang so luong tren dong cu (H7). Vui long goi sp_goi_mon de tao dong moi.'
                USING ERRCODE = 'P0001';
        END IF;

        -- Neu giam so luong: chi cho phep khi CHO_CHE_BIEN hoac mon khong che bien o DA_LEN_MON
        IF NEW.so_luong < OLD.so_luong THEN
            SELECT can_che_bien INTO v_can_che_bien FROM mon_an WHERE ma_mon = OLD.ma_mon;
            IF NOT (OLD.trang_thai = 'CHO_CHE_BIEN'
                    OR (OLD.trang_thai = 'DA_LEN_MON' AND v_can_che_bien = FALSE)) THEN
                RAISE EXCEPTION 'Khong duoc giam so luong mon dang che bien hoac mon bep da len (ma_ct=%).', OLD.ma_ct
                    USING ERRCODE = 'P0001';
            END IF;
        END IF;

        RETURN NEW;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_ctgm_chot_gia_va_kiem_soat ON chi_tiet_goi_mon;
CREATE TRIGGER trg_ctgm_chot_gia_va_kiem_soat
    BEFORE INSERT OR UPDATE OR DELETE ON chi_tiet_goi_mon
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_ctgm_chot_gia_va_kiem_soat();

-- ----------------------------------------------------------------------------
-- TRIGGER 2: KHOA BAT BIEN ma_ban_goc, ma_nv_mo, thoi_gian_mo TREN phieu_goi_mon (H6)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_pgm_bat_bien_ban_goc()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.ma_ban_goc IS DISTINCT FROM OLD.ma_ban_goc
       OR NEW.ma_nv_mo IS DISTINCT FROM OLD.ma_nv_mo
       OR NEW.thoi_gian_mo IS DISTINCT FROM OLD.thoi_gian_mo THEN
        RAISE EXCEPTION 'Khong duoc phep thay doi ma_ban_goc, ma_nv_mo hoac thoi_gian_mo cua phieu goi mon (H6).'
            USING ERRCODE = 'P0001';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_pgm_bat_bien_ban_goc ON phieu_goi_mon;
CREATE TRIGGER trg_pgm_bat_bien_ban_goc
    BEFORE UPDATE ON phieu_goi_mon
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_pgm_bat_bien_ban_goc();


-- ============================================================================
-- PHAN 2: 5 STORED PROCEDURES PHAN HE BAN & GOI MON (POS)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- SP 1: sp_mo_ban (Khoa BAN FOR UPDATE chong 2 phuc vu mo trung ban - BR02)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_mo_ban(
    IN  p_ma_ban   INT,
    OUT p_ma_phieu INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv      INT;
    v_trang_thai VARCHAR(20);
    v_is_active  BOOLEAN;
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    IF v_ma_nv IS NULL THEN
        RAISE EXCEPTION 'Thieu ngu canh nhan vien (app.ma_nv).' USING ERRCODE = 'P0001';
    END IF;

    -- Khoa dong ban FOR UPDATE (Thu tu khoa 1: ban)
    SELECT trang_thai, is_active
    INTO v_trang_thai, v_is_active
    FROM ban
    WHERE ma_ban = p_ma_ban
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ban (ma_ban=%) khong ton tai.', p_ma_ban USING ERRCODE = 'P0001';
    END IF;

    IF v_is_active = FALSE THEN
        RAISE EXCEPTION 'Ban (ma_ban=%) da ngung hoat dong.', p_ma_ban USING ERRCODE = 'P0001';
    END IF;

    IF v_trang_thai <> 'TRONG' THEN
        RAISE EXCEPTION 'Ban (ma_ban=%) khong trong (trang thai hien tai: %).', p_ma_ban, v_trang_thai
            USING ERRCODE = 'P0001';
    END IF;

    -- Tao phieu moi (luu ma_ban_goc = p_ma_ban bat bien - H6)
    INSERT INTO phieu_goi_mon (ma_ban, ma_ban_goc, ma_nv_mo, trang_thai)
    VALUES (p_ma_ban, p_ma_ban, v_ma_nv, 'DANG_MO')
    RETURNING ma_phieu INTO p_ma_phieu;

    -- Cap nhat trang thai ban
    UPDATE ban
    SET trang_thai = 'CO_KHACH'
    WHERE ma_ban = p_ma_ban;

    -- Ghi nhat ky thao tac
    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, chi_tiet
    )
    VALUES (
        'phieu_goi_mon', p_ma_phieu, 'MO_BAN', 'THANH_CONG',
        jsonb_build_object('ma_ban', p_ma_ban, 'trang_thai_ban', 'TRONG'),
        jsonb_build_object('ma_ban', p_ma_ban, 'ma_phieu', p_ma_phieu, 'trang_thai_ban', 'CO_KHACH'),
        v_ma_nv,
        format('Mo ban %s tao phieu %s', p_ma_ban, p_ma_phieu)
    );
END;
$$;


-- ----------------------------------------------------------------------------
-- SP 2: sp_goi_mon (Khoa PHIEU FOR UPDATE chong race condition dong phieu - H1)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_goi_mon(
    IN  p_ma_phieu     INT,
    IN  p_ma_mon       INT,
    IN  p_so_luong     INT,
    IN  p_loai_phuc_vu VARCHAR,
    IN  p_ghi_chu      TEXT,
    OUT p_ma_ct        INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv        INT;
    v_tt_phieu     VARCHAR(20);
    v_don_gia      NUMERIC(14, 0);
    v_can_che_bien BOOLEAN;
    v_tt_mon       VARCHAR(20);
    v_tt_ct        VARCHAR(20);
    v_tg_ht        TIMESTAMPTZ;
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    IF v_ma_nv IS NULL THEN
        RAISE EXCEPTION 'Thieu ngu canh nhan vien (app.ma_nv).' USING ERRCODE = 'P0001';
    END IF;

    IF p_so_luong IS NULL OR p_so_luong <= 0 THEN
        RAISE EXCEPTION 'So luong goi mon phai lon hon 0.' USING ERRCODE = 'P0001';
    END IF;

    IF p_loai_phuc_vu IS NULL OR p_loai_phuc_vu NOT IN ('TAI_BAN', 'MANG_VE') THEN
        RAISE EXCEPTION 'Loai phuc vu khong hop le (%). Chi chap nhan TAI_BAN hoac MANG_VE.', COALESCE(p_loai_phuc_vu, 'NULL')
            USING ERRCODE = 'P0001';
    END IF;

    -- BAT BUOC khoa phieu cha FOR UPDATE dau tien (Giai phap H1)
    SELECT trang_thai
    INTO v_tt_phieu
    FROM phieu_goi_mon
    WHERE ma_phieu = p_ma_phieu
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Phieu goi mon (ma_phieu=%) khong ton tai.', p_ma_phieu USING ERRCODE = 'P0001';
    END IF;

    IF v_tt_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu (ma_phieu=%) da dong (%), khong the goi them mon.', p_ma_phieu, v_tt_phieu
            USING ERRCODE = 'P0001';
    END IF;

    -- Kiem tra mon an
    SELECT don_gia, can_che_bien, trang_thai
    INTO v_don_gia, v_can_che_bien, v_tt_mon
    FROM mon_an
    WHERE ma_mon = p_ma_mon;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Mon an (ma_mon=%) khong ton tai.', p_ma_mon USING ERRCODE = 'P0001';
    END IF;

    IF v_tt_mon <> 'DANG_BAN' THEN
        RAISE EXCEPTION 'Mon an (ma_mon=%) hien khong ban (trang thai: %).', p_ma_mon, v_tt_mon
            USING ERRCODE = 'P0001';
    END IF;

    -- Phan luong mon khong che bien (Khan uot, nuoc dong chai - BR04)
    IF v_can_che_bien = FALSE THEN
        v_tt_ct := 'DA_LEN_MON';
        v_tg_ht := NOW();
    ELSE
        v_tt_ct := 'CHO_CHE_BIEN';
        v_tg_ht := NULL;
    END IF;

    INSERT INTO chi_tiet_goi_mon (
        ma_phieu, ma_mon, so_luong, don_gia_ban,
        loai_phuc_vu, trang_thai, ghi_chu, thoi_gian_hoan_thanh
    )
    VALUES (
        p_ma_phieu, p_ma_mon, p_so_luong, v_don_gia,
        p_loai_phuc_vu, v_tt_ct, p_ghi_chu, v_tg_ht
    )
    RETURNING ma_ct INTO p_ma_ct;
END;
$$;


-- ----------------------------------------------------------------------------
-- SP 3: sp_dieu_chinh_so_luong (Chi cho GIAM SL + ghi nhat ky - H7, Nhanh A)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_dieu_chinh_so_luong(
    IN p_ma_ct        INT,
    IN p_so_luong_moi INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv        INT;
    v_ma_phieu     INT;
    v_tt_phieu     VARCHAR(20);
    v_sl_cu        INT;
    v_tt_ct        VARCHAR(20);
    v_ma_hd        INT;
    v_ma_mon       INT;
    v_can_che_bien BOOLEAN;
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    IF v_ma_nv IS NULL THEN
        RAISE EXCEPTION 'Thieu ngu canh nhan vien (app.ma_nv).' USING ERRCODE = 'P0001';
    END IF;

    IF p_so_luong_moi IS NULL OR p_so_luong_moi <= 0 THEN
        RAISE EXCEPTION 'So luong moi phai > 0. Neu muon huy han mon, hay dung sp_huy_mon_thuong.'
            USING ERRCODE = 'P0001';
    END IF;

    -- Doc ma_phieu truoc (chua khoa dong con) de khoa dung thu tu H1
    SELECT ma_phieu INTO v_ma_phieu FROM chi_tiet_goi_mon WHERE ma_ct = p_ma_ct;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Chi tiet goi mon (ma_ct=%) khong ton tai.', p_ma_ct USING ERRCODE = 'P0001';
    END IF;

    -- Thu tu khoa 2: phieu_goi_mon FOR UPDATE
    SELECT trang_thai INTO v_tt_phieu
    FROM phieu_goi_mon
    WHERE ma_phieu = v_ma_phieu
    FOR UPDATE;

    IF v_tt_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu (ma_phieu=%) da dong, khong the dieu chinh so luong.', v_ma_phieu
            USING ERRCODE = 'P0001';
    END IF;

    -- Thu tu khoa 3: chi_tiet_goi_mon FOR UPDATE
    SELECT so_luong, trang_thai, ma_hd, ma_mon
    INTO v_sl_cu, v_tt_ct, v_ma_hd, v_ma_mon
    FROM chi_tiet_goi_mon
    WHERE ma_ct = p_ma_ct
    FOR UPDATE;

    IF v_ma_hd IS NOT NULL THEN
        RAISE EXCEPTION 'Dong mon (ma_ct=%) da xuat hoa don %, khong the dieu chinh.', p_ma_ct, v_ma_hd
            USING ERRCODE = 'P0001';
    END IF;

    IF p_so_luong_moi > v_sl_cu THEN
        RAISE EXCEPTION 'Khong duoc tang so luong tren dong cu (H7: % -> %). Hay goi sp_goi_mon tao dong moi.',
            v_sl_cu, p_so_luong_moi USING ERRCODE = 'P0001';
    END IF;

    IF p_so_luong_moi = v_sl_cu THEN
        RAISE EXCEPTION 'So luong moi phai nho hon so luong hien tai (%).', v_sl_cu USING ERRCODE = 'P0001';
    END IF;

    SELECT can_che_bien INTO v_can_che_bien FROM mon_an WHERE ma_mon = v_ma_mon;

    IF NOT (v_tt_ct = 'CHO_CHE_BIEN' OR (v_tt_ct = 'DA_LEN_MON' AND v_can_che_bien = FALSE)) THEN
        RAISE EXCEPTION 'Chi duoc giam so luong mon CHO_CHE_BIEN hoac mon khong che bien chua thanh toan (hien tai: %).', v_tt_ct
            USING ERRCODE = 'P0001';
    END IF;

    UPDATE chi_tiet_goi_mon
    SET so_luong = p_so_luong_moi,
        ma_ly_do = 'DIEU_CHINH_SL'
    WHERE ma_ct = p_ma_ct;

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, ma_ly_do, chi_tiet
    )
    VALUES (
        'chi_tiet_goi_mon', p_ma_ct, 'DIEU_CHINH_SO_LUONG', 'THANH_CONG',
        jsonb_build_object('so_luong', v_sl_cu),
        jsonb_build_object('so_luong', p_so_luong_moi),
        v_ma_nv, 'DIEU_CHINH_SL',
        format('Giam so luong dong mon %s tu %s xuong %s', p_ma_ct, v_sl_cu, p_so_luong_moi)
    );
END;
$$;


-- ----------------------------------------------------------------------------
-- SP 4: sp_huy_mon_thuong (Phuc vu huy mon chua nau hoac mon khong che bien)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_huy_mon_thuong(
    IN p_ma_ct    INT,
    IN p_ma_ly_do VARCHAR,
    IN p_ghi_chu  TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv        INT;
    v_ma_phieu     INT;
    v_tt_phieu     VARCHAR(20);
    v_tt_ct        VARCHAR(20);
    v_ma_hd        INT;
    v_ma_mon       INT;
    v_can_che_bien BOOLEAN;
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    IF v_ma_nv IS NULL THEN
        RAISE EXCEPTION 'Thieu ngu canh nhan vien (app.ma_nv).' USING ERRCODE = 'P0001';
    END IF;

    IF p_ma_ly_do IS NULL OR p_ma_ly_do NOT IN (
        'SAI_MON', 'MON_LOI', 'KHACH_DOI_Y', 'KHACH_BO_VE', 'QUAN_TANG', 'DIEU_CHINH_SL'
    ) THEN
        RAISE EXCEPTION 'Ma ly do huy khong hop le (%).', COALESCE(p_ma_ly_do, 'NULL') USING ERRCODE = 'P0001';
    END IF;

    -- Doc ma_phieu truoc de khoa dung thu tu H1
    SELECT ma_phieu INTO v_ma_phieu FROM chi_tiet_goi_mon WHERE ma_ct = p_ma_ct;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Chi tiet goi mon (ma_ct=%) khong ton tai.', p_ma_ct USING ERRCODE = 'P0001';
    END IF;

    -- Thu tu khoa 2: phieu_goi_mon FOR UPDATE
    SELECT trang_thai INTO v_tt_phieu
    FROM phieu_goi_mon
    WHERE ma_phieu = v_ma_phieu
    FOR UPDATE;

    IF v_tt_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu (ma_phieu=%) da dong, khong the huy mon.', v_ma_phieu USING ERRCODE = 'P0001';
    END IF;

    -- Thu tu khoa 3: chi_tiet_goi_mon FOR UPDATE
    SELECT trang_thai, ma_hd, ma_mon
    INTO v_tt_ct, v_ma_hd, v_ma_mon
    FROM chi_tiet_goi_mon
    WHERE ma_ct = p_ma_ct
    FOR UPDATE;

    IF v_ma_hd IS NOT NULL THEN
        RAISE EXCEPTION 'Dong mon (ma_ct=%) da thanh toan trong hoa don %, khong the huy.', p_ma_ct, v_ma_hd
            USING ERRCODE = 'P0001';
    END IF;

    SELECT can_che_bien INTO v_can_che_bien FROM mon_an WHERE ma_mon = v_ma_mon;

    IF NOT (v_tt_ct = 'CHO_CHE_BIEN' OR (v_tt_ct = 'DA_LEN_MON' AND v_can_che_bien = FALSE)) THEN
        RAISE EXCEPTION 'Mon dang che bien hoac da len mon (%), phuc vu khong duoc tu huy. Can Quan ly nhap PIN (sp_huy_mon_ngoai_le).', v_tt_ct
            USING ERRCODE = 'P0001';
    END IF;

    UPDATE chi_tiet_goi_mon
    SET trang_thai    = 'DA_HUY',
        ma_ly_do      = p_ma_ly_do,
        ghi_chu_ly_do = p_ghi_chu
    WHERE ma_ct = p_ma_ct;

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, ma_ly_do, chi_tiet
    )
    VALUES (
        'chi_tiet_goi_mon', p_ma_ct, 'HUY_MON_THUONG', 'THANH_CONG',
        jsonb_build_object('trang_thai', v_tt_ct),
        jsonb_build_object('trang_thai', 'DA_HUY'),
        v_ma_nv, p_ma_ly_do,
        COALESCE(p_ghi_chu, 'Phuc vu huy mon thuong')
    );
END;
$$;


-- ----------------------------------------------------------------------------
-- SP 5: sp_chuyen_ban (Khoa 2 ban ASC chong Deadlock, chong ABA, giu ma_ban_goc - H6)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_chuyen_ban(
    IN p_ma_phieu     INT,
    IN p_ma_ban_nguon INT,
    IN p_ma_ban_dich  INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv           INT;
    v_tt_nguon        VARCHAR(20);
    v_active_nguon    BOOLEAN;
    v_tt_dich         VARCHAR(20);
    v_active_dich     BOOLEAN;
    v_ma_ban_hien_tai INT;
    v_tt_phieu        VARCHAR(20);
BEGIN
    v_ma_nv := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    IF v_ma_nv IS NULL THEN
        RAISE EXCEPTION 'Thieu ngu canh nhan vien (app.ma_nv).' USING ERRCODE = 'P0001';
    END IF;

    IF p_ma_ban_nguon = p_ma_ban_dich THEN
        RAISE EXCEPTION 'Ban nguon va ban dich khong duoc trung nhau (ma_ban=%).', p_ma_ban_nguon
            USING ERRCODE = 'P0001';
    END IF;

    -- Thu tu khoa 1: Khoa dong thoi 2 ban theo ma_ban ASC (Chong Deadlock 100% - H1 & H6)
    PERFORM ma_ban
    FROM ban
    WHERE ma_ban IN (p_ma_ban_nguon, p_ma_ban_dich)
    ORDER BY ma_ban ASC
    FOR UPDATE;

    -- Kiem tra ban nguon
    SELECT trang_thai, is_active INTO v_tt_nguon, v_active_nguon
    FROM ban WHERE ma_ban = p_ma_ban_nguon;
    IF NOT FOUND OR v_active_nguon = FALSE THEN
        RAISE EXCEPTION 'Ban nguon (ma_ban=%) khong ton tai hoac da ngung hoat dong.', p_ma_ban_nguon
            USING ERRCODE = 'P0001';
    END IF;

    -- Kiem tra ban dich
    SELECT trang_thai, is_active INTO v_tt_dich, v_active_dich
    FROM ban WHERE ma_ban = p_ma_ban_dich;
    IF NOT FOUND OR v_active_dich = FALSE THEN
        RAISE EXCEPTION 'Ban dich (ma_ban=%) khong ton tai hoac da ngung hoat dong.', p_ma_ban_dich
            USING ERRCODE = 'P0001';
    END IF;

    IF v_tt_dich <> 'TRONG' THEN
        RAISE EXCEPTION 'Ban dich (ma_ban=%) khong trong (hien tai: %).', p_ma_ban_dich, v_tt_dich
            USING ERRCODE = 'P0001';
    END IF;

    -- Thu tu khoa 2: Khoa phieu FOR UPDATE & xac minh khop p_ma_ban_nguon (Chong ABA - H6)
    SELECT ma_ban, trang_thai
    INTO v_ma_ban_hien_tai, v_tt_phieu
    FROM phieu_goi_mon
    WHERE ma_phieu = p_ma_phieu
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Phieu (ma_phieu=%) khong ton tai.', p_ma_phieu USING ERRCODE = 'P0001';
    END IF;

    IF v_tt_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu (ma_phieu=%) khong o trang thai DANG_MO.', p_ma_phieu USING ERRCODE = 'P0001';
    END IF;

    IF v_ma_ban_hien_tai <> p_ma_ban_nguon THEN
        RAISE EXCEPTION 'Chong ABA: Phieu % hien nam o ban %, khong con o ban nguon %.',
            p_ma_phieu, v_ma_ban_hien_tai, p_ma_ban_nguon USING ERRCODE = 'P0001';
    END IF;

    -- Cap nhat chuyen ban: TUYET DOI GIU NGUYEN ma_ban_goc
    UPDATE phieu_goi_mon
    SET ma_ban = p_ma_ban_dich
    WHERE ma_phieu = p_ma_phieu;

    UPDATE ban SET trang_thai = 'TRONG'    WHERE ma_ban = p_ma_ban_nguon;
    UPDATE ban SET trang_thai = 'CO_KHACH' WHERE ma_ban = p_ma_ban_dich;

    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, chi_tiet
    )
    VALUES (
        'phieu_goi_mon', p_ma_phieu, 'CHUYEN_BAN', 'THANH_CONG',
        jsonb_build_object('ma_ban', p_ma_ban_nguon),
        jsonb_build_object('ma_ban', p_ma_ban_dich),
        v_ma_nv,
        format('Chuyen phieu %s tu ban %s sang ban %s', p_ma_phieu, p_ma_ban_nguon, p_ma_ban_dich)
    );
END;
$$;


-- ============================================================================
-- PHAN 3: CAP QUYEN THUC THI CHO ROLE (CHU KY KHONG BAO GOM THAM SO OUT)
-- ============================================================================
REVOKE ALL ON PROCEDURE sp_mo_ban(INT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON PROCEDURE sp_goi_mon(INT, INT, INT, VARCHAR, TEXT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON PROCEDURE sp_dieu_chinh_so_luong(INT, INT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON PROCEDURE sp_huy_mon_thuong(INT, VARCHAR, TEXT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;
REVOKE ALL ON PROCEDURE sp_chuyen_ban(INT, INT, INT)
    FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan, role_quanly;

GRANT EXECUTE ON PROCEDURE sp_mo_ban(INT) TO role_phucvu, role_quanly;
GRANT EXECUTE ON PROCEDURE sp_goi_mon(INT, INT, INT, VARCHAR, TEXT) TO role_phucvu, role_quanly;
GRANT EXECUTE ON PROCEDURE sp_dieu_chinh_so_luong(INT, INT) TO role_phucvu, role_quanly;
GRANT EXECUTE ON PROCEDURE sp_huy_mon_thuong(INT, VARCHAR, TEXT) TO role_phucvu, role_quanly;
GRANT EXECUTE ON PROCEDURE sp_chuyen_ban(INT, INT, INT) TO role_phucvu, role_quanly;