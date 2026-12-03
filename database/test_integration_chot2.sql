-- ============================================================================
-- PROJECT: HE THONG QUAN LY DAT MON TAI NHA HANG (GOI B1 - 9 BANG CHUAN 3NF)
-- FILE:    test_integration_chot2.sql
-- CHAY:    Chay bang user postgres tren database nhahang_db (sau file 01..05)
-- MUC DICH: Kiem chung toan bo luong lien thong TV1 -> TV2 -> TV3 & RBAC 42501
--           Boc trong BEGIN ... ROLLBACK nen tu dong don sach DB sau khi chay.
-- ============================================================================

BEGIN;

DO $$
DECLARE
    -- 4 nhan vien mau (Mat khau: '123456', PIN Quan ly: '9999')
    v_nv_pv          INT;
    v_nv_bep         INT;
    v_nv_tn          INT;
    v_nv_ql          INT;

    -- Du lieu tam trong transaction (se tu dong xoa khi ROLLBACK)
    v_ma_dm          INT;
    v_ma_mon_bep1    INT;
    v_ma_mon_bep2    INT;
    v_ma_mon_khan    INT;
    v_ma_ban_1       INT;
    v_ma_ban_2       INT;

    -- Bien theo doi luong chinh (TV1 -> TV2 -> TV3)
    v_ma_phieu       INT;
    v_ma_ct_bep1     INT;
    v_ma_ct_bep2     INT;
    v_ma_ct_khan     INT;
    v_ma_hd_1        INT;
    v_ma_hd_2        INT;

    -- Bien theo doi luong phu (dong phieu 0d & role_quanly thanh toan)
    v_ma_phieu_0d    INT;
    v_ma_ct_0d       INT;
    v_ma_phieu_ql    INT;
    v_ma_ct_ql       INT;
    v_ma_hd_ql       INT;

    -- Bien kiem chung ket qua
    v_login_rec      RECORD;
    v_tam_tinh       RECORD;
    v_tt_ban         VARCHAR(20);
    v_tt_phieu       VARCHAR(20);
    v_ban_goc        INT;
    v_ban_hien_tai   INT;
    v_sl_khan        INT;
    v_tt_ct          VARCHAR(20);
    v_cnt            INT;
    v_passed         BOOLEAN;
BEGIN
    -- 0. Lay 4 nhan vien mau da nap tu 00_day1_roles_and_helpers.sql
    SELECT ma_nv INTO v_nv_pv  FROM nhan_vien WHERE tai_khoan = 'pv_an';
    SELECT ma_nv INTO v_nv_bep FROM nhan_vien WHERE tai_khoan = 'bep_cuong';
    SELECT ma_nv INTO v_nv_tn  FROM nhan_vien WHERE tai_khoan = 'tn_binh';
    SELECT ma_nv INTO v_nv_ql  FROM nhan_vien WHERE tai_khoan = 'ql_chi';

    IF v_nv_pv IS NULL OR v_nv_bep IS NULL OR v_nv_tn IS NULL OR v_nv_ql IS NULL THEN
        RAISE EXCEPTION '[SETUP FAIL] Thieu 4 tai khoan mau (pv_an, bep_cuong, tn_binh, ql_chi). Hay chay 00_day1_roles_and_helpers.sql truoc.';
    END IF;

    -- Tao danh muc, 3 mon an (2 mon che bien + 1 khan uot khong che bien) & 2 ban TRONG tam
    INSERT INTO danh_muc (ten_dm, mo_ta)
    VALUES ('TEST_INT_CHOT2_DM', 'Danh muc test tich hop Chot 2')
    RETURNING ma_dm INTO v_ma_dm;

    INSERT INTO mon_an (ma_dm, ten_mon, don_gia, don_vi_tinh, can_che_bien, trang_thai)
    VALUES (v_ma_dm, 'TEST_INT Bo luc lac', 135000, 'Dia', TRUE, 'DANG_BAN')
    RETURNING ma_mon INTO v_ma_mon_bep1;

    INSERT INTO mon_an (ma_dm, ten_mon, don_gia, don_vi_tinh, can_che_bien, trang_thai)
    VALUES (v_ma_dm, 'TEST_INT Goi ngo sen', 95000, 'Dia', TRUE, 'DANG_BAN')
    RETURNING ma_mon INTO v_ma_mon_bep2;

    INSERT INTO mon_an (ma_dm, ten_mon, don_gia, don_vi_tinh, can_che_bien, trang_thai)
    VALUES (v_ma_dm, 'TEST_INT Khan uot', 3000, 'Cai', FALSE, 'DANG_BAN')
    RETURNING ma_mon INTO v_ma_mon_khan;

    INSERT INTO ban (ten_ban, khu_vuc, suc_chua, trang_thai)
    VALUES ('TEST_INT_BAN_01', 'Tang 1', 4, 'TRONG')
    RETURNING ma_ban INTO v_ma_ban_1;

    INSERT INTO ban (ten_ban, khu_vuc, suc_chua, trang_thai)
    VALUES ('TEST_INT_BAN_02', 'Tang 1', 6, 'TRONG')
    RETURNING ma_ban INTO v_ma_ban_2;

    -- ========================================================================
    -- TEST 1: app_pool (NOINHERIT) goi fn_dang_nhap & sp_ghi_nhat_ky_that_bai,
    --         dong thoi bi chan 42501 khi doc thang bang hoa_don
    -- ========================================================================
    SET LOCAL ROLE app_pool;
    SELECT ma_nv, ho_ten, vai_tro
    INTO v_login_rec
    FROM fn_dang_nhap('pv_an'::VARCHAR, '123456'::TEXT);

    IF v_login_rec.ma_nv <> v_nv_pv OR v_login_rec.vai_tro <> 'PHUC_VU' THEN
        RESET ROLE;
        RAISE EXCEPTION '[FAIL 1a] app_pool goi fn_dang_nhap khong tra ve dung thong tin pv_an.';
    END IF;

    PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
    PERFORM set_config('app.db_role', 'role_phucvu', true);
    CALL sp_ghi_nhat_ky_that_bai(
        'chi_tiet_goi_mon'::VARCHAR,
        NULL,
        'TEST_LOG_THAT_BAI'::VARCHAR,
        'Kiem thu app_pool ghi nhat ky that bai (Nhanh D)'::TEXT
    );
    RESET ROLE;

    v_passed := FALSE;
    BEGIN
        SET LOCAL ROLE app_pool;
        PERFORM COUNT(*) FROM hoa_don;
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;

    IF NOT v_passed THEN
        RAISE EXCEPTION '[FAIL 1b] app_pool (NOINHERIT) phai bi chan 42501 khi truy van truc tiep hoa_don!';
    END IF;
    RAISE NOTICE '[PASS 1/8] app_pool goi thanh cong fn_dang_nhap + sp_ghi_nhat_ky_that_bai va bi chan 42501 khi doc bang nghiep vu.';

    -- ========================================================================
    -- TEST 2 (TV1 - role_phucvu): Mo ban -> Goi 2 mon bep + Khan uot ->
    --         Giam SL Khan uot (5 -> 3), chan tang SL (H7) -> Chuyen ban (H6)
    -- ========================================================================
    PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
    PERFORM set_config('app.db_role', 'role_phucvu', true);
    SET LOCAL ROLE role_phucvu;

    CALL sp_mo_ban(v_ma_ban_1, v_ma_phieu);
    CALL sp_goi_mon(v_ma_phieu, v_ma_mon_bep1, 2, 'TAI_BAN'::VARCHAR, 'It cay'::TEXT, v_ma_ct_bep1);
    CALL sp_goi_mon(v_ma_phieu, v_ma_mon_bep2, 1, 'TAI_BAN'::VARCHAR, NULL::TEXT, v_ma_ct_bep2);
    CALL sp_goi_mon(v_ma_phieu, v_ma_mon_khan, 5, 'TAI_BAN'::VARCHAR, NULL::TEXT, v_ma_ct_khan);

    -- Giam SL Khan uot tu 5 xuong 3 (mon can_che_bien = FALSE dang DA_LEN_MON)
    CALL sp_dieu_chinh_so_luong(v_ma_ct_khan, 3);

    -- Chuyen ban tu TEST_INT_BAN_01 sang TEST_INT_BAN_02 (giu nguyen ma_ban_goc)
    CALL sp_chuyen_ban(v_ma_phieu, v_ma_ban_1, v_ma_ban_2);
    RESET ROLE;

    -- Kiem tra chan tang SL (H7: 3 -> 4)
    v_passed := FALSE;
    BEGIN
        PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
        SET LOCAL ROLE role_phucvu;
        CALL sp_dieu_chinh_so_luong(v_ma_ct_khan, 4);
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    RESET ROLE;

    IF NOT v_passed THEN
        RAISE EXCEPTION '[FAIL 2a] sp_dieu_chinh_so_luong KHONG chan tang so luong tren dong cu (H7)!';
    END IF;

    -- Xac minh trang thai sau buoc TV1
    SELECT ma_ban, ma_ban_goc, trang_thai INTO v_ban_hien_tai, v_ban_goc, v_tt_phieu
    FROM phieu_goi_mon WHERE ma_phieu = v_ma_phieu;
    SELECT so_luong, trang_thai INTO v_sl_khan, v_tt_ct
    FROM chi_tiet_goi_mon WHERE ma_ct = v_ma_ct_khan;

    IF v_ban_hien_tai <> v_ma_ban_2 OR v_ban_goc <> v_ma_ban_1 OR v_tt_phieu <> 'DANG_MO' THEN
        RAISE EXCEPTION '[FAIL 2b] Sai trang thai phieu sau chuyen ban (ma_ban=%, ma_ban_goc=%, tt=%).',
            v_ban_hien_tai, v_ban_goc, v_tt_phieu;
    END IF;
    IF v_sl_khan <> 3 OR v_tt_ct <> 'DA_LEN_MON' THEN
        RAISE EXCEPTION '[FAIL 2c] Sai trang thai Khan uot sau goi mon & giam SL (sl=%, tt=%).', v_sl_khan, v_tt_ct;
    END IF;
    RAISE NOTICE '[PASS 2/8] TV1 (role_phucvu): Mo ban + Goi mon bep & Khan uot (auto DA_LEN_MON) + Giam SL 5->3 + Chan tang SL (H7) + Chuyen ban giu ma_ban_goc (H6).';

    -- ========================================================================
    -- TEST 3 (TV2 - role_bep): Xem vw_man_hinh_bep -> Nhan nau & Hoan thanh
    -- ========================================================================
    PERFORM set_config('app.ma_nv', v_nv_bep::TEXT, true);
    PERFORM set_config('app.db_role', 'role_bep', true);
    SET LOCAL ROLE role_bep;

    SELECT COUNT(*) INTO v_cnt
    FROM vw_man_hinh_bep
    WHERE ma_phieu = v_ma_phieu;

    IF v_cnt <> 2 THEN
        RESET ROLE;
        RAISE EXCEPTION '[FAIL 3a] vw_man_hinh_bep phai hien dung 2 mon che bien (thuc te: %).', v_cnt;
    END IF;

    -- Mon 1: CHO_CHE_BIEN -> DANG_CHE_BIEN -> DA_LEN_MON
    CALL sp_bep_nhan_nau(v_ma_ct_bep1);
    CALL sp_bep_hoan_thanh_mon(v_ma_ct_bep1);

    -- Mon 2: CHO_CHE_BIEN -> DANG_CHE_BIEN (de test huy ngoai le o Test 4)
    CALL sp_bep_nhan_nau(v_ma_ct_bep2);
    RESET ROLE;

    SELECT trang_thai INTO v_tt_ct FROM chi_tiet_goi_mon WHERE ma_ct = v_ma_ct_bep1;
    IF v_tt_ct <> 'DA_LEN_MON' THEN
        RAISE EXCEPTION '[FAIL 3b] Mon 1 chua len DA_LEN_MON (hien tai: %).', v_tt_ct;
    END IF;
    RAISE NOTICE '[PASS 3/8] TV2 (role_bep): Xem vw_man_hinh_bep (loc dung 2 mon che bien) + Nhan nau + Hoan thanh mon khong xung dot Trigger TV1.';

    -- ========================================================================
    -- TEST 4 (TV2 - Huy ngoai le): Sai PIN bi chan -> Dung PIN ('9999') thanh cong
    -- ========================================================================
    v_passed := FALSE;
    BEGIN
        PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
        PERFORM set_config('app.db_role', 'role_phucvu', true);
        SET LOCAL ROLE role_phucvu;
        CALL sp_huy_mon_ngoai_le(v_ma_ct_bep2, v_nv_ql, '0000'::TEXT, 'MON_LOI'::VARCHAR, 'Test sai PIN'::TEXT);
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    RESET ROLE;

    IF NOT v_passed THEN
        RAISE EXCEPTION '[FAIL 4a] sp_huy_mon_ngoai_le KHONG chan khi sai PIN Quan ly!';
    END IF;

    PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
    PERFORM set_config('app.db_role', 'role_phucvu', true);
    SET LOCAL ROLE role_phucvu;
    CALL sp_huy_mon_ngoai_le(v_ma_ct_bep2, v_nv_ql, '9999'::TEXT, 'MON_LOI'::VARCHAR, 'Mon bi man, huy hao hut'::TEXT);
    RESET ROLE;

    SELECT trang_thai INTO v_tt_ct FROM chi_tiet_goi_mon WHERE ma_ct = v_ma_ct_bep2;
    IF v_tt_ct <> 'HUY_HAO_HUT' THEN
        RAISE EXCEPTION '[FAIL 4b] Mon 2 chua chuyen sang HUY_HAO_HUT (hien tai: %).', v_tt_ct;
    END IF;
    RAISE NOTICE '[PASS 4/8] TV2 (Huy ngoai le): Chan sai PIN & duyet dung PIN thanh cong -> HUY_HAO_HUT (0d tren hoa don).';

    -- ========================================================================
    -- TEST 5 (TV3 - role_thungan): Xem tam tinh (H5) + Split Bill 2 dot +
    --         Chong tinh trung (23505) + Tu dong dong phieu & tra ban TRONG
    -- ========================================================================
    PERFORM set_config('app.ma_nv', v_nv_tn::TEXT, true);
    PERFORM set_config('app.db_role', 'role_thungan', true);
    SET LOCAL ROLE role_thungan;

    -- Tam tinh toan phieu: Mon 1 (2 * 135,000 = 270,000) + Khan uot (3 * 3,000 = 9,000) = 279,000
    -- Giam gia = 1,234 -> Sau giam = 277,766 -> VAT 8% = ROUND(22,221.28) = 22,221 -> Thanh tien = 299,987
    SELECT * INTO v_tam_tinh FROM fn_xem_tam_tinh(v_ma_phieu, NULL, 1234, 8.00);
    IF v_tam_tinh.tong_tien_hang <> 279000 OR v_tam_tinh.thue_vat <> 22221 OR v_tam_tinh.thanh_tien <> 299987 THEN
        RESET ROLE;
        RAISE EXCEPTION '[FAIL 5a] fn_xem_tam_tinh tinh sai H5 (tong=%, vat=%, thanh_tien=%).',
            v_tam_tinh.tong_tien_hang, v_tam_tinh.thue_vat, v_tam_tinh.thanh_tien;
    END IF;

    -- Split Bill Dot 1: Chi thanh toan Mon 1 (270,000 + 8% VAT = 291,600)
    CALL sp_thanh_toan_hoa_don(
        v_ma_phieu, ARRAY[v_ma_ct_bep1], 0, 8.00,
        'TIEN_MAT'::VARCHAR, 'Split Bill Dot 1'::TEXT, v_ma_hd_1
    );
    RESET ROLE;

    SELECT trang_thai INTO v_tt_phieu FROM phieu_goi_mon WHERE ma_phieu = v_ma_phieu;
    SELECT trang_thai INTO v_tt_ban   FROM ban WHERE ma_ban = v_ma_ban_2;
    IF v_tt_phieu <> 'DANG_MO' OR v_tt_ban <> 'CO_KHACH' THEN
        RAISE EXCEPTION '[FAIL 5b] Sau Split Bill dot 1, phieu phai con DANG_MO va ban con CO_KHACH (phieu=%, ban=%).',
            v_tt_phieu, v_tt_ban;
    END IF;

    -- Chong tinh tien trung lap (SQLSTATE 23505)
    v_passed := FALSE;
    BEGIN
        PERFORM set_config('app.ma_nv', v_nv_tn::TEXT, true);
        PERFORM set_config('app.db_role', 'role_thungan', true);
        SET LOCAL ROLE role_thungan;
        CALL sp_thanh_toan_hoa_don(
            v_ma_phieu, ARRAY[v_ma_ct_bep1], 0, 8.00,
            'TIEN_MAT'::VARCHAR, 'Co tinh trung'::TEXT, v_ma_hd_2
        );
    EXCEPTION WHEN unique_violation THEN
        v_passed := TRUE;
    END;
    RESET ROLE;

    IF NOT v_passed THEN
        RAISE EXCEPTION '[FAIL 5c] sp_thanh_toan_hoa_don KHONG chan tinh trung mon da thanh toan (23505)!';
    END IF;

    -- Split Bill Dot 2: Thanh toan Khan uot (3 * 3,000 = 9,000 + 8% VAT = 9,720) -> Dong phieu & Tra ban TRONG
    PERFORM set_config('app.ma_nv', v_nv_tn::TEXT, true);
    PERFORM set_config('app.db_role', 'role_thungan', true);
    SET LOCAL ROLE role_thungan;
    CALL sp_thanh_toan_hoa_don(
        v_ma_phieu, ARRAY[v_ma_ct_khan], 0, 8.00,
        'CHUYEN_KHOAN'::VARCHAR, 'Split Bill Dot 2'::TEXT, v_ma_hd_2
    );
    RESET ROLE;

    SELECT trang_thai INTO v_tt_phieu FROM phieu_goi_mon WHERE ma_phieu = v_ma_phieu;
    SELECT trang_thai INTO v_tt_ban   FROM ban WHERE ma_ban = v_ma_ban_2;
    IF v_tt_phieu <> 'DA_THANH_TOAN' OR v_tt_ban <> 'TRONG' THEN
        RAISE EXCEPTION '[FAIL 5d] Sau Split Bill dot 2, phieu phai DA_THANH_TOAN va ban phai TRONG (phieu=%, ban=%).',
            v_tt_phieu, v_tt_ban;
    END IF;
    RAISE NOTICE '[PASS 5/8] TV3 (role_thungan): Tam tinh H5 chuan + Split Bill 2 dot (HD #% & HD #%) + Chan tinh trung 23505 + Tu dong dong phieu & tra ban TRONG.', v_ma_hd_1, v_ma_hd_2;

    -- ========================================================================
    -- TEST 6 (Lien thong TV1 + TV2 Trigger + TV3): Huy thuong Khan uot ->
    --         role_thungan goi sp_dong_phieu_khong_thu_tien (SECURITY INVOKER goi fn_xac_thuc_pin_quan_ly)
    -- ========================================================================
    PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
    PERFORM set_config('app.db_role', 'role_phucvu', true);
    SET LOCAL ROLE role_phucvu;
    CALL sp_mo_ban(v_ma_ban_1, v_ma_phieu_0d);
    CALL sp_goi_mon(v_ma_phieu_0d, v_ma_mon_khan, 2, 'TAI_BAN'::VARCHAR, NULL::TEXT, v_ma_ct_0d);
    -- Huy thuong mon can_che_bien = FALSE dang DA_LEN_MON (kiem tra Trigger TV2 cho qua!)
    CALL sp_huy_mon_thuong(v_ma_ct_0d, 'KHACH_BO_VE'::VARCHAR, 'Khach doi y bo ve'::TEXT);
    RESET ROLE;

    PERFORM set_config('app.ma_nv', v_nv_tn::TEXT, true);
    PERFORM set_config('app.db_role', 'role_thungan', true);
    SET LOCAL ROLE role_thungan;
    CALL sp_dong_phieu_khong_thu_tien(v_ma_phieu_0d, v_nv_ql, '9999'::TEXT, 'Khach bo ve 100% mon da huy'::TEXT);
    RESET ROLE;

    SELECT trang_thai INTO v_tt_phieu FROM phieu_goi_mon WHERE ma_phieu = v_ma_phieu_0d;
    SELECT trang_thai INTO v_tt_ban   FROM ban WHERE ma_ban = v_ma_ban_1;
    IF v_tt_phieu <> 'DA_HUY' OR v_tt_ban <> 'TRONG' THEN
        RAISE EXCEPTION '[FAIL 6] Dong phieu 0d that bai (phieu=%, ban=%).', v_tt_phieu, v_tt_ban;
    END IF;
    RAISE NOTICE '[PASS 6/8] TV1 huy thuong Khan uot (qua Trigger TV2) + role_thungan dong phieu 0d bang PIN Quan ly thanh cong.';

    -- ========================================================================
    -- TEST 7 (TV3 - role_quanly): Xem 2 View bao cao + fn_thong_ke_doanh_thu +
    --         kiem tra role_quanly co du quyen chay sp_thanh_toan_hoa_don
    -- ========================================================================
    PERFORM set_config('app.ma_nv', v_nv_ql::TEXT, true);
    PERFORM set_config('app.db_role', 'role_quanly', true);
    SET LOCAL ROLE role_quanly;

    SELECT COUNT(*) INTO v_cnt
    FROM vw_top_mon_ban_chay
    WHERE ma_mon IN (v_ma_mon_bep1, v_ma_mon_khan);
    IF v_cnt < 2 THEN
        RESET ROLE;
        RAISE EXCEPTION '[FAIL 7a] role_quanly khong thay du 2 mon vua ban tren vw_top_mon_ban_chay (cnt=%).', v_cnt;
    END IF;

    SELECT COUNT(*) INTO v_cnt
    FROM vw_bao_cao_hao_hut_theo_ly_do
    WHERE ma_ly_do = 'MON_LOI';
    IF v_cnt < 1 THEN
        RESET ROLE;
        RAISE EXCEPTION '[FAIL 7b] role_quanly khong thay du lieu hao hut MON_LOI tren vw_bao_cao_hao_hut_theo_ly_do.';
    END IF;

    PERFORM COUNT(*) FROM fn_thong_ke_doanh_thu(NOW() - INTERVAL '1 day', NOW() + INTERVAL '1 day');

    -- Kiem tra role_quanly tu mo ban + goi khan uot + thanh toan (xac nhan quyen INSERT hoa_don)
    CALL sp_mo_ban(v_ma_ban_1, v_ma_phieu_ql);
    CALL sp_goi_mon(v_ma_phieu_ql, v_ma_mon_khan, 1, 'TAI_BAN'::VARCHAR, NULL::TEXT, v_ma_ct_ql);
    CALL sp_thanh_toan_hoa_don(
        v_ma_phieu_ql, ARRAY[v_ma_ct_ql], 0, 8.00,
        'THE'::VARCHAR, 'Quan ly test thanh toan'::TEXT, v_ma_hd_ql
    );
    RESET ROLE;
    RAISE NOTICE '[PASS 7/8] role_quanly doc du 2 View bao cao + fn_thong_ke_doanh_thu va chay thanh cong sp_thanh_toan_hoa_don (HD #%).', v_ma_hd_ql;

    -- ========================================================================
    -- TEST 8 (RBAC 42501 cheo vai tro - 5 truong hop)
    -- ========================================================================
    -- 8a. role_phucvu goi sp_bep_nhan_nau -> 42501
    v_passed := FALSE;
    BEGIN
        SET LOCAL ROLE role_phucvu;
        CALL sp_bep_nhan_nau(v_ma_ct_bep1);
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;
    IF NOT v_passed THEN RAISE EXCEPTION '[FAIL 8a] role_phucvu KHONG bi chan 42501 khi goi sp_bep_nhan_nau!'; END IF;

    -- 8b. role_phucvu xem vw_man_hinh_bep -> 42501
    v_passed := FALSE;
    BEGIN
        SET LOCAL ROLE role_phucvu;
        PERFORM COUNT(*) FROM vw_man_hinh_bep;
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;
    IF NOT v_passed THEN RAISE EXCEPTION '[FAIL 8b] role_phucvu KHONG bi chan 42501 khi xem vw_man_hinh_bep!'; END IF;

    -- 8c. role_bep goi sp_mo_ban -> 42501
    v_passed := FALSE;
    BEGIN
        SET LOCAL ROLE role_bep;
        CALL sp_mo_ban(v_ma_ban_1, v_ma_phieu_0d);
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;
    IF NOT v_passed THEN RAISE EXCEPTION '[FAIL 8c] role_bep KHONG bi chan 42501 khi goi sp_mo_ban!'; END IF;

    -- 8d. role_phucvu goi sp_thanh_toan_hoa_don -> 42501
    v_passed := FALSE;
    BEGIN
        SET LOCAL ROLE role_phucvu;
        CALL sp_thanh_toan_hoa_don(v_ma_phieu, ARRAY[v_ma_ct_bep1], 0, 8.00, 'TIEN_MAT'::VARCHAR, NULL::TEXT, v_ma_hd_1);
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;
    IF NOT v_passed THEN RAISE EXCEPTION '[FAIL 8d] role_phucvu KHONG bi chan 42501 khi goi sp_thanh_toan_hoa_don!'; END IF;

    -- 8e. role_thungan xem vw_top_mon_ban_chay & vw_bao_cao_hao_hut_theo_ly_do -> 42501
    v_passed := FALSE;
    BEGIN
        SET LOCAL ROLE role_thungan;
        PERFORM COUNT(*) FROM vw_top_mon_ban_chay;
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;
    IF NOT v_passed THEN RAISE EXCEPTION '[FAIL 8e] role_thungan KHONG bi chan 42501 khi xem vw_top_mon_ban_chay!'; END IF;

    RAISE NOTICE '[PASS 8/8] Chan dung SQLSTATE 42501 cho toan bo 5 tinh huong goi cheo vai tro (PV->Bep, PV->View Bep, Bep->POS, PV->ThuNgan, TN->BaoCao).';

    RAISE NOTICE '========================================================================';
    RAISE NOTICE 'HOAN TAT 8/8 TEST CASE TICH HOP CHOT 2 (TV1 + TV2 + TV3)! DANG ROLLBACK...';
    RAISE NOTICE '========================================================================';
END $$;

ROLLBACK;
