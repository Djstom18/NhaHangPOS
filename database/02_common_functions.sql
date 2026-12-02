-- ============================================================================
-- FILE: 02_common_functions.sql
-- MO TA: Ham dung chung xac thuc PIN Quan ly (SECURITY DEFINER bao ve pin_hash)
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_xac_thuc_pin_quan_ly(
    p_ma_nv INT,
    p_pin   TEXT
) RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_pin_hash TEXT;
BEGIN
    IF p_ma_nv IS NULL OR p_pin IS NULL OR length(trim(p_pin)) = 0 THEN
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

    RETURN (crypt(p_pin, v_pin_hash) = v_pin_hash);
END;
$$;