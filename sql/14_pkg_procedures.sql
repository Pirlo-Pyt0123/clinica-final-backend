-- PKG_PROCEDURES
-- Module: procedures catalog and billing of treatments performed on a
-- patient (categories/procedures/appointment_procedures). This is the
-- missing link between PKG_BILLING's payments and what they are actually
-- paying for. Error range: -20700 to -20799.

CREATE OR REPLACE PACKAGE pkg_procedures AS

  ex_procedure_not_found EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_procedure_not_found, -20701);

  ex_charge_not_found EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_charge_not_found, -20702);

  FUNCTION register_procedure(
    p_category_name IN categories.name%TYPE,
    p_name          IN procedures.name%TYPE,
    p_description   IN procedures.description%TYPE,
    p_price         IN procedures.price%TYPE,
    p_billing_type  IN procedures.billing_type%TYPE DEFAULT 'UNIT'
  ) RETURN RAW;

  PROCEDURE update_procedure(
    p_procedure_id  IN RAW,
    p_category_name IN categories.name%TYPE,
    p_name          IN procedures.name%TYPE,
    p_description   IN procedures.description%TYPE,
    p_price         IN procedures.price%TYPE,
    p_billing_type  IN procedures.billing_type%TYPE
  );

  PROCEDURE deactivate_procedure(p_procedure_id IN RAW);

  PROCEDURE reactivate_procedure(p_procedure_id IN RAW);

  -- Snapshots the catalog price (price_original) so a later price change
  -- never rewrites what was actually billed in the past; price_base is
  -- price_original minus the discount, i.e. what's actually owed.
  FUNCTION charge_procedure(
    p_treatment_record_id IN RAW,
    p_procedure_id        IN RAW,
    p_appointment_id      IN RAW DEFAULT NULL,
    p_discount            IN NUMBER DEFAULT 0,
    p_observation         IN VARCHAR2 DEFAULT NULL
  ) RETURN RAW;

  PROCEDURE remove_charge(p_appointment_procedure_id IN RAW);

  FUNCTION total_billed(p_treatment_record_id IN RAW) RETURN NUMBER;

END pkg_procedures;
/

CREATE OR REPLACE PACKAGE BODY pkg_procedures AS

  -- Keeps the catalog form simple (free-text category): finds the
  -- category by name, creating it on the fly if it doesn't exist yet.
  FUNCTION find_or_create_category(p_name IN categories.name%TYPE) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    BEGIN
      SELECT id INTO v_id FROM categories WHERE name = p_name;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        INSERT INTO categories(name) VALUES (p_name) RETURNING id INTO v_id;
    END;
    RETURN v_id;
  END find_or_create_category;

  FUNCTION register_procedure(
    p_category_name IN categories.name%TYPE,
    p_name          IN procedures.name%TYPE,
    p_description   IN procedures.description%TYPE,
    p_price         IN procedures.price%TYPE,
    p_billing_type  IN procedures.billing_type%TYPE DEFAULT 'UNIT'
  ) RETURN RAW IS
    v_category_id RAW(16);
    v_id          RAW(16);
  BEGIN
    v_category_id := find_or_create_category(p_category_name);

    INSERT INTO procedures(category_id, name, description, price, billing_type)
    VALUES (v_category_id, p_name, p_description, p_price, p_billing_type)
    RETURNING id INTO v_id;

    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END register_procedure;

  PROCEDURE update_procedure(
    p_procedure_id  IN RAW,
    p_category_name IN categories.name%TYPE,
    p_name          IN procedures.name%TYPE,
    p_description   IN procedures.description%TYPE,
    p_price         IN procedures.price%TYPE,
    p_billing_type  IN procedures.billing_type%TYPE
  ) IS
    v_category_id RAW(16);
  BEGIN
    v_category_id := find_or_create_category(p_category_name);

    UPDATE procedures
       SET category_id = v_category_id,
           name = p_name,
           description = p_description,
           price = p_price,
           billing_type = p_billing_type
     WHERE id = p_procedure_id;

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20701, 'The given procedure does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END update_procedure;

  PROCEDURE deactivate_procedure(p_procedure_id IN RAW) IS
  BEGIN
    UPDATE procedures SET status = 0 WHERE id = p_procedure_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20701, 'The given procedure does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END deactivate_procedure;

  PROCEDURE reactivate_procedure(p_procedure_id IN RAW) IS
  BEGIN
    UPDATE procedures SET status = 1 WHERE id = p_procedure_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20701, 'The given procedure does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END reactivate_procedure;

  FUNCTION charge_procedure(
    p_treatment_record_id IN RAW,
    p_procedure_id        IN RAW,
    p_appointment_id      IN RAW DEFAULT NULL,
    p_discount            IN NUMBER DEFAULT 0,
    p_observation         IN VARCHAR2 DEFAULT NULL
  ) RETURN RAW IS
    v_price NUMBER;
    v_id    RAW(16);
  BEGIN
    SELECT price INTO v_price FROM procedures WHERE id = p_procedure_id;

    INSERT INTO appointment_procedures(
      appointment_id, treatment_record_id, procedure_id,
      discount, completed, price_original, price_base, observation
    ) VALUES (
      p_appointment_id, p_treatment_record_id, p_procedure_id,
      p_discount, 1, v_price, v_price - p_discount, p_observation
    ) RETURNING id INTO v_id;

    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20701, 'The given procedure does not exist.');
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END charge_procedure;

  PROCEDURE remove_charge(p_appointment_procedure_id IN RAW) IS
  BEGIN
    DELETE FROM appointment_procedures WHERE id = p_appointment_procedure_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20702, 'The given charge does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END remove_charge;

  FUNCTION total_billed(p_treatment_record_id IN RAW) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    SELECT NVL(SUM(price_base), 0) INTO v_total
    FROM appointment_procedures
    WHERE treatment_record_id = p_treatment_record_id;
    RETURN v_total;
  END total_billed;

END pkg_procedures;
/
