-- ============================================================================
-- PROJECT: HE THONG QUAN LY DAT MON TAI NHA HANG (9 BANG CHUAN 3NF)
-- FILE:    01_schema_tables.sql
-- HQTCSDL: PostgreSQL 14+
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

DROP TABLE IF EXISTS nhat_ky_thao_tac CASCADE;
DROP TABLE IF EXISTS chi_tiet_hoa_don CASCADE;
DROP TABLE IF EXISTS chi_tiet_goi_mon CASCADE;
DROP TABLE IF EXISTS hoa_don CASCADE;
DROP TABLE IF EXISTS phieu_goi_mon CASCADE;
DROP TABLE IF EXISTS mon_an CASCADE;
DROP TABLE IF EXISTS danh_muc CASCADE;
DROP TABLE IF EXISTS ban CASCADE;
DROP TABLE IF EXISTS nhan_vien CASCADE;

-- BANG 1: nhan_vien
CREATE TABLE nhan_vien (
    ma_nv          SERIAL PRIMARY KEY,
    ho_ten         VARCHAR(100) NOT NULL,
    tai_khoan      VARCHAR(50)  NOT NULL UNIQUE,
    mat_khau_hash  TEXT         NOT NULL,
    pin_hash       TEXT,
    vai_tro        VARCHAR(20)  NOT NULL
                   CHECK (vai_tro IN ('PHUC_VU', 'BEP', 'THU_NGAN', 'QUAN_LY')),
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE,
    ngay_tao       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_nv_quanly_phai_co_pin
        CHECK (vai_tro <> 'QUAN_LY' OR pin_hash IS NOT NULL)
);

-- BANG 2: ban
CREATE TABLE ban (
    ma_ban         SERIAL PRIMARY KEY,
    ten_ban        VARCHAR(50)  NOT NULL UNIQUE,
    khu_vuc        VARCHAR(50)  NOT NULL,
    suc_chua       INT          NOT NULL CHECK (suc_chua > 0),
    trang_thai     VARCHAR(20)  NOT NULL DEFAULT 'TRONG'
                   CHECK (trang_thai IN ('TRONG', 'CO_KHACH', 'BAO_TRI')),
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE
);

-- BANG 3: danh_muc
CREATE TABLE danh_muc (
    ma_dm          SERIAL PRIMARY KEY,
    ten_dm         VARCHAR(100) NOT NULL UNIQUE,
    mo_ta          TEXT,
    is_active      BOOLEAN      NOT NULL DEFAULT TRUE
);

-- BANG 4: mon_an
CREATE TABLE mon_an (
    ma_mon         SERIAL PRIMARY KEY,
    ma_dm          INT            NOT NULL REFERENCES danh_muc(ma_dm) ON DELETE RESTRICT,
    ten_mon        VARCHAR(150)   NOT NULL UNIQUE,
    don_gia        NUMERIC(14, 0) NOT NULL CHECK (don_gia >= 0),
    don_vi_tinh    VARCHAR(30)    NOT NULL DEFAULT 'Phần',
    can_che_bien   BOOLEAN        NOT NULL DEFAULT TRUE,
    trang_thai     VARCHAR(20)    NOT NULL DEFAULT 'DANG_BAN'
                   CHECK (trang_thai IN ('DANG_BAN', 'TAM_HET', 'NGUNG_BAN'))
);

-- BANG 5: phieu_goi_mon
CREATE TABLE phieu_goi_mon (
    ma_phieu       SERIAL PRIMARY KEY,
    ma_ban         INT         NOT NULL REFERENCES ban(ma_ban) ON DELETE RESTRICT,
    ma_ban_goc     INT         NOT NULL REFERENCES ban(ma_ban) ON DELETE RESTRICT,
    ma_nv_mo       INT         NOT NULL REFERENCES nhan_vien(ma_nv) ON DELETE RESTRICT,
    thoi_gian_mo   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    thoi_gian_dong TIMESTAMPTZ,
    trang_thai     VARCHAR(20) NOT NULL DEFAULT 'DANG_MO'
                   CHECK (trang_thai IN ('DANG_MO', 'DA_THANH_TOAN', 'DA_HUY')),
    ghi_chu        TEXT,
    CONSTRAINT chk_phieu_thoi_gian
        CHECK (thoi_gian_dong IS NULL OR thoi_gian_dong >= thoi_gian_mo)
);

-- BANG 6: hoa_don (Split Bill 1-N; moi hoa don da thanh toan & bat bien tuyet doi)
CREATE TABLE hoa_don (
    ma_hd          SERIAL PRIMARY KEY,
    ma_phieu       INT            NOT NULL REFERENCES phieu_goi_mon(ma_phieu) ON DELETE RESTRICT,
    ma_nv_lap      INT            NOT NULL REFERENCES nhan_vien(ma_nv) ON DELETE RESTRICT,
    thoi_gian_lap  TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    tong_tien_hang NUMERIC(14, 0) NOT NULL CHECK (tong_tien_hang >= 0),
    giam_gia       NUMERIC(14, 0) NOT NULL DEFAULT 0 CHECK (giam_gia >= 0),
    thue_suat      NUMERIC(5, 2)  NOT NULL DEFAULT 8.00
                   CHECK (thue_suat >= 0 AND thue_suat <= 100),
    thue_vat       NUMERIC(14, 0) NOT NULL DEFAULT 0 CHECK (thue_vat >= 0),
    thanh_tien     NUMERIC(14, 0) NOT NULL CHECK (thanh_tien >= 0),
    hinh_thuc_tt   VARCHAR(20)    NOT NULL
                   CHECK (hinh_thuc_tt IN ('TIEN_MAT', 'CHUYEN_KHOAN', 'THE')),
    ghi_chu        TEXT,
    CONSTRAINT chk_hd_giam_gia_hop_le CHECK (giam_gia <= tong_tien_hang),
    CONSTRAINT chk_hd_thanh_tien      CHECK (thanh_tien = (tong_tien_hang - giam_gia) + thue_vat)
);

-- BANG 7: chi_tiet_goi_mon
CREATE TABLE chi_tiet_goi_mon (
    ma_ct                 SERIAL PRIMARY KEY,
    ma_phieu              INT            NOT NULL REFERENCES phieu_goi_mon(ma_phieu) ON DELETE RESTRICT,
    ma_mon                INT            NOT NULL REFERENCES mon_an(ma_mon) ON DELETE RESTRICT,
    ma_hd                 INT            REFERENCES hoa_don(ma_hd) ON DELETE RESTRICT,
    so_luong              INT            NOT NULL CHECK (so_luong > 0),
    don_gia_ban           NUMERIC(14, 0) NOT NULL CHECK (don_gia_ban >= 0),
    loai_phuc_vu          VARCHAR(20)    NOT NULL DEFAULT 'TAI_BAN'
                          CHECK (loai_phuc_vu IN ('TAI_BAN', 'MANG_VE')),
    trang_thai            VARCHAR(20)    NOT NULL DEFAULT 'CHO_CHE_BIEN'
                          CHECK (trang_thai IN (
                              'CHO_CHE_BIEN', 'DANG_CHE_BIEN', 'DA_LEN_MON', 'DA_HUY', 'HUY_HAO_HUT'
                          )),
    ghi_chu               TEXT,
    thoi_gian_goi         TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    thoi_gian_bat_dau_nau TIMESTAMPTZ,
    thoi_gian_hoan_thanh  TIMESTAMPTZ,
    ma_nv_duyet           INT            REFERENCES nhan_vien(ma_nv) ON DELETE RESTRICT,
    ma_ly_do              VARCHAR(30)
                          CHECK (ma_ly_do IN (
                              'SAI_MON', 'MON_LOI', 'KHACH_DOI_Y',
                              'KHACH_BO_VE', 'QUAN_TANG', 'DIEU_CHINH_SL'
                          )),
    ghi_chu_ly_do         TEXT,
    CONSTRAINT chk_ctgm_huy_hao_hut CHECK (
        trang_thai <> 'HUY_HAO_HUT'
        OR (ma_nv_duyet IS NOT NULL AND ma_ly_do IS NOT NULL)
    ),
    CONSTRAINT chk_ctgm_huy_khong_gan_hd CHECK (
        trang_thai NOT IN ('DA_HUY', 'HUY_HAO_HUT') OR ma_hd IS NULL
    )
);

-- BANG 8: chi_tiet_hoa_don (Append-only; UNIQUE(ma_ct_goi_mon) chong tinh tien 2 lan)
CREATE TABLE chi_tiet_hoa_don (
    ma_ct_hd         SERIAL PRIMARY KEY,
    ma_hd            INT            NOT NULL REFERENCES hoa_don(ma_hd) ON DELETE RESTRICT,
    ma_ct_goi_mon    INT            NOT NULL UNIQUE REFERENCES chi_tiet_goi_mon(ma_ct) ON DELETE RESTRICT,
    ten_mon_snapshot VARCHAR(150)   NOT NULL,
    so_luong         INT            NOT NULL CHECK (so_luong > 0),
    don_gia          NUMERIC(14, 0) NOT NULL CHECK (don_gia >= 0),
    thanh_tien_dong  NUMERIC(14, 0) NOT NULL CHECK (thanh_tien_dong = so_luong * don_gia)
);

-- BANG 9: nhat_ky_thao_tac
CREATE TABLE nhat_ky_thao_tac (
    ma_log             BIGSERIAL    PRIMARY KEY,
    bang_tac_dong      VARCHAR(50)  NOT NULL,
    ma_ban_ghi         INT,
    hanh_dong          VARCHAR(50)  NOT NULL,
    trang_thai_ket_qua VARCHAR(20)  NOT NULL DEFAULT 'THANH_CONG'
                       CHECK (trang_thai_ket_qua IN ('THANH_CONG', 'THAT_BAI')),
    gia_tri_cu         JSONB,
    gia_tri_moi        JSONB,
    ma_nv_thuc_hien    INT          REFERENCES nhan_vien(ma_nv) ON DELETE RESTRICT,
    ma_nv_duyet        INT          REFERENCES nhan_vien(ma_nv) ON DELETE RESTRICT,
    db_user            VARCHAR(100) NOT NULL DEFAULT current_user,
    ma_ly_do           VARCHAR(30),
    chi_tiet           TEXT,
    thoi_gian          TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- PARTIAL UNIQUE INDEX (BR01)
CREATE UNIQUE INDEX uq_ban_phieu_mo
    ON phieu_goi_mon (ma_ban) WHERE trang_thai = 'DANG_MO';

-- PERFORMANCE INDEXES
CREATE INDEX idx_phieu_goi_mon_trang_thai ON phieu_goi_mon (trang_thai, ma_ban);
CREATE INDEX idx_ctgm_ma_phieu_trang_thai ON chi_tiet_goi_mon (ma_phieu, trang_thai);
CREATE INDEX idx_ctgm_man_hinh_bep        ON chi_tiet_goi_mon (thoi_gian_goi ASC)
    WHERE trang_thai IN ('CHO_CHE_BIEN', 'DANG_CHE_BIEN');
CREATE INDEX idx_ctgm_ma_hd               ON chi_tiet_goi_mon (ma_hd)
    WHERE ma_hd IS NOT NULL;
CREATE INDEX idx_hoa_don_thoi_gian_lap    ON hoa_don (thoi_gian_lap);
CREATE INDEX idx_hoa_don_ma_phieu         ON hoa_don (ma_phieu);
CREATE INDEX idx_cthd_ma_hd               ON chi_tiet_hoa_don (ma_hd);
CREATE INDEX idx_nhat_ky_thoi_gian        ON nhat_ky_thao_tac (thoi_gian DESC);
CREATE INDEX idx_nhat_ky_bang_ban_ghi     ON nhat_ky_thao_tac (bang_tac_dong, ma_ban_ghi);