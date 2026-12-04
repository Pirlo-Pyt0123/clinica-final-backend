-- PKG_REPORTS
-- Module: financial reports (income and expenses). Read-only, does not
-- modify data. Error range: -20600 to -20699.

CREATE OR REPLACE PACKAGE pkg_reports AS

  FUNCTION income_by_day(
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN SYS_REFCURSOR;

  FUNCTION pharmacy_expenses(
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN SYS_REFCURSOR;

  FUNCTION period_balance(
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN SYS_REFCURSOR;

  FUNCTION total_billed_by_doctor(
    p_doctor_id  IN RAW,
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN NUMBER;

END pkg_reports;
/

CREATE OR REPLACE PACKAGE BODY pkg_reports AS

  -- Income = valid payments received during the period.
  FUNCTION income_by_day(
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    OPEN v_cursor FOR
      SELECT TRUNC(paid_at) AS day, pm.name AS payment_method, SUM(amount) AS income
      FROM payments p
      JOIN payment_methods pm ON pm.id = p.payment_method_id
      WHERE p.status = 'valid'
        AND TRUNC(p.paid_at) BETWEEN p_start_date AND p_end_date
      GROUP BY TRUNC(paid_at), pm.name
      ORDER BY day;
    RETURN v_cursor;
  END income_by_day;

  -- Expenses = cost of pharmacy stock-in movements recorded during the
  -- period (what the clinic spent buying medicine).
  FUNCTION pharmacy_expenses(
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    OPEN v_cursor FOR
      SELECT TRUNC(m.movement_date) AS day, pp.name AS product,
             m.quantity, pp.price AS unit_price,
             m.quantity * pp.price AS expense
      FROM pharmacy_movements m
      JOIN pharmacy_products pp ON pp.id = m.product_id
      WHERE m.movement_type = 'IN'
        AND TRUNC(m.movement_date) BETWEEN p_start_date AND p_end_date
      ORDER BY day;
    RETURN v_cursor;
  END pharmacy_expenses;

  FUNCTION period_balance(
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN SYS_REFCURSOR IS
    v_cursor  SYS_REFCURSOR;
    v_income  NUMBER;
    v_expense NUMBER;
  BEGIN
    SELECT NVL(SUM(amount), 0) INTO v_income
    FROM payments
    WHERE status = 'valid' AND TRUNC(paid_at) BETWEEN p_start_date AND p_end_date;

    SELECT NVL(SUM(m.quantity * pp.price), 0) INTO v_expense
    FROM pharmacy_movements m
    JOIN pharmacy_products pp ON pp.id = m.product_id
    WHERE m.movement_type = 'IN' AND TRUNC(m.movement_date) BETWEEN p_start_date AND p_end_date;

    OPEN v_cursor FOR
      SELECT p_start_date AS from_date, p_end_date AS to_date,
             v_income AS income, v_expense AS expenses,
             v_income - v_expense AS balance
      FROM dual;
    RETURN v_cursor;
  END period_balance;

  FUNCTION total_billed_by_doctor(
    p_doctor_id  IN RAW,
    p_start_date IN DATE,
    p_end_date   IN DATE
  ) RETURN NUMBER IS
    v_total NUMBER;
  BEGIN
    SELECT NVL(SUM(p.amount), 0) INTO v_total
    FROM payments p
    JOIN treatment_records tr ON tr.id = p.treatment_record_id
    JOIN appointments a ON a.treatment_record_id = tr.id
    WHERE a.doctor_id = p_doctor_id
      AND p.status = 'valid'
      AND TRUNC(p.paid_at) BETWEEN p_start_date AND p_end_date;
    RETURN v_total;
  END total_billed_by_doctor;

END pkg_reports;
/
