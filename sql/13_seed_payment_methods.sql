-- Payment methods used by the new Facturación (billing) screen.
-- 'Cash' already comes from 09_test_run.sql. Safe to re-run: the unique
-- constraint on payment_methods.name turns a duplicate insert into a no-op.

DECLARE
  PROCEDURE add_method(p_name IN VARCHAR2) IS
  BEGIN
    INSERT INTO payment_methods(name) VALUES (p_name);
    DBMS_OUTPUT.PUT_LINE('Payment method "' || p_name || '" created.');
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      DBMS_OUTPUT.PUT_LINE('Payment method "' || p_name || '" already exists, skipping.');
  END;
BEGIN
  add_method('Tarjeta');
  add_method('Transferencia');
  add_method('QR');
  COMMIT;
END;
/
