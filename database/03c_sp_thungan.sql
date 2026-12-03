-- ============================================================================
-- PROJECT: HE THONG QUAN LY DAT MON TAI NHA HANG (GOI B1 - 9 BANG CHUAN 3NF)
-- FILE:    03c_sp_thungan.sql
-- OWNER:   Thanh vien 3 (Thu ngan - Split Bill 1-N & Thong ke Bao cao)
-- HQTCSDL: PostgreSQL 14+
-- ============================================================================

-- ============================================================================
-- 1. TRIGGER BAO VE HOA DON & CHI TIET HOA DON BAT BIEN 100% (BR08)
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_chan_sua_xoa_hoa_don()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Hoa don va chi tiet hoa don da xuat la bat bien tuyet doi, cam thao tac % tren bang %!',
        TG_OP, TG_TABLE_NAME
        USING ERRCODE = 'P0001';
END;
$$;

DROP TRIGGER IF EXISTS trg_hoa_don_bat_bien ON hoa_don;
CREATE TRIGGER trg_hoa_don_bat_bien
    BEFORE UPDATE OR DELETE ON hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION fn_chan_sua_xoa_hoa_don();

DROP TRIGGER IF EXISTS trg_cthd_bat_bien ON chi_tiet_hoa_don;
CREATE TRIGGER trg_cthd_bat_bien
    BEFORE UPDATE OR DELETE ON chi_tiet_hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION fn_chan_sua_xoa_hoa_don();


-- ============================================================================
-- 2. FUNCTION TINH TIEN TAP TRUNG VND & VAT (H5 - SINGLE SOURCE OF TRUTH)
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_tinh_hoa_don(
    p_mang_ma_ct INT[],
    p_giam_gia   NUMERIC DEFAULT 0,
    p_thue_suat  NUMERIC DEFAULT 8.00
)
RETURNS TABLE (
    tong_tien_hang NUMERIC(14, 0),
    giam_gia       NUMERIC(14, 0),
    thue_suat      NUMERIC(5, 2),
    thue_vat       NUMERIC(14, 0),
    thanh_tien     NUMERIC(14, 0)
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_so_pt_mang      INT;
    v_so_pt_khac_nhau INT;
    v_so_dong_db      INT;
    v_tong_tien_hang  NUMERIC(14, 0);
    v_giam_gia        NUMERIC(14, 0);
    v_thue_suat       NUMERIC(5, 2);
    v_tien_sau_giam   NUMERIC(14, 0);
    v_thue_vat        NUMERIC(14, 0);
BEGIN
    -- Kiem tra mang dau vao
    v_so_pt_mang := COALESCE(array_length(p_mang_ma_ct, 1), 0);
    IF p_mang_ma_ct IS NULL OR v_so_pt_mang = 0 THEN
        RAISE EXCEPTION 'Danh sach dong mon tinh tien khong duoc de trong.'
            USING ERRCODE = 'P0001';
    END IF;

    IF EXISTS (SELECT 1 FROM unnest(p_mang_ma_ct) AS x WHERE x IS NULL) THEN
        RAISE EXCEPTION 'Danh sach ma chi tiet goi mon khong duoc chua gia tri NULL.'
            USING ERRCODE = 'P0001';
    END IF;

    SELECT COUNT(DISTINCT x) INTO v_so_pt_khac_nhau
    FROM unnest(p_mang_ma_ct) AS x;

    IF v_so_pt_khac_nhau <> v_so_pt_mang THEN
        RAISE EXCEPTION 'Danh sach ma chi tiet goi mon bi trung lap.'
            USING ERRCODE = 'P0001';
    END IF;

    -- Kiem tra giam gia & thue suat
    IF COALESCE(p_giam_gia, 0) < 0 THEN
        RAISE EXCEPTION 'So tien giam gia khong duoc am.'
            USING ERRCODE = 'P0001';
    END IF;

    IF COALESCE(p_giam_gia, 0) <> ROUND(COALESCE(p_giam_gia, 0), 0) THEN
        RAISE EXCEPTION 'So tien giam gia (VND) phai la so nguyen.'
            USING ERRCODE = 'P0001';
    END IF;

    v_giam_gia  := COALESCE(p_giam_gia, 0)::NUMERIC(14, 0);
    v_thue_suat := COALESCE(p_thue_suat, 8.00)::NUMERIC(5, 2);

    IF v_thue_suat < 0 OR v_thue_suat > 100 THEN
        RAISE EXCEPTION 'Thue suat VAT phai nam trong khoang 0 den 100%%.'
            USING ERRCODE = 'P0001';
    END IF;

    -- Tinh tong tien hang tu snapshot don_gia_ban cua chi_tiet_goi_mon
    SELECT
        COUNT(*)::INT,
        COALESCE(SUM(ct.so_luong * ct.don_gia_ban), 0)::NUMERIC(14, 0)
    INTO v_so_dong_db, v_tong_tien_hang
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_ct = ANY(p_mang_ma_ct);

    IF v_so_dong_db <> v_so_pt_mang THEN
        RAISE EXCEPTION 'Ton tai ma chi tiet goi mon khong ton tai trong he thong.'
            USING ERRCODE = 'P0001';
    END IF;

    IF v_giam_gia > v_tong_tien_hang THEN
        RAISE EXCEPTION 'Giam gia (% VND) khong duoc vuot qua tong tien hang (% VND).',
            v_giam_gia, v_tong_tien_hang
            USING ERRCODE = 'P0001';
    END IF;

    v_tien_sau_giam := v_tong_tien_hang - v_giam_gia;
    v_thue_vat      := ROUND(v_tien_sau_giam * v_thue_suat / 100.0, 0)::NUMERIC(14, 0);

    RETURN QUERY
    SELECT
        v_tong_tien_hang,
        v_giam_gia,
        v_thue_suat,
        v_thue_vat,
        (v_tien_sau_giam + v_thue_vat)::NUMERIC(14, 0);
END;
$$;


-- ============================================================================
-- 3. FUNCTION XEM TAM TINH READ-ONLY (KHONG GHI DB - GOI LAI fn_tinh_hoa_don)
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_xem_tam_tinh(
    p_ma_phieu   INT,
    p_mang_ma_ct INT[]   DEFAULT NULL,
    p_giam_gia   NUMERIC DEFAULT 0,
    p_thue_suat  NUMERIC DEFAULT 8.00
)
RETURNS TABLE (
    ma_phieu       INT,
    ten_ban        VARCHAR(50),
    so_dong_mon    INT,
    tong_so_luong  INT,
    tong_tien_hang NUMERIC(14, 0),
    giam_gia       NUMERIC(14, 0),
    thue_suat      NUMERIC(5, 2),
    thue_vat       NUMERIC(14, 0),
    thanh_tien     NUMERIC(14, 0)
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_ten_ban          VARCHAR(50);
    v_trang_thai_phieu VARCHAR(20);
    v_mang_ma_ct       INT[];
    v_so_dong_hop_le   INT;
    v_tong_so_luong    INT;
BEGIN
    SELECT b.ten_ban, p.trang_thai
    INTO v_ten_ban, v_trang_thai_phieu
    FROM phieu_goi_mon p
    JOIN ban b ON b.ma_ban = p.ma_ban
    WHERE p.ma_phieu = p_ma_phieu;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Khong tim thay phieu goi mon #%.', p_ma_phieu
            USING ERRCODE = 'P0001';
    END IF;

    IF v_trang_thai_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu #% khong con o trang thai DANG_MO (hien tai: %).',
            p_ma_phieu, v_trang_thai_phieu
            USING ERRCODE = 'P0001';
    END IF;

    -- Neu khong truyen mang -> tu dong lay toan bo mon DA_LEN_MON chua thanh toan cua phieu
    IF p_mang_ma_ct IS NULL OR COALESCE(array_length(p_mang_ma_ct, 1), 0) = 0 THEN
        SELECT ARRAY(
            SELECT ct.ma_ct
            FROM chi_tiet_goi_mon ct
            WHERE ct.ma_phieu = p_ma_phieu
              AND ct.trang_thai = 'DA_LEN_MON'
              AND ct.ma_hd IS NULL
            ORDER BY ct.ma_ct ASC
        ) INTO v_mang_ma_ct;

        IF COALESCE(array_length(v_mang_ma_ct, 1), 0) = 0 THEN
            RAISE EXCEPTION 'Phieu #% hien chua co mon nao DA_LEN_MON va chua thanh toan de tam tinh.',
                p_ma_phieu
                USING ERRCODE = 'P0001';
        END IF;
    ELSE
        v_mang_ma_ct := p_mang_ma_ct;

        -- Kiem tra moi mon duoc chon deu thuoc phieu, DA_LEN_MON va ma_hd IS NULL
        SELECT COUNT(*)::INT
        INTO v_so_dong_hop_le
        FROM chi_tiet_goi_mon ct
        WHERE ct.ma_ct = ANY(v_mang_ma_ct)
          AND ct.ma_phieu = p_ma_phieu
          AND ct.trang_thai = 'DA_LEN_MON'
          AND ct.ma_hd IS NULL;

        IF v_so_dong_hop_le <> array_length(v_mang_ma_ct, 1) THEN
            RAISE EXCEPTION 'Co dong mon khong thuoc phieu #%, chua DA_LEN_MON hoac da thanh toan.',
                p_ma_phieu
                USING ERRCODE = 'P0001';
        END IF;
    END IF;

    SELECT COALESCE(SUM(ct.so_luong), 0)::INT
    INTO v_tong_so_luong
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_ct = ANY(v_mang_ma_ct);

    RETURN QUERY
    SELECT
        p_ma_phieu,
        v_ten_ban,
        array_length(v_mang_ma_ct, 1)::INT,
        v_tong_so_luong,
        t.tong_tien_hang,
        t.giam_gia,
        t.thue_suat,
        t.thue_vat,
        t.thanh_tien
    FROM fn_tinh_hoa_don(v_mang_ma_ct, p_giam_gia, p_thue_suat) t;
END;
$$;


-- ============================================================================
-- 4. FUNCTION THONG KE DOANH THU THEO NGAY (TOI UU QUA idx_hoa_don_thoi_gian_lap)
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_thong_ke_doanh_thu(
    p_tu  TIMESTAMPTZ,
    p_den TIMESTAMPTZ
)
RETURNS TABLE (
    ngay           DATE,
    so_hoa_don     BIGINT,
    tong_tien_hang NUMERIC(14, 0),
    tong_giam_gia  NUMERIC(14, 0),
    tong_thue_vat  NUMERIC(14, 0),
    tong_doanh_thu NUMERIC(14, 0)
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF p_tu IS NULL OR p_den IS NULL THEN
        RAISE EXCEPTION 'Thoi gian bat dau va ket thuc khong duoc de trong.'
            USING ERRCODE = 'P0001';
    END IF;

    IF p_tu > p_den THEN
        RAISE EXCEPTION 'Thoi gian bat dau khong duoc lon hon thoi gian ket thuc.'
            USING ERRCODE = 'P0001';
    END IF;

    RETURN QUERY
    SELECT
        (hd.thoi_gian_lap AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE AS ngay,
        COUNT(hd.ma_hd)::BIGINT                                  AS so_hoa_don,
        SUM(hd.tong_tien_hang)::NUMERIC(14, 0)                   AS tong_tien_hang,
        SUM(hd.giam_gia)::NUMERIC(14, 0)                         AS tong_giam_gia,
        SUM(hd.thue_vat)::NUMERIC(14, 0)                         AS tong_thue_vat,
        SUM(hd.thanh_tien)::NUMERIC(14, 0)                       AS tong_doanh_thu
    FROM hoa_don hd
    WHERE hd.thoi_gian_lap >= p_tu
      AND hd.thoi_gian_lap <= p_den
    GROUP BY (hd.thoi_gian_lap AT TIME ZONE 'Asia/Ho_Chi_Minh')::DATE
    ORDER BY ngay ASC;
END;
$$;


-- ============================================================================
-- 5. VIEW BAO CAO TOP MON BAN CHAY & BAO CAO HAO HUT THEO LY DO
-- ============================================================================
CREATE OR REPLACE VIEW vw_top_mon_ban_chay AS
SELECT
    m.ma_mon,
    m.ten_mon,
    dm.ten_dm,
    COUNT(cthd.ma_ct_hd)::BIGINT            AS so_lan_goi,
    SUM(cthd.so_luong)::BIGINT              AS tong_so_luong_ban,
    SUM(cthd.thanh_tien_dong)::NUMERIC(14,0) AS tong_doanh_thu
FROM chi_tiet_hoa_don cthd
JOIN chi_tiet_goi_mon ctgm ON ctgm.ma_ct = cthd.ma_ct_goi_mon
JOIN mon_an m              ON m.ma_mon   = ctgm.ma_mon
JOIN danh_muc dm           ON dm.ma_dm   = m.ma_dm
GROUP BY m.ma_mon, m.ten_mon, dm.ten_dm
ORDER BY tong_so_luong_ban DESC, tong_doanh_thu DESC, m.ma_mon ASC;

CREATE OR REPLACE VIEW vw_bao_cao_hao_hut_theo_ly_do AS
SELECT
    CASE
        WHEN ct.ma_ly_do IN ('SAI_MON', 'MON_LOI') THEN 'LOI_VAN_HANH'
        WHEN ct.ma_ly_do = 'QUAN_TANG'             THEN 'QUAN_TANG'
        WHEN ct.ma_ly_do = 'KHACH_BO_VE'           THEN 'KHACH_BO_VE'
        ELSE 'KHAC'
    END                                                     AS nhom_ly_do,
    ct.ma_ly_do,
    COUNT(ct.ma_ct)::BIGINT                                 AS so_luot_huy,
    SUM(ct.so_luong)::BIGINT                                AS tong_so_luong_mon,
    SUM(ct.so_luong * ct.don_gia_ban)::NUMERIC(14, 0)       AS tong_gia_tri_hao_hut
FROM chi_tiet_goi_mon ct
WHERE ct.trang_thai = 'HUY_HAO_HUT'
GROUP BY
    CASE
        WHEN ct.ma_ly_do IN ('SAI_MON', 'MON_LOI') THEN 'LOI_VAN_HANH'
        WHEN ct.ma_ly_do = 'QUAN_TANG'             THEN 'QUAN_TANG'
        WHEN ct.ma_ly_do = 'KHACH_BO_VE'           THEN 'KHACH_BO_VE'
        ELSE 'KHAC'
    END,
    ct.ma_ly_do
ORDER BY tong_gia_tri_hao_hut DESC, ct.ma_ly_do ASC;


-- ============================================================================
-- 6. STORED PROCEDURE THANH TOAN & TACH HOA DON (SPLIT BILL 1-N, H1, H5)
--    Thu tu khoa toan cuc: ban -> phieu_goi_mon -> chi_tiet_goi_mon (ma_ct ASC)
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_thanh_toan_hoa_don(
    p_ma_phieu     INT,
    p_mang_ma_ct   INT[],
    p_giam_gia     NUMERIC,
    p_thue_suat    NUMERIC,
    p_hinh_thuc_tt VARCHAR,
    p_ghi_chu      TEXT,
    OUT p_ma_hd    INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv_lap        INT;
    v_db_role          VARCHAR(100);
    v_ma_ban_truoc     INT;
    v_ma_ban_sau       INT;
    v_trang_thai_phieu VARCHAR(20);
    v_mang_sorted      INT[];
    v_so_pt_mang       INT;
    v_so_pt_khac_nhau  INT;
    v_so_dong_tim_thay INT;
    v_so_mon_sai_phieu INT;
    v_so_mon_da_tt     INT;
    v_so_mon_chua_len  INT;
    v_so_mon_con_lai   INT;
    v_da_dong_phieu    BOOLEAN := FALSE;
    v_tong_tien_hang   NUMERIC(14, 0);
    v_giam_gia         NUMERIC(14, 0);
    v_thue_suat        NUMERIC(5, 2);
    v_thue_vat         NUMERIC(14, 0);
    v_thanh_tien       NUMERIC(14, 0);
BEGIN
    -- 1. Doc ngu canh nhan vien & kiem tra tham so co ban
    v_ma_nv_lap := NULLIF(current_setting('app.ma_nv', true), '')::INT;
    IF v_ma_nv_lap IS NULL THEN
        RAISE EXCEPTION 'Thieu thong tin nhan vien lap hoa don (app.ma_nv).'
            USING ERRCODE = 'P0001';
    END IF;
    v_db_role := COALESCE(NULLIF(current_setting('app.db_role', true), ''), current_user);

    IF p_hinh_thuc_tt IS NULL OR p_hinh_thuc_tt NOT IN ('TIEN_MAT', 'CHUYEN_KHOAN', 'THE') THEN
        RAISE EXCEPTION 'Hinh thuc thanh toan khong hop le (chi chap nhan TIEN_MAT, CHUYEN_KHOAN, THE).'
            USING ERRCODE = 'P0001';
    END IF;

    v_so_pt_mang := COALESCE(array_length(p_mang_ma_ct, 1), 0);
    IF p_mang_ma_ct IS NULL OR v_so_pt_mang = 0 THEN
        RAISE EXCEPTION 'Phai chon it nhat 1 dong mon de thanh toan.'
            USING ERRCODE = 'P0001';
    END IF;

    IF EXISTS (SELECT 1 FROM unnest(p_mang_ma_ct) AS x WHERE x IS NULL) THEN
        RAISE EXCEPTION 'Danh sach dong mon thanh toan khong duoc chua gia tri NULL.'
            USING ERRCODE = 'P0001';
    END IF;

    SELECT COUNT(DISTINCT x) INTO v_so_pt_khac_nhau FROM unnest(p_mang_ma_ct) AS x;
    IF v_so_pt_khac_nhau <> v_so_pt_mang THEN
        RAISE EXCEPTION 'Danh sach dong mon thanh toan bi trung lap.'
            USING ERRCODE = 'P0001';
    END IF;

    SELECT ARRAY(SELECT x FROM unnest(p_mang_ma_ct) AS x ORDER BY x ASC)
    INTO v_mang_sorted;

    -- 2. Khoa theo dung thu tu toan cuc: ban -> phieu_goi_mon -> chi_tiet_goi_mon (ma_ct ASC)
    SELECT p.ma_ban INTO v_ma_ban_truoc
    FROM phieu_goi_mon p
    WHERE p.ma_phieu = p_ma_phieu;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Khong tim thay phieu goi mon #%.', p_ma_phieu
            USING ERRCODE = 'P0001';
    END IF;

    -- Khoa BAN truoc
    PERFORM 1 FROM ban WHERE ma_ban = v_ma_ban_truoc FOR UPDATE;

    -- Khoa PHIEU_GOI_MON FOR UPDATE (Chong H1: goi mon dong thoi luc dong phieu)
    SELECT p.ma_ban, p.trang_thai
    INTO v_ma_ban_sau, v_trang_thai_phieu
    FROM phieu_goi_mon p
    WHERE p.ma_phieu = p_ma_phieu
    FOR UPDATE;

    IF v_ma_ban_sau <> v_ma_ban_truoc THEN
        RAISE EXCEPTION 'Phieu #% vua duoc chuyen sang ban khac, vui long thuc hien lai thanh toan.',
            p_ma_phieu
            USING ERRCODE = '40001';
    END IF;

    IF v_trang_thai_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu #% khong o trang thai DANG_MO (hien tai: %), khong the thanh toan.',
            p_ma_phieu, v_trang_thai_phieu
            USING ERRCODE = 'P0001';
    END IF;

    -- Khoa cac dong CHI_TIET_GOI_MON theo ma_ct ASC
    PERFORM ct.ma_ct
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_ct = ANY(v_mang_sorted)
    ORDER BY ct.ma_ct ASC
    FOR UPDATE;

    -- 3. Kiem tra tinh hop le cua toan bo dong mon duoc chon
    SELECT
        COUNT(*)::INT,
        COUNT(*) FILTER (WHERE ct.ma_phieu <> p_ma_phieu)::INT,
        COUNT(*) FILTER (WHERE ct.ma_hd IS NOT NULL)::INT,
        COUNT(*) FILTER (WHERE ct.trang_thai <> 'DA_LEN_MON')::INT
    INTO v_so_dong_tim_thay, v_so_mon_sai_phieu, v_so_mon_da_tt, v_so_mon_chua_len
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_ct = ANY(v_mang_sorted);

    IF v_so_dong_tim_thay <> v_so_pt_mang THEN
        RAISE EXCEPTION 'Co dong mon khong ton tai trong he thong.'
            USING ERRCODE = 'P0001';
    END IF;

    IF v_so_mon_sai_phieu > 0 THEN
        RAISE EXCEPTION 'Co % dong mon khong thuoc phieu #%.', v_so_mon_sai_phieu, p_ma_phieu
            USING ERRCODE = 'P0001';
    END IF;

    IF v_so_mon_da_tt > 0 THEN
        RAISE EXCEPTION 'Co % dong mon da duoc thanh toan o hoa don khac (chong tinh tien 2 lan).',
            v_so_mon_da_tt
            USING ERRCODE = '23505';
    END IF;

    IF v_so_mon_chua_len > 0 THEN
        RAISE EXCEPTION 'Co % dong mon chua o trang thai DA_LEN_MON (dang cho/dang nau hoac da huy), khong the thanh toan.',
            v_so_mon_chua_len
            USING ERRCODE = 'P0001';
    END IF;

    -- 4. Goi ham tinh tien duy nhat fn_tinh_hoa_don (H5)
    SELECT t.tong_tien_hang, t.giam_gia, t.thue_suat, t.thue_vat, t.thanh_tien
    INTO v_tong_tien_hang, v_giam_gia, v_thue_suat, v_thue_vat, v_thanh_tien
    FROM fn_tinh_hoa_don(v_mang_sorted, p_giam_gia, p_thue_suat) t;

    -- 5. Tao HOA_DON (bat bien)
    INSERT INTO hoa_don (
        ma_phieu, ma_nv_lap, tong_tien_hang, giam_gia,
        thue_suat, thue_vat, thanh_tien, hinh_thuc_tt, ghi_chu
    )
    VALUES (
        p_ma_phieu, v_ma_nv_lap, v_tong_tien_hang, v_giam_gia,
        v_thue_suat, v_thue_vat, v_thanh_tien, p_hinh_thuc_tt, p_ghi_chu
    )
    RETURNING ma_hd INTO p_ma_hd;

    -- 6. Chep snapshot sang CHI_TIET_HOA_DON (UNIQUE(ma_ct_goi_mon) chong tinh trung muc Schema)
    INSERT INTO chi_tiet_hoa_don (
        ma_hd, ma_ct_goi_mon, ten_mon_snapshot, so_luong, don_gia, thanh_tien_dong
    )
    SELECT
        p_ma_hd,
        ct.ma_ct,
        m.ten_mon,
        ct.so_luong,
        ct.don_gia_ban,
        (ct.so_luong * ct.don_gia_ban)::NUMERIC(14, 0)
    FROM chi_tiet_goi_mon ct
    JOIN mon_an m ON m.ma_mon = ct.ma_mon
    WHERE ct.ma_ct = ANY(v_mang_sorted)
    ORDER BY ct.ma_ct ASC;

    -- 7. Danh dau ma_hd tren chi_tiet_goi_mon
    UPDATE chi_tiet_goi_mon
    SET ma_hd = p_ma_hd
    WHERE ma_ct = ANY(v_mang_sorted);

    -- 8. Quet phieu: CHI dong phieu & tra ban TRONG khi KHONG CON mon nao chua huy co ma_hd IS NULL
    SELECT COUNT(*)::INT
    INTO v_so_mon_con_lai
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_phieu = p_ma_phieu
      AND ct.trang_thai NOT IN ('DA_HUY', 'HUY_HAO_HUT')
      AND ct.ma_hd IS NULL;

    IF v_so_mon_con_lai = 0 THEN
        UPDATE phieu_goi_mon
        SET trang_thai     = 'DA_THANH_TOAN',
            thoi_gian_dong = NOW()
        WHERE ma_phieu = p_ma_phieu;

        UPDATE ban
        SET trang_thai = 'TRONG'
        WHERE ma_ban = v_ma_ban_sau;

        v_da_dong_phieu := TRUE;
    END IF;

    -- 9. Ghi Nhat ky thao tac (Audit Log)
    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_moi, ma_nv_thuc_hien, db_user, chi_tiet
    )
    VALUES (
        'hoa_don', p_ma_hd, 'THANH_TOAN_HOA_DON', 'THANH_CONG',
        jsonb_build_object(
            'ma_hd', p_ma_hd,
            'ma_phieu', p_ma_phieu,
            'mang_ma_ct', v_mang_sorted,
            'tong_tien_hang', v_tong_tien_hang,
            'giam_gia', v_giam_gia,
            'thue_suat', v_thue_suat,
            'thue_vat', v_thue_vat,
            'thanh_tien', v_thanh_tien,
            'hinh_thuc_tt', p_hinh_thuc_tt,
            'da_dong_phieu', v_da_dong_phieu
        ),
        v_ma_nv_lap, v_db_role,
        CASE
            WHEN v_da_dong_phieu THEN
                format('Thanh toan hoa don #%s (phieu #%s) va dong phieu, tra ban TRONG.', p_ma_hd, p_ma_phieu)
            ELSE
                format('Tach thanh toan hoa don #%s (phieu #%s); con %s dong mon chua thanh toan.', p_ma_hd, p_ma_phieu, v_so_mon_con_lai)
        END
    );
END;
$$;


-- ============================================================================
-- 7. STORED PROCEDURE DONG PHIEU KHONG THU TIEN (PIN QUAN LY - H4)
--    Dung khi 100% mon tren phieu da DA_HUY / HUY_HAO_HUT (VD: KHACH_BO_VE)
--    Thu tu khoa toan cuc: ban -> phieu_goi_mon -> chi_tiet_goi_mon (ma_ct ASC)
-- ============================================================================
CREATE OR REPLACE PROCEDURE sp_dong_phieu_khong_thu_tien(
    p_ma_phieu    INT,
    p_ma_nv_duyet INT,
    p_pin         TEXT,
    p_ly_do       TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ma_nv_thuc_hien   INT;
    v_db_role           VARCHAR(100);
    v_ma_ban_truoc      INT;
    v_ma_ban_sau        INT;
    v_trang_thai_phieu  VARCHAR(20);
    v_so_mon_chua_huy   INT;
    v_so_hd_da_xuat     INT;
BEGIN
    IF NULLIF(TRIM(p_ly_do), '') IS NULL THEN
        RAISE EXCEPTION 'Bat buoc nhap ly do dong phieu khong thu tien.'
            USING ERRCODE = 'P0001';
    END IF;

    v_ma_nv_thuc_hien := COALESCE(NULLIF(current_setting('app.ma_nv', true), '')::INT, p_ma_nv_duyet);
    v_db_role         := COALESCE(NULLIF(current_setting('app.db_role', true), ''), current_user);

    -- 1. Xac thuc PIN Quan ly qua ham dung chung fn_xac_thuc_pin_quan_ly (TV1)
    IF p_ma_nv_duyet IS NULL OR NULLIF(p_pin, '') IS NULL
       OR NOT fn_xac_thuc_pin_quan_ly(p_ma_nv_duyet, p_pin) THEN
        RAISE EXCEPTION 'Xac thuc PIN Quan ly that bai (sai ma nhan vien, khong phai Quan ly hoac sai PIN).'
            USING ERRCODE = '42501';
    END IF;

    -- 2. Khoa theo dung thu tu toan cuc: ban -> phieu_goi_mon -> chi_tiet_goi_mon
    SELECT p.ma_ban INTO v_ma_ban_truoc
    FROM phieu_goi_mon p
    WHERE p.ma_phieu = p_ma_phieu;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Khong tim thay phieu goi mon #%.', p_ma_phieu
            USING ERRCODE = 'P0001';
    END IF;

    PERFORM 1 FROM ban WHERE ma_ban = v_ma_ban_truoc FOR UPDATE;

    SELECT p.ma_ban, p.trang_thai
    INTO v_ma_ban_sau, v_trang_thai_phieu
    FROM phieu_goi_mon p
    WHERE p.ma_phieu = p_ma_phieu
    FOR UPDATE;

    IF v_ma_ban_sau <> v_ma_ban_truoc THEN
        RAISE EXCEPTION 'Phieu #% vua duoc chuyen sang ban khac, vui long thu lai.',
            p_ma_phieu
            USING ERRCODE = '40001';
    END IF;

    IF v_trang_thai_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION 'Phieu #% khong o trang thai DANG_MO (hien tai: %).',
            p_ma_phieu, v_trang_thai_phieu
            USING ERRCODE = 'P0001';
    END IF;

    PERFORM ct.ma_ct
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_phieu = p_ma_phieu
    ORDER BY ct.ma_ct ASC
    FOR UPDATE;

    -- 3. Kiem tra phieu chua phat sinh hoa don nao va 100% mon da huy
    SELECT COUNT(*)::INT INTO v_so_hd_da_xuat
    FROM hoa_don
    WHERE ma_phieu = p_ma_phieu;

    IF v_so_hd_da_xuat > 0 THEN
        RAISE EXCEPTION 'Phieu #% da co % hoa don thanh toan, khong the dong phieu khong thu tien (DA_HUY).',
            p_ma_phieu, v_so_hd_da_xuat
            USING ERRCODE = 'P0001';
    END IF;

    SELECT COUNT(*)::INT INTO v_so_mon_chua_huy
    FROM chi_tiet_goi_mon ct
    WHERE ct.ma_phieu = p_ma_phieu
      AND ct.trang_thai NOT IN ('DA_HUY', 'HUY_HAO_HUT');

    IF v_so_mon_chua_huy > 0 THEN
        RAISE EXCEPTION 'Phieu #% van con % dong mon chua huy, khong the dong phieu khong thu tien.',
            p_ma_phieu, v_so_mon_chua_huy
            USING ERRCODE = 'P0001';
    END IF;

    -- 4. Dong phieu (DA_HUY) & tra ban (TRONG)
    UPDATE phieu_goi_mon
    SET trang_thai     = 'DA_HUY',
        thoi_gian_dong = NOW(),
        ghi_chu        = COALESCE(ghi_chu || ' | ', '') || 'Dong 0d: ' || TRIM(p_ly_do)
    WHERE ma_phieu = p_ma_phieu;

    UPDATE ban
    SET trang_thai = 'TRONG'
    WHERE ma_ban = v_ma_ban_sau;

    -- 5. Ghi Nhat ky thao tac
    INSERT INTO nhat_ky_thao_tac (
        bang_tac_dong, ma_ban_ghi, hanh_dong, trang_thai_ket_qua,
        gia_tri_cu, gia_tri_moi, ma_nv_thuc_hien, ma_nv_duyet,
        db_user, ma_ly_do, chi_tiet
    )
    VALUES (
        'phieu_goi_mon', p_ma_phieu, 'DONG_PHIEU_KHONG_THU_TIEN', 'THANH_CONG',
        jsonb_build_object('trang_thai', 'DANG_MO', 'ma_ban', v_ma_ban_sau),
        jsonb_build_object('trang_thai', 'DA_HUY', 'ban_trang_thai', 'TRONG'),
        v_ma_nv_thuc_hien, p_ma_nv_duyet,
        v_db_role, 'KHACH_BO_VE', TRIM(p_ly_do)
    );
END;
$$;


-- ============================================================================
-- 8. PHAN QUYEN RBAC CHO PHAN HE THU NGAN & BAO CAO (H2)
-- ============================================================================
-- Quyen doc/ghi toi thieu cho role_thungan (khong cap UPDATE/DELETE tren hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac)
GRANT SELECT ON ban, danh_muc, mon_an, phieu_goi_mon, chi_tiet_goi_mon, hoa_don, chi_tiet_hoa_don TO role_thungan;
GRANT SELECT (ma_nv, ho_ten, vai_tro, is_active) ON nhan_vien TO role_thungan;
GRANT INSERT ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac TO role_thungan;
GRANT UPDATE ON phieu_goi_mon, chi_tiet_goi_mon TO role_thungan;
REVOKE UPDATE ON ban FROM role_thungan;
GRANT UPDATE (trang_thai) ON ban TO role_thungan;
GRANT USAGE, SELECT ON SEQUENCE hoa_don_ma_hd_seq, chi_tiet_hoa_don_ma_ct_hd_seq, nhat_ky_thao_tac_ma_log_seq TO role_thungan;
REVOKE UPDATE, DELETE ON hoa_don, chi_tiet_hoa_don, nhat_ky_thao_tac FROM role_thungan;

-- Functions & Procedures Thu ngan: chi cap cho role_thungan va role_quanly
REVOKE ALL ON FUNCTION fn_tinh_hoa_don(INT[], NUMERIC, NUMERIC) FROM PUBLIC, app_pool, role_phucvu, role_bep;
GRANT EXECUTE ON FUNCTION fn_tinh_hoa_don(INT[], NUMERIC, NUMERIC) TO role_thungan, role_quanly;

REVOKE ALL ON FUNCTION fn_xem_tam_tinh(INT, INT[], NUMERIC, NUMERIC) FROM PUBLIC, app_pool, role_phucvu, role_bep;
GRANT EXECUTE ON FUNCTION fn_xem_tam_tinh(INT, INT[], NUMERIC, NUMERIC) TO role_thungan, role_quanly;

REVOKE ALL ON PROCEDURE sp_thanh_toan_hoa_don(INT, INT[], NUMERIC, NUMERIC, VARCHAR, TEXT, OUT INT) FROM PUBLIC, app_pool, role_phucvu, role_bep;
GRANT EXECUTE ON PROCEDURE sp_thanh_toan_hoa_don(INT, INT[], NUMERIC, NUMERIC, VARCHAR, TEXT, OUT INT) TO role_thungan, role_quanly;

REVOKE ALL ON PROCEDURE sp_dong_phieu_khong_thu_tien(INT, INT, TEXT, TEXT) FROM PUBLIC, app_pool, role_phucvu, role_bep;
GRANT EXECUTE ON PROCEDURE sp_dong_phieu_khong_thu_tien(INT, INT, TEXT, TEXT) TO role_thungan, role_quanly;

-- Bao cao & Thong ke: chi cap cho role_quanly
REVOKE ALL ON FUNCTION fn_thong_ke_doanh_thu(TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan;
GRANT EXECUTE ON FUNCTION fn_thong_ke_doanh_thu(TIMESTAMPTZ, TIMESTAMPTZ) TO role_quanly;

REVOKE ALL ON vw_top_mon_ban_chay, vw_bao_cao_hao_hut_theo_ly_do FROM PUBLIC, app_pool, role_phucvu, role_bep, role_thungan;
GRANT SELECT ON vw_top_mon_ban_chay, vw_bao_cao_hao_hut_theo_ly_do TO role_quanly;