-- ============================================================================
-- PROJECT: HE THONG QUAN LY DAT MON TAI NHA HANG (GOI B1 - 9 BANG CHUAN 3NF)
-- FILE:    05_seed_data.sql
-- OWNER:   Thanh vien 3 (Seed Data: 15 ban, 30 mon, 4 NV, 450 hoa don lich su)
-- ============================================================================

-- 1. DAM BAO 4 NHAN VIEN MAU (Mat khau: '123456', PIN Quan ly: '9999')
INSERT INTO nhan_vien (ho_ten, tai_khoan, mat_khau_hash, pin_hash, vai_tro)
VALUES
    (N'Nguyễn Văn An',  'pv_an',     crypt('123456', gen_salt('bf')), NULL,                          'PHUC_VU'),
    (N'Trần Văn Cường', 'bep_cuong', crypt('123456', gen_salt('bf')), NULL,                          'BEP'),
    (N'Lê Thị Bình',    'tn_binh',   crypt('123456', gen_salt('bf')), NULL,                          'THU_NGAN'),
    (N'Phạm Thị Chi',   'ql_chi',    crypt('123456', gen_salt('bf')), crypt('9999', gen_salt('bf')), 'QUAN_LY')
ON CONFLICT (tai_khoan) DO NOTHING;

-- 2. NAP 15 BAN (14 ban TRONG + Ban 15 BAO_TRI de test chuyen ban BR10)
INSERT INTO ban (ten_ban, khu_vuc, suc_chua, trang_thai)
VALUES
    (N'Bàn 01', N'Tầng 1',   4,  'TRONG'),
    (N'Bàn 02', N'Tầng 1',   4,  'TRONG'),
    (N'Bàn 03', N'Tầng 1',   6,  'TRONG'),
    (N'Bàn 04', N'Tầng 1',   4,  'TRONG'),
    (N'Bàn 05', N'Tầng 1',   6,  'TRONG'),
    (N'Bàn 06', N'Tầng 2',   4,  'TRONG'),
    (N'Bàn 07', N'Tầng 2',   6,  'TRONG'),
    (N'Bàn 08', N'Tầng 2',   8,  'TRONG'),
    (N'Bàn 09', N'Tầng 2',   4,  'TRONG'),
    (N'Bàn 10', N'Sân vườn', 6,  'TRONG'),
    (N'Bàn 11', N'Sân vườn', 6,  'TRONG'),
    (N'Bàn 12', N'Sân vườn', 8,  'TRONG'),
    (N'Bàn 13', N'Phòng VIP',10, 'TRONG'),
    (N'Bàn 14', N'Phòng VIP',12, 'TRONG'),
    (N'Bàn 15', N'Phòng VIP',8,  'BAO_TRI')
ON CONFLICT (ten_ban) DO NOTHING;

-- 3. NAP 6 DANH MUC THUC DON
INSERT INTO danh_muc (ten_dm, mo_ta)
VALUES
    (N'Khai vị',        N'Các món khai vị nhẹ trước bữa chính'),
    (N'Món chính',      N'Các món mặn, cơm, xào, hấp phục vụ bữa chính'),
    (N'Lẩu & Nướng',    N'Các món lẩu và nướng dùng chung tại bàn'),
    (N'Đồ uống',        N'Nước ngọt, bia đóng lon và đồ uống pha chế'),
    (N'Tráng miệng',    N'Trái cây, chè và bánh tráng miệng'),
    (N'Khăn & Dịch vụ', N'Khăn ướt, đá viên và phụ kiện phục vụ tại bàn')
ON CONFLICT (ten_dm) DO NOTHING;

-- 4. NAP 30 MON AN (Bao gom Khan uot 3.000d can_che_bien=FALSE, gia le test H5, 1 TAM_HET, 1 NGUNG_BAN)
INSERT INTO mon_an (ma_dm, ten_mon, don_gia, don_vi_tinh, can_che_bien, trang_thai)
SELECT dm.ma_dm, v.ten_mon, v.don_gia, v.don_vi_tinh, v.can_che_bien, v.trang_thai
FROM (VALUES
    -- Khai vi (5 mon)
    (N'Khai vị',        N'Gỏi ngó sen tôm thịt',          95000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Khai vị',        N'Khoai tây chiên bơ tỏi',        47000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Khai vị',        N'Chả giò hải sản',               79000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Khai vị',        N'Salad cá ngừ sốt mè rang',      83000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Khai vị',        N'Đậu hũ chiên sả ớt',            55000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    -- Mon chinh (9 mon)
    (N'Món chính',      N'Cơm chiên hải sản',            119000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Bò lúc lắc khoai tây',         165000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Gà nướng mật ong nguyên con',  245000,  N'Con',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Cá diêu hồng hấp Hồng Kông',   189000,  N'Con',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Sườn xào chua ngọt',           135000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Tôm sú rang muối Hồng Kông',   215000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Canh chua cá lóc',             125000,  N'Tô',   TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Rau muống xào tỏi',             45000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Món chính',      N'Mực xào cần tỏi',              149000,  N'Đĩa',  TRUE,  'TAM_HET'),
    -- Lau & Nuong (4 mon)
    (N'Lẩu & Nướng',    N'Lẩu Thái hải sản chua cay',    299000,  N'Nồi',  TRUE,  'DANG_BAN'),
    (N'Lẩu & Nướng',    N'Lẩu riêu cua bắp bò',          325000,  N'Nồi',  TRUE,  'DANG_BAN'),
    (N'Lẩu & Nướng',    N'Ba chỉ bò Mỹ nướng tiêu đen',  175000,  N'Phần', TRUE,  'DANG_BAN'),
    (N'Lẩu & Nướng',    N'Bạch tuộc nướng sa tế',        159000,  N'Phần', TRUE,  'NGUNG_BAN'),
    -- Do uong (7 mon: 5 khong che bien, 2 pha che)
    (N'Đồ uống',        N'Nước suối Lavie',               15000,  N'Chai', FALSE, 'DANG_BAN'),
    (N'Đồ uống',        N'Coca-Cola lon',                 22000,  N'Lon',  FALSE, 'DANG_BAN'),
    (N'Đồ uống',        N'7Up lon',                       22000,  N'Lon',  FALSE, 'DANG_BAN'),
    (N'Đồ uống',        N'Bia Tiger lon',                 28000,  N'Lon',  FALSE, 'DANG_BAN'),
    (N'Đồ uống',        N'Bia Heineken lon',              33000,  N'Lon',  FALSE, 'DANG_BAN'),
    (N'Đồ uống',        N'Trà đào cam sả',                37000,  N'Ly',   TRUE,  'DANG_BAN'),
    (N'Đồ uống',        N'Nước ép dưa hấu',               35000,  N'Ly',   TRUE,  'DANG_BAN'),
    -- Trang mieng (3 mon)
    (N'Tráng miệng',    N'Trái cây thập cẩm',             53000,  N'Đĩa',  TRUE,  'DANG_BAN'),
    (N'Tráng miệng',    N'Bánh flan caramel',             19000,  N'Cái',  FALSE, 'DANG_BAN'),
    (N'Tráng miệng',    N'Chè khúc bạch',                 31000,  N'Chén', TRUE,  'DANG_BAN'),
    -- Khan & Dich vu (2 mon khong che bien)
    (N'Khăn & Dịch vụ', N'Khăn ướt',                       3000,  N'Cái',  FALSE, 'DANG_BAN'),
    (N'Khăn & Dịch vụ', N'Đá viên xô',                    10000,  N'Xô',   FALSE, 'DANG_BAN')
) AS v(ten_dm, ten_mon, don_gia, don_vi_tinh, can_che_bien, trang_thai)
JOIN danh_muc dm ON dm.ten_dm = v.ten_dm
ON CONFLICT (ten_mon) DO NOTHING;

-- 5. SINH 450 HOA DON LICH SU TRONG 90 NGAY GAN NHAT (CO SPLIT BILL 1-N & HUY_HAO_HUT)
--    Idempotent: chi chay khi bang hoa_don dang rong
DO $$
DECLARE
    v_id_pv            INT;
    v_id_tn            INT;
    v_id_ql            INT;
    v_ban_ids          INT[];
    v_mon_ids          INT[];
    v_mon_tens         VARCHAR[];
    v_mon_gias         NUMERIC[];
    v_mon_che_bien     BOOLEAN[];
    v_n_ban            INT;
    v_n_mon            INT;
    v_i                INT;
    v_k                INT;
    v_so_mon_hd        INT;
    v_ma_ban           INT;
    v_ma_phieu         INT;
    v_ma_hd            INT;
    v_ma_ct            INT;
    v_idx_mon          INT;
    v_sl               INT;
    v_tong             NUMERIC(14, 0);
    v_giam             NUMERIC(14, 0);
    v_vat              NUMERIC(14, 0);
    v_thanh_tien       NUMERIC(14, 0);
    v_ht_tt            VARCHAR(20);
    v_tg_mo            TIMESTAMPTZ;
    v_tg_lap           TIMESTAMPTZ;
    v_tg_dong          TIMESTAMPTZ;
    v_split_dot        INT;
    v_so_hd_tren_phieu INT;
    v_tong_hd_da_tao   INT := 0;
    v_ly_do_arr        VARCHAR[] := ARRAY['SAI_MON', 'MON_LOI', 'QUAN_TANG', 'KHACH_BO_VE'];
BEGIN
    IF (SELECT COUNT(*) FROM hoa_don) > 0 THEN
        RAISE NOTICE 'Bang hoa_don da co du lieu, bo qua buoc sinh 450 hoa don lich su.';
        RETURN;
    END IF;

    SELECT ma_nv INTO v_id_pv FROM nhan_vien WHERE tai_khoan = 'pv_an';
    SELECT ma_nv INTO v_id_tn FROM nhan_vien WHERE tai_khoan = 'tn_binh';
    SELECT ma_nv INTO v_id_ql FROM nhan_vien WHERE tai_khoan = 'ql_chi';

    SELECT ARRAY(SELECT ma_ban FROM ban WHERE trang_thai = 'TRONG' ORDER BY ma_ban ASC)
    INTO v_ban_ids;
    v_n_ban := array_length(v_ban_ids, 1);

    SELECT
        ARRAY_AGG(ma_mon ORDER BY ma_mon),
        ARRAY_AGG(ten_mon ORDER BY ma_mon),
        ARRAY_AGG(don_gia ORDER BY ma_mon),
        ARRAY_AGG(can_che_bien ORDER BY ma_mon)
    INTO v_mon_ids, v_mon_tens, v_mon_gias, v_mon_che_bien
    FROM mon_an
    WHERE trang_thai = 'DANG_BAN';
    v_n_mon := array_length(v_mon_ids, 1);

    -- Sinh lien tuc den khi dat dung 450 hoa don (cu 10 phieu co 1 phieu Split Bill 2 hoa don)
    v_i := 1;
    WHILE v_tong_hd_da_tao < 450 LOOP
        v_ma_ban := v_ban_ids[((v_i - 1) % v_n_ban) + 1];
        v_tg_mo  := NOW()
                    - (((90 - ((v_i - 1) % 90))::TEXT || ' days')::INTERVAL)
                    - (((1 + (v_i % 10))::TEXT || ' hours')::INTERVAL)
                    - (((v_i * 7 % 50)::TEXT || ' minutes')::INTERVAL);
        v_tg_dong := v_tg_mo + INTERVAL '50 minutes';

        v_so_hd_tren_phieu := CASE WHEN (v_i % 10 = 0) AND (v_tong_hd_da_tao <= 448) THEN 2 ELSE 1 END;

        -- Tao phieu o trang thai DANG_MO truoc de khop Trigger trg_ctgm_chot_gia_va_kiem_soat (TV1),
        -- sau khi chen du chi_tiet_goi_mon & hoa_don se UPDATE sang DA_THANH_TOAN o cuoi vong lap
        INSERT INTO phieu_goi_mon (ma_ban, ma_ban_goc, ma_nv_mo, thoi_gian_mo, thoi_gian_dong, trang_thai, ghi_chu)
        VALUES (
            v_ma_ban, v_ma_ban, v_id_pv, v_tg_mo, NULL, 'DANG_MO',
            CASE WHEN v_so_hd_tren_phieu = 2 THEN N'Phiếu lịch sử tách 2 hóa đơn (Split Bill)' ELSE NULL END
        )
        RETURNING ma_phieu INTO v_ma_phieu;

        FOR v_split_dot IN 1..v_so_hd_tren_phieu LOOP
            v_so_mon_hd := 3 + ((v_i + v_split_dot) % 4); -- 3 den 6 dong mon moi hoa don
            v_tong      := 0;

            -- Tinh truoc tong tien hang de chen hoa_don truoc (khong can UPDATE hoa_don)
            FOR v_k IN 1..v_so_mon_hd LOOP
                v_idx_mon := (((v_i * 5 + v_k * 3 + v_split_dot * 7) % v_n_mon) + 1);
                v_sl      := 1 + ((v_i + v_k) % 4);
                v_tong    := v_tong + (v_sl * v_mon_gias[v_idx_mon]);
            END LOOP;

            v_giam := CASE
                WHEN ((v_i + v_split_dot) % 6 = 0) AND v_tong >= 300000 THEN 30000
                WHEN ((v_i + v_split_dot) % 4 = 0) AND v_tong >= 150000 THEN 15000
                ELSE 0
            END;

            v_vat        := ROUND((v_tong - v_giam) * 8.00 / 100.0, 0);
            v_thanh_tien := (v_tong - v_giam) + v_vat;
            v_ht_tt      := (ARRAY['TIEN_MAT', 'CHUYEN_KHOAN', 'THE'])[((v_i + v_split_dot) % 3) + 1];
            v_tg_lap     := CASE WHEN v_split_dot = 1 AND v_so_hd_tren_phieu = 2
                                 THEN v_tg_mo + INTERVAL '35 minutes'
                                 ELSE v_tg_dong
                            END;

            INSERT INTO hoa_don (
                ma_phieu, ma_nv_lap, thoi_gian_lap, tong_tien_hang, giam_gia,
                thue_suat, thue_vat, thanh_tien, hinh_thuc_tt, ghi_chu
            )
            VALUES (
                v_ma_phieu, v_id_tn, v_tg_lap, v_tong, v_giam,
                8.00, v_vat, v_thanh_tien, v_ht_tt,
                CASE
                    WHEN v_so_hd_tren_phieu = 2 AND v_split_dot = 1 THEN N'Hóa đơn ăn tại bàn (Split Bill #1)'
                    WHEN v_so_hd_tren_phieu = 2 AND v_split_dot = 2 THEN N'Hóa đơn mang về (Split Bill #2)'
                    ELSE NULL
                END
            )
            RETURNING ma_hd INTO v_ma_hd;

            -- Chen chi_tiet_goi_mon (gan san ma_hd, trang_thai = DA_LEN_MON) + chi_tiet_hoa_don
            FOR v_k IN 1..v_so_mon_hd LOOP
                v_idx_mon := (((v_i * 5 + v_k * 3 + v_split_dot * 7) % v_n_mon) + 1);
                v_sl      := 1 + ((v_i + v_k) % 4);

                INSERT INTO chi_tiet_goi_mon (
                    ma_phieu, ma_mon, ma_hd, so_luong, don_gia_ban, loai_phuc_vu,
                    trang_thai, thoi_gian_goi, thoi_gian_bat_dau_nau, thoi_gian_hoan_thanh
                )
                VALUES (
                    v_ma_phieu,
                    v_mon_ids[v_idx_mon],
                    v_ma_hd,
                    v_sl,
                    v_mon_gias[v_idx_mon],
                    CASE WHEN v_split_dot = 2 THEN 'MANG_VE' ELSE 'TAI_BAN' END,
                    'DA_LEN_MON',
                    v_tg_mo + INTERVAL '2 minutes',
                    CASE WHEN v_mon_che_bien[v_idx_mon] THEN v_tg_mo + INTERVAL '6 minutes' ELSE NULL END,
                    CASE WHEN v_mon_che_bien[v_idx_mon] THEN v_tg_mo + INTERVAL '18 minutes' ELSE NULL END
                )
                RETURNING ma_ct INTO v_ma_ct;

                INSERT INTO chi_tiet_hoa_don (
                    ma_hd, ma_ct_goi_mon, ten_mon_snapshot, so_luong, don_gia, thanh_tien_dong
                )
                VALUES (
                    v_ma_hd,
                    v_ma_ct,
                    v_mon_tens[v_idx_mon],
                    v_sl,
                    v_mon_gias[v_idx_mon],
                    (v_sl * v_mon_gias[v_idx_mon])::NUMERIC(14, 0)
                );
            END LOOP;

            v_tong_hd_da_tao := v_tong_hd_da_tao + 1;
        END LOOP;

        -- Bo sung du lieu HUY_HAO_HUT (moi 12 phieu co 1 dong huy hao hut du 4 nhom ly do)
        IF (v_i % 12 = 0) THEN
            v_idx_mon := (((v_i / 12 - 1) % LEAST(12, v_n_mon)) + 1); -- chon da dang mon che bien DANG_BAN
            INSERT INTO chi_tiet_goi_mon (
                ma_phieu, ma_mon, ma_hd, so_luong, don_gia_ban, loai_phuc_vu,
                trang_thai, thoi_gian_goi, thoi_gian_bat_dau_nau,
                ma_nv_duyet, ma_ly_do, ghi_chu_ly_do
            )
            VALUES (
                v_ma_phieu,
                v_mon_ids[v_idx_mon],
                NULL,
                1,
                v_mon_gias[v_idx_mon],
                'TAI_BAN',
                'HUY_HAO_HUT',
                v_tg_mo + INTERVAL '3 minutes',
                v_tg_mo + INTERVAL '7 minutes',
                v_id_ql,
                v_ly_do_arr[((v_i / 12 - 1) % 4) + 1],
                N'Dữ liệu mẫu báo cáo hao hụt theo lý do'
            );
        END IF;

        -- Dong phieu sang DA_THANH_TOAN sau khi da chen xong toan bo chi tiet (tranh vi pham uq_ban_phieu_mo)
        UPDATE phieu_goi_mon
        SET trang_thai     = 'DA_THANH_TOAN',
            thoi_gian_dong = v_tg_dong
        WHERE ma_phieu = v_ma_phieu;

        v_i := v_i + 1;
    END LOOP;

    RAISE NOTICE 'Da sinh thanh cong % hoa don lich su.', v_tong_hd_da_tao;
END $$;

-- Cap nhat thong ke cho PostgreSQL Planner (phuc vu EXPLAIN ANALYZE)
ANALYZE ban;
ANALYZE danh_muc;
ANALYZE mon_an;
ANALYZE phieu_goi_mon;
ANALYZE chi_tiet_goi_mon;
ANALYZE hoa_don;
ANALYZE chi_tiet_hoa_don;
ANALYZE nhat_ky_thao_tac;