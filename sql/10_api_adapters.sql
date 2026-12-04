-- API adapters for the Node/NestJS backend.
-- node-oracledb cannot easily bind RAW ids or PL/SQL-only table types
-- (like PKG_BILLING.t_prescription_items), so these standalone functions
-- wrap the real packages using plain VARCHAR2/CLOB parameters that any
-- driver can bind without trouble. They do not replace the packages,
-- they just translate types at the edge.

CREATE OR REPLACE FUNCTION api_login(
  p_username IN VARCHAR2,
  p_password IN VARCHAR2
) RETURN VARCHAR2 IS
BEGIN
  RETURN RAWTOHEX(pkg_security.validate_login(p_username, p_password));
END;
/

CREATE OR REPLACE FUNCTION api_register_product(
  p_name          IN VARCHAR2,
  p_lab           IN VARCHAR2,
  p_unit_measure  IN VARCHAR2,
  p_minimum_stock IN NUMBER,
  p_price         IN NUMBER
) RETURN VARCHAR2 IS
BEGIN
  RETURN RAWTOHEX(pkg_pharmacy.register_product(p_name, p_lab, p_unit_measure, p_minimum_stock, p_price));
END;
/

CREATE OR REPLACE PROCEDURE api_stock_in(
  p_product_id_hex IN VARCHAR2,
  p_quantity       IN NUMBER,
  p_reason         IN VARCHAR2,
  p_user_id_hex    IN VARCHAR2
) IS
BEGIN
  pkg_pharmacy.register_stock_in(HEXTORAW(p_product_id_hex), p_quantity, p_reason, HEXTORAW(p_user_id_hex));
END;
/

CREATE OR REPLACE PROCEDURE api_stock_out(
  p_product_id_hex IN VARCHAR2,
  p_quantity       IN NUMBER,
  p_reason         IN VARCHAR2,
  p_user_id_hex    IN VARCHAR2
) IS
BEGIN
  pkg_pharmacy.register_stock_out(HEXTORAW(p_product_id_hex), p_quantity, p_reason, HEXTORAW(p_user_id_hex));
END;
/

-- p_items_json looks like: [{"product_id":"<hex>","quantity":2,"instructions":"..."}]
CREATE OR REPLACE FUNCTION api_issue_prescription(
  p_treatment_record_id_hex IN VARCHAR2,
  p_doctor_id_hex           IN VARCHAR2,
  p_items_json              IN CLOB
) RETURN VARCHAR2 IS
  v_items pkg_billing.t_prescription_items;
  v_idx   PLS_INTEGER := 0;
BEGIN
  FOR rec IN (
    SELECT jt.product_id, jt.quantity, jt.instructions
    FROM JSON_TABLE(p_items_json, '$[*]'
      COLUMNS (
        product_id   VARCHAR2(32)  PATH '$.product_id',
        quantity     NUMBER        PATH '$.quantity',
        instructions VARCHAR2(255) PATH '$.instructions'
      )) jt
  ) LOOP
    v_idx := v_idx + 1;
    v_items(v_idx).product_id   := HEXTORAW(rec.product_id);
    v_items(v_idx).quantity     := rec.quantity;
    v_items(v_idx).instructions := rec.instructions;
  END LOOP;

  RETURN RAWTOHEX(pkg_billing.issue_prescription(
    HEXTORAW(p_treatment_record_id_hex), HEXTORAW(p_doctor_id_hex), v_items
  ));
END;
/

CREATE OR REPLACE PROCEDURE api_void_prescription(p_prescription_id_hex IN VARCHAR2) IS
BEGIN
  pkg_billing.void_prescription(HEXTORAW(p_prescription_id_hex));
END;
/

CREATE OR REPLACE FUNCTION api_issue_certificate(
  p_treatment_record_id_hex IN VARCHAR2,
  p_doctor_id_hex           IN VARCHAR2,
  p_certificate_type        IN VARCHAR2,
  p_content                 IN VARCHAR2
) RETURN VARCHAR2 IS
BEGIN
  RETURN RAWTOHEX(pkg_billing.issue_certificate(
    HEXTORAW(p_treatment_record_id_hex), HEXTORAW(p_doctor_id_hex), p_certificate_type, p_content
  ));
END;
/

CREATE OR REPLACE PROCEDURE api_void_certificate(p_certificate_id_hex IN VARCHAR2) IS
BEGIN
  pkg_billing.void_certificate(HEXTORAW(p_certificate_id_hex));
END;
/

-- ===========================================================
-- Odontogram
-- ===========================================================

CREATE OR REPLACE FUNCTION api_register_tooth(
  p_code IN VARCHAR2,
  p_name IN VARCHAR2
) RETURN VARCHAR2 IS
BEGIN
  RETURN RAWTOHEX(pkg_odontogram.register_tooth(p_code, p_name));
END;
/

CREATE OR REPLACE PROCEDURE api_register_finding(
  p_patient_id_hex IN VARCHAR2,
  p_tooth_code     IN VARCHAR2,
  p_area_selected  IN VARCHAR2,
  p_observation    IN VARCHAR2
) IS
BEGIN
  pkg_odontogram.register_finding(HEXTORAW(p_patient_id_hex), p_tooth_code, p_area_selected, p_observation);
END;
/

-- ===========================================================
-- Appointments
-- ===========================================================

CREATE OR REPLACE FUNCTION api_schedule_appointment(
  p_treatment_record_id_hex IN VARCHAR2,
  p_doctor_id_hex           IN VARCHAR2,
  p_appt_date               IN VARCHAR2,  -- 'YYYY-MM-DD'
  p_start_time              IN VARCHAR2,  -- 'YYYY-MM-DD HH24:MI'
  p_end_time                IN VARCHAR2,  -- 'YYYY-MM-DD HH24:MI'
  p_observation             IN VARCHAR2
) RETURN VARCHAR2 IS
BEGIN
  RETURN RAWTOHEX(pkg_appointments.schedule_appointment(
    HEXTORAW(p_treatment_record_id_hex),
    HEXTORAW(p_doctor_id_hex),
    TO_DATE(p_appt_date, 'YYYY-MM-DD'),
    TO_TIMESTAMP(p_start_time, 'YYYY-MM-DD HH24:MI'),
    TO_TIMESTAMP(p_end_time, 'YYYY-MM-DD HH24:MI'),
    p_observation
  ));
END;
/

CREATE OR REPLACE PROCEDURE api_change_appointment_status(
  p_appointment_id_hex IN VARCHAR2,
  p_new_status         IN VARCHAR2
) IS
BEGIN
  pkg_appointments.change_status(HEXTORAW(p_appointment_id_hex), p_new_status);
END;
/

CREATE OR REPLACE PROCEDURE api_cancel_appointment(
  p_appointment_id_hex IN VARCHAR2,
  p_reason             IN VARCHAR2
) IS
BEGIN
  pkg_appointments.cancel_appointment(HEXTORAW(p_appointment_id_hex), p_reason);
END;
/
