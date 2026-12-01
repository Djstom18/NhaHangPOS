-- ============================================================================
-- FILE: test_day2_bep.sql (Chay bang user postgres tren nhahang_db)
-- MUC DICH: Kiem thu tu dong 6 kich ban cua TV2 (Goi B1) - Tu ROLLBACK sach DB
-- ============================================================================
BEGIN;

DO $$
DECLARE
    v_ma_dm       INT;
    v_ma_mon_bep  INT;
    v_ma_ban      INT;
    v_ma_phieu    INT;
    v_ma_ct_1     INT;
    v_ma_ct_2     INT;
    v_nv_pv       INT;
    v_nv_bep      INT;
    v_nv_ql       INT;
    v_log_count   INT;
    v_log_id      BIGINT;
    v_passed      BOOLEAN;
BEGIN
    -- Lay 3 tai khoan mau da nap o Ngay 1 (pv_an, bep_cuong, ql_chi co PIN '9999')
    SELECT ma_nv INTO v_nv_pv  FROM nhan_vien WHERE tai_khoan = 'pv_an';
    SELECT ma_nv INTO v_nv_bep FROM nhan_vien WHERE tai_khoan = 'bep_cuong';
    SELECT ma_nv INTO v_nv_ql  FROM nhan_vien WHERE tai_khoan = 'ql_chi';

    -- Tao du lieu gia lap tam (se tu dong xoa sach khi ROLLBACK)
    INSERT INTO danh_muc (ten_dm) VALUES ('TEST_DM_DAY2') RETURNING ma_dm INTO v_ma_dm;
    INSERT INTO mon_an (ma_dm, ten_mon, don_gia, can_che_bien)
        VALUES (v_ma_dm, 'TEST Bò lúc lắc', 180000, TRUE) RETURNING ma_mon INTO v_ma_mon_bep;
    INSERT INTO ban (ten_ban, khu_vuc, suc_chua, trang_thai)
        VALUES ('TEST_BAN_99', 'Tầng 1', 4, 'CO_KHACH') RETURNING ma_ban INTO v_ma_ban;
    INSERT INTO phieu_goi_mon (ma_ban, ma_ban_goc, ma_nv_mo, trang_thai)
        VALUES (v_ma_ban, v_ma_ban, v_nv_pv, 'DANG_MO') RETURNING ma_phieu INTO v_ma_phieu;

    INSERT INTO chi_tiet_goi_mon (ma_phieu, ma_mon, so_luong, don_gia_ban, trang_thai)
        VALUES (v_ma_phieu, v_ma_mon_bep, 1, 180000, 'CHO_CHE_BIEN') RETURNING ma_ct INTO v_ma_ct_1;
    INSERT INTO chi_tiet_goi_mon (ma_phieu, ma_mon, so_luong, don_gia_ban, trang_thai)
        VALUES (v_ma_phieu, v_ma_mon_bep, 2, 180000, 'CHO_CHE_BIEN') RETURNING ma_ct INTO v_ma_ct_2;

    -- ------------------------------------------------------------------------
    -- TEST 1: role_bep nhan nau -> hoan thanh & ghi du JSONB vao nhat_ky
    -- ------------------------------------------------------------------------
    PERFORM set_config('app.ma_nv', v_nv_bep::TEXT, true);
    SET LOCAL ROLE role_bep;
    CALL sp_bep_nhan_nau(v_ma_ct_1);
    CALL sp_bep_hoan_thanh_mon(v_ma_ct_1);
    RESET ROLE;

    SELECT COUNT(*) INTO v_log_count
    FROM nhat_ky_thao_tac
    WHERE ma_ban_ghi = v_ma_ct_1
      AND hanh_dong IN ('BEP_NHAN_NAU', 'BEP_HOAN_THANH')
      AND db_user = 'role_bep'
      AND gia_tri_cu IS NOT NULL AND gia_tri_moi IS NOT NULL;

    IF v_log_count = 2 THEN
        RAISE NOTICE '[PASS 1/6] role_bep nhan nau + hoan thanh + ghi du 2 dong JSONB log (db_user = role_bep).';
    ELSE
        RAISE EXCEPTION '[FAIL 1/6] So dong log khong khop: %', v_log_count;
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 2: role_phucvu co goi sp_bep_nhan_nau -> phai bi chan 42501
    -- ------------------------------------------------------------------------
    v_passed := FALSE;
    BEGIN
        PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
        SET LOCAL ROLE role_phucvu;
        CALL sp_bep_nhan_nau(v_ma_ct_2);
    EXCEPTION WHEN insufficient_privilege THEN
        v_passed := TRUE;
    END;
    RESET ROLE;

    IF v_passed THEN
        RAISE NOTICE '[PASS 2/6] role_phucvu goi sp_bep_nhan_nau bi PostgreSQL chan dung SQLSTATE 42501.';
    ELSE
        RAISE EXCEPTION '[FAIL 2/6] role_phucvu KHONG bi chan khi goi SP cua Bep!';
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 3: Trigger chan nhay coc CHO_CHE_BIEN -> DA_LEN_MON & chan huy chui
    -- ------------------------------------------------------------------------
    v_passed := FALSE;
    BEGIN
        UPDATE chi_tiet_goi_mon SET trang_thai = 'DA_LEN_MON' WHERE ma_ct = v_ma_ct_2;
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    IF NOT v_passed THEN
        RAISE EXCEPTION '[FAIL 3a/6] Trigger khong chan nhay coc CHO_CHE_BIEN -> DA_LEN_MON!';
    END IF;

    v_passed := FALSE;
    BEGIN
        -- Thu tu y doi trang thai mon da len thanh HUY_HAO_HUT bang ID phuc vu (khong phai QUAN_LY)
        UPDATE chi_tiet_goi_mon
        SET trang_thai = 'HUY_HAO_HUT', ma_nv_duyet = v_nv_pv, ma_ly_do = 'SAI_MON'
        WHERE ma_ct = v_ma_ct_1;
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    IF v_passed THEN
        RAISE NOTICE '[PASS 3/6] trg_ctgm_may_trang_thai chan thanh cong nhay coc & huy chui khong co QUAN_LY.';
    ELSE
        RAISE EXCEPTION '[FAIL 3b/6] Trigger khong chan huy chui!';
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 4: sp_huy_mon_ngoai_le truyen dung ID Quan ly nhung SAI PIN -> chan
    -- ------------------------------------------------------------------------
    v_passed := FALSE;
    BEGIN
        CALL sp_huy_mon_ngoai_le(v_ma_ct_1, v_nv_ql, '0000', 'SAI_MON', 'Test sai PIN');
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    IF v_passed THEN
        RAISE NOTICE '[PASS 4/6] sp_huy_mon_ngoai_le tu choi chinh xac khi sai PIN Quan ly.';
    ELSE
        RAISE EXCEPTION '[FAIL 4/6] Sai PIN ma van cho huy mon!';
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 5: sp_huy_mon_ngoai_le dung PIN ('9999') -> thanh cong + ghi JSONB
    -- ------------------------------------------------------------------------
    PERFORM set_config('app.ma_nv', v_nv_pv::TEXT, true);
    PERFORM set_config('app.db_role', 'role_phucvu', true);
    CALL sp_huy_mon_ngoai_le(v_ma_ct_1, v_nv_ql, '9999', 'SAI_MON', 'Khach bao sai mon');

    SELECT ma_log INTO v_log_id
    FROM nhat_ky_thao_tac
    WHERE ma_ban_ghi = v_ma_ct_1
      AND hanh_dong = 'HUY_MON_NGOAI_LE'
      AND ma_nv_thuc_hien = v_nv_pv
      AND ma_nv_duyet = v_nv_ql
      AND ma_ly_do = 'SAI_MON';

    IF v_log_id IS NOT NULL THEN
        RAISE NOTICE '[PASS 5/6] Huy ngoai le dung PIN thanh cong, ghi du nguoi thao tac + nguoi duyet + JSONB (ma_log = %).', v_log_id;
    ELSE
        RAISE EXCEPTION '[FAIL 5/6] Khong tim thay log huy ngoai le hop le!';
    END IF;

    -- ------------------------------------------------------------------------
    -- TEST 6: trg_nhat_ky_bat_bien chan UPDATE va DELETE tren nhat_ky_thao_tac
    -- ------------------------------------------------------------------------
    v_passed := FALSE;
    BEGIN
        UPDATE nhat_ky_thao_tac SET chi_tiet = 'Sua trom log' WHERE ma_log = v_log_id;
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    IF NOT v_passed THEN
        RAISE EXCEPTION '[FAIL 6a/6] Trigger khong chan UPDATE tren nhat_ky_thao_tac!';
    END IF;

    v_passed := FALSE;
    BEGIN
        DELETE FROM nhat_ky_thao_tac WHERE ma_log = v_log_id;
    EXCEPTION WHEN raise_exception THEN
        v_passed := TRUE;
    END;
    IF v_passed THEN
        RAISE NOTICE '[PASS 6/6] trg_nhat_ky_bat_bien chan thanh cong ca UPDATE lan DELETE tren Audit Log.';
    ELSE
        RAISE EXCEPTION '[FAIL 6b/6] Trigger khong chan DELETE tren nhat_ky_thao_tac!';
    END IF;

    RAISE NOTICE '====================================================================';
    RAISE NOTICE 'HOAN TAT 6/6 TEST CASE NGAY 2 CUA TV2! DANG ROLLBACK DON SACH DB...';
    RAISE NOTICE '====================================================================';
END $$;

ROLLBACK;