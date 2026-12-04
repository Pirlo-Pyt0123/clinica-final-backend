-- PKG_BILLING
-- Module: treatment billing, prescription and certificate issuance.
-- Error range: -20500 to -20599.

CREATE OR REPLACE PACKAGE pkg_billing AS

  ex_invalid_amount EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_invalid_amount, -20501);

  TYPE t_prescription_item IS RECORD (
    product_id   RAW(16),
    quantity     NUMBER,
    instructions VARCHAR2(255)
  );
  TYPE t_prescription_items IS TABLE OF t_prescription_item INDEX BY PLS_INTEGER;

  FUNCTION create_payment(
    p_treatment_record_id IN RAW,
    p_payment_method_id   IN RAW,
    p_amount              IN NUMBER,
    p_payment_type        IN payments.payment_type%TYPE DEFAULT 'partial'
  ) RETURN RAW;

  PROCEDURE void_payment(
    p_payment_id IN RAW,
    p_reason     IN VARCHAR2
  );

  FUNCTION total_paid(p_treatment_record_id IN RAW) RETURN NUMBER;

  FUNCTION issue_prescription(
    p_treatment_record_id IN RAW,
    p_doctor_id           IN RAW,
    p_items               IN t_prescription_items
  ) RETURN RAW;

  PROCEDURE void_prescription(p_prescription_id IN RAW);

  FUNCTION issue_certificate(
    p_treatment_record_id IN RAW,
    p_doctor_id           IN RAW,
    p_certificate_type    IN certificates.certificate_type%TYPE,
    p_content             IN certificates.content%TYPE
  ) RETURN RAW;

  PROCEDURE void_certificate(p_certificate_id IN RAW);

END pkg_billing;
/

CREATE OR REPLACE PACKAGE BODY pkg_billing AS

  FUNCTION create_payment(
    p_treatment_record_id IN RAW,
    p_payment_method_id   IN RAW,
    p_amount              IN NUMBER,
    p_payment_type        IN payments.payment_type%TYPE DEFAULT 'partial'
  ) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    IF p_amount <= 0 THEN
      RAISE_APPLICATION_ERROR(-20501, 'The payment amount must be greater than zero.');
    END IF;

    INSERT INTO payments(treatment_record_id, payment_method_id, amount, payment_type)
    VALUES (p_treatment_record_id, p_payment_method_id, p_amount, p_payment_type)
    RETURNING id INTO v_id;

    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END create_payment;

  PROCEDURE void_payment(
    p_payment_id IN RAW,
    p_reason     IN VARCHAR2
  ) IS
  BEGIN
    UPDATE payments
       SET status = 'voided', voided_reason = p_reason
     WHERE id = p_payment_id AND status = 'valid';

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20502,
        'The payment does not exist or was already voided.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END void_payment;

  FUNCTION total_paid(p_treatment_record_id IN RAW) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    SELECT NVL(SUM(amount), 0) INTO v_total
    FROM payments
    WHERE treatment_record_id = p_treatment_record_id AND status = 'valid';
    RETURN v_total;
  END total_paid;

  -- Issuing a prescription deducts pharmacy stock for each item, using
  -- PKG_PHARMACY.register_stock_out: this is the clearest example of
  -- modularity, one module reuses the other instead of repeating the
  -- inventory logic. Everything happens in a single transaction: if any
  -- product lacks stock, nothing is saved, not the prescription nor any
  -- of the stock already processed.
  FUNCTION issue_prescription(
    p_treatment_record_id IN RAW,
    p_doctor_id           IN RAW,
    p_items               IN t_prescription_items
  ) RETURN RAW IS
    v_prescription_id RAW(16);
  BEGIN
    INSERT INTO prescriptions(treatment_record_id, doctor_id)
    VALUES (p_treatment_record_id, p_doctor_id)
    RETURNING id INTO v_prescription_id;

    FOR i IN 1 .. p_items.COUNT LOOP
      INSERT INTO prescription_items(prescription_id, product_id, quantity, instructions)
      VALUES (v_prescription_id, p_items(i).product_id, p_items(i).quantity, p_items(i).instructions);

      pkg_pharmacy.register_stock_out(
        p_product_id => p_items(i).product_id,
        p_quantity   => p_items(i).quantity,
        p_reason     => 'Prescription ' || RAWTOHEX(v_prescription_id),
        p_user_id    => p_doctor_id
      );
    END LOOP;

    COMMIT;
    RETURN v_prescription_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END issue_prescription;

  PROCEDURE void_prescription(p_prescription_id IN RAW) IS
  BEGIN
    UPDATE prescriptions SET status = 'VOIDED'
     WHERE id = p_prescription_id AND status = 'ISSUED';
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20503, 'The prescription does not exist or was already voided.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END void_prescription;

  FUNCTION issue_certificate(
    p_treatment_record_id IN RAW,
    p_doctor_id           IN RAW,
    p_certificate_type    IN certificates.certificate_type%TYPE,
    p_content             IN certificates.content%TYPE
  ) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    INSERT INTO certificates(treatment_record_id, doctor_id, certificate_type, content)
    VALUES (p_treatment_record_id, p_doctor_id, p_certificate_type, p_content)
    RETURNING id INTO v_id;
    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END issue_certificate;

  PROCEDURE void_certificate(p_certificate_id IN RAW) IS
  BEGIN
    UPDATE certificates SET status = 'VOIDED'
     WHERE id = p_certificate_id AND status = 'ISSUED';
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20504, 'The certificate does not exist or was already voided.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END void_certificate;

END pkg_billing;
/
