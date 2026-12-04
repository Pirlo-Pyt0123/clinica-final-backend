-- PKG_PHARMACY
-- Module: pharmacy inventory (stock in/out). Error range: -20400 to -20499.

CREATE OR REPLACE PACKAGE pkg_pharmacy AS

  ex_insufficient_stock EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_insufficient_stock, -20401);

  FUNCTION register_product(
    p_name          IN pharmacy_products.name%TYPE,
    p_lab           IN pharmacy_products.lab%TYPE,
    p_unit_measure  IN pharmacy_products.unit_measure%TYPE,
    p_minimum_stock IN pharmacy_products.minimum_stock%TYPE,
    p_price         IN pharmacy_products.price%TYPE
  ) RETURN RAW;

  PROCEDURE update_product(
    p_id            IN RAW,
    p_name          IN pharmacy_products.name%TYPE,
    p_lab           IN pharmacy_products.lab%TYPE,
    p_unit_measure  IN pharmacy_products.unit_measure%TYPE,
    p_minimum_stock IN pharmacy_products.minimum_stock%TYPE,
    p_price         IN pharmacy_products.price%TYPE
  );

  PROCEDURE register_stock_in(
    p_product_id IN RAW,
    p_quantity   IN NUMBER,
    p_reason     IN VARCHAR2,
    p_user_id    IN RAW
  );

  PROCEDURE register_stock_out(
    p_product_id IN RAW,
    p_quantity   IN NUMBER,
    p_reason     IN VARCHAR2,
    p_user_id    IN RAW
  );

  FUNCTION low_stock_alert RETURN SYS_REFCURSOR;

END pkg_pharmacy;
/

CREATE OR REPLACE PACKAGE BODY pkg_pharmacy AS

  FUNCTION register_product(
    p_name          IN pharmacy_products.name%TYPE,
    p_lab           IN pharmacy_products.lab%TYPE,
    p_unit_measure  IN pharmacy_products.unit_measure%TYPE,
    p_minimum_stock IN pharmacy_products.minimum_stock%TYPE,
    p_price         IN pharmacy_products.price%TYPE
  ) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    INSERT INTO pharmacy_products(name, lab, unit_measure, minimum_stock, price)
    VALUES (p_name, p_lab, p_unit_measure, p_minimum_stock, p_price)
    RETURNING id INTO v_id;
    COMMIT;
    RETURN v_id;
  END register_product;

  PROCEDURE update_product(
    p_id            IN RAW,
    p_name          IN pharmacy_products.name%TYPE,
    p_lab           IN pharmacy_products.lab%TYPE,
    p_unit_measure  IN pharmacy_products.unit_measure%TYPE,
    p_minimum_stock IN pharmacy_products.minimum_stock%TYPE,
    p_price         IN pharmacy_products.price%TYPE
  ) IS
  BEGIN
    UPDATE pharmacy_products
       SET name = p_name,
           lab = p_lab,
           unit_measure = p_unit_measure,
           minimum_stock = p_minimum_stock,
           price = p_price
     WHERE id = p_id;

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20402, 'The given product does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END update_product;

  -- Stock in/out is modeled as a single transaction: the movement is
  -- inserted (audit trail) and the product's stock is updated; if either
  -- step fails, everything is rolled back (atomicity).
  PROCEDURE register_stock_in(
    p_product_id IN RAW,
    p_quantity   IN NUMBER,
    p_reason     IN VARCHAR2,
    p_user_id    IN RAW
  ) IS
  BEGIN
    INSERT INTO pharmacy_movements(product_id, movement_type, quantity, reason, user_id)
    VALUES (p_product_id, 'IN', p_quantity, p_reason, p_user_id);

    UPDATE pharmacy_products
       SET current_stock = current_stock + p_quantity
     WHERE id = p_product_id;

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20402, 'The given product does not exist.');
    END IF;

    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END register_stock_in;

  PROCEDURE register_stock_out(
    p_product_id IN RAW,
    p_quantity   IN NUMBER,
    p_reason     IN VARCHAR2,
    p_user_id    IN RAW
  ) IS
    v_current_stock NUMBER;
  BEGIN
    SELECT current_stock INTO v_current_stock
    FROM pharmacy_products WHERE id = p_product_id
    FOR UPDATE;  -- locks the row to avoid race conditions

    IF v_current_stock < p_quantity THEN
      RAISE_APPLICATION_ERROR(-20401,
        'Insufficient stock: available ' || v_current_stock || ', requested ' || p_quantity);
    END IF;

    INSERT INTO pharmacy_movements(product_id, movement_type, quantity, reason, user_id)
    VALUES (p_product_id, 'OUT', p_quantity, p_reason, p_user_id);

    UPDATE pharmacy_products
       SET current_stock = current_stock - p_quantity
     WHERE id = p_product_id;

    COMMIT;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20402, 'The given product does not exist.');
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END register_stock_out;

  FUNCTION low_stock_alert RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    OPEN v_cursor FOR
      SELECT id, name, current_stock, minimum_stock
      FROM pharmacy_products
      WHERE current_stock <= minimum_stock AND status = 1
      ORDER BY current_stock;
    RETURN v_cursor;
  END low_stock_alert;

END pkg_pharmacy;
/

-- Extra table-level safety net: never allow stock to go negative, even if
-- someone does a manual UPDATE without going through the package.
CREATE OR REPLACE TRIGGER trg_pharmacy_stock_not_negative
BEFORE UPDATE OF current_stock ON pharmacy_products
FOR EACH ROW
BEGIN
  IF :NEW.current_stock < 0 THEN
    RAISE_APPLICATION_ERROR(-20401, 'A product''s stock cannot go negative.');
  END IF;
END;
/
