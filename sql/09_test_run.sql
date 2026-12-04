-- Practical execution of the ClinicaFinalBD project.
-- Tests each package in order: security -> patients -> appointments ->
-- odontogram -> pharmacy -> billing (prescriptions/certificates) -> reports.
-- Meant to be run with SET SERVEROUTPUT ON.

SET SERVEROUTPUT ON SIZE UNLIMITED
DECLARE
  v_doctor_id   RAW(16);
  v_patient_id  RAW(16);
  v_cat_id      RAW(16);
  v_proc_id     RAW(16);
  v_method_id   RAW(16);
  v_appt_id     RAW(16);
  v_tr_id       RAW(16);
  v_prod_id     RAW(16);
  v_rx_id       RAW(16);
  v_cert_id     RAW(16);
  v_payment_id  RAW(16);
  v_cursor      SYS_REFCURSOR;
  v_txt1        VARCHAR2(200);
  v_txt2        VARCHAR2(200);
  v_txt3        VARCHAR2(200);
  v_txt4        VARCHAR2(200);
  v_raw1        RAW(16);
  v_num1        NUMBER;
  v_num2        NUMBER;
  v_num3        NUMBER;
  v_dt1         DATE;
  v_dt2         DATE;
  v_ts1         TIMESTAMP;
  v_items       pkg_billing.t_prescription_items;
BEGIN
  DBMS_OUTPUT.PUT_LINE('=== 1) PKG_SECURITY: roles and users ===');
  v_raw1 := pkg_security.create_role('doctor', 'Clinic medical staff');
  v_raw1 := pkg_security.create_role('front_desk', 'Administrative staff');
  v_raw1 := pkg_security.create_role('patient', 'Clinic patient');

  v_doctor_id := pkg_security.create_user(
    p_ci => '1234567', p_names => 'Ana', p_maternal_surname => 'Rojas',
    p_paternal_surname => 'Mendez', p_username => 'ana.mendez',
    p_email => 'ana@clinic.test', p_password => 'Secret123',
    p_role_name => 'doctor'
  );
  DBMS_OUTPUT.PUT_LINE('Doctor created: ' || RAWTOHEX(v_doctor_id));

  BEGIN
    v_raw1 := pkg_security.validate_login('ana.mendez', 'wrong_password');
    DBMS_OUTPUT.PUT_LINE('ERROR: should not allow login with wrong password');
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('OK, rejected wrong password: ' || SQLERRM);
  END;

  IF pkg_security.validate_login('ana.mendez', 'Secret123') IS NOT NULL THEN
    DBMS_OUTPUT.PUT_LINE('OK, correct login with valid password.');
  END IF;

  DBMS_OUTPUT.PUT_LINE('=== 2) PKG_PATIENTS: registration + clinical record ===');
  v_patient_id := pkg_patients.register_patient(
    p_ci => '9988776', p_names => 'Luis', p_maternal_surname => 'Flores',
    p_paternal_surname => 'Quispe', p_username => 'luis.quispe',
    p_password => 'Patient123', p_birth_date => DATE '1995-05-20',
    p_sex => 'M', p_address => 'Av. Siempre Viva 123'
  );
  DBMS_OUTPUT.PUT_LINE('Patient created: ' || RAWTOHEX(v_patient_id));

  SELECT tr.id INTO v_tr_id FROM treatment_records tr
    JOIN clinic_histories ch ON ch.id = tr.clinic_history_id
    WHERE ch.patient_id = v_patient_id;
  DBMS_OUTPUT.PUT_LINE('Patient treatment_record_id: ' || RAWTOHEX(v_tr_id));

  DBMS_OUTPUT.PUT_LINE('=== 3) PKG_APPOINTMENTS: schedule, conflict, cancel ===');
  v_appt_id := pkg_appointments.schedule_appointment(
    p_treatment_record_id => v_tr_id, p_doctor_id => v_doctor_id,
    p_appt_date => TRUNC(SYSDATE),
    p_start_time => SYSTIMESTAMP + INTERVAL '1' HOUR,
    p_end_time   => SYSTIMESTAMP + INTERVAL '2' HOUR,
    p_observation => 'Routine checkup'
  );
  DBMS_OUTPUT.PUT_LINE('Appointment created: ' || RAWTOHEX(v_appt_id));

  BEGIN
    v_raw1 := pkg_appointments.schedule_appointment(
      p_treatment_record_id => v_tr_id, p_doctor_id => v_doctor_id,
      p_appt_date => TRUNC(SYSDATE),
      p_start_time => SYSTIMESTAMP + INTERVAL '1' HOUR + INTERVAL '30' MINUTE,
      p_end_time   => SYSTIMESTAMP + INTERVAL '2' HOUR + INTERVAL '30' MINUTE
    );
    DBMS_OUTPUT.PUT_LINE('ERROR: should not allow schedule conflict');
  EXCEPTION
    WHEN pkg_appointments.ex_schedule_conflict THEN
      DBMS_OUTPUT.PUT_LINE('OK, rejected schedule conflict: ' || SQLERRM);
  END;

  pkg_appointments.change_status(v_appt_id, 'attended');
  DBMS_OUTPUT.PUT_LINE('Appointment marked as attended.');

  DBMS_OUTPUT.PUT_LINE('=== 4) PKG_ODONTOGRAM: register findings ===');
  v_raw1 := pkg_odontogram.register_tooth('11', 'Upper right central incisor');
  v_raw1 := pkg_odontogram.register_tooth('21', 'Upper left central incisor');
  pkg_odontogram.register_finding(v_patient_id, '11', '1,2', 'Mild caries on mesial surface');
  pkg_odontogram.register_finding(v_patient_id, '21', '3', 'Superficial fissure');

  v_cursor := pkg_odontogram.get_odontogram(v_patient_id);
  LOOP
    FETCH v_cursor INTO v_txt1, v_txt2, v_txt3, v_txt4, v_ts1;
    EXIT WHEN v_cursor%NOTFOUND;
  END LOOP;
  CLOSE v_cursor;
  DBMS_OUTPUT.PUT_LINE('Odontogram findings registered OK.');

  DBMS_OUTPUT.PUT_LINE('=== 5) PKG_PHARMACY: stock, in, out, alert ===');
  v_prod_id := pkg_pharmacy.register_product(
    p_name => 'Ibuprofen 400mg', p_lab => 'Lafar', p_unit_measure => 'tablet',
    p_minimum_stock => 10, p_price => 0.80
  );
  pkg_pharmacy.register_stock_in(v_prod_id, 100, 'Initial purchase', v_doctor_id);
  pkg_pharmacy.register_stock_out(v_prod_id, 95, 'Used in prescriptions', v_doctor_id);

  BEGIN
    pkg_pharmacy.register_stock_out(v_prod_id, 50, 'Excessive withdrawal', v_doctor_id);
    DBMS_OUTPUT.PUT_LINE('ERROR: should not allow withdrawal without enough stock');
  EXCEPTION
    WHEN pkg_pharmacy.ex_insufficient_stock THEN
      DBMS_OUTPUT.PUT_LINE('OK, rejected withdrawal without enough stock: ' || SQLERRM);
  END;

  v_cursor := pkg_pharmacy.low_stock_alert;
  FETCH v_cursor INTO v_raw1, v_txt1, v_num1, v_num2;
  IF v_cursor%FOUND THEN
    DBMS_OUTPUT.PUT_LINE('Low stock alert detected for: ' || v_txt1
      || ' (current=' || v_num1 || ', minimum=' || v_num2 || ')');
  END IF;
  CLOSE v_cursor;

  DBMS_OUTPUT.PUT_LINE('=== 6) PKG_BILLING: payment, prescription (deducts pharmacy stock), certificate ===');
  INSERT INTO categories(name) VALUES ('General dentistry') RETURNING id INTO v_cat_id;
  INSERT INTO procedures(category_id, name, description, price, billing_type)
    VALUES (v_cat_id, 'Dental cleaning', 'Prophylaxis', 150.00, 'UNIT')
    RETURNING id INTO v_proc_id;
  INSERT INTO payment_methods(name) VALUES ('Cash') RETURNING id INTO v_method_id;
  COMMIT;

  v_payment_id := pkg_billing.create_payment(v_tr_id, v_method_id, 150.00, 'final');
  DBMS_OUTPUT.PUT_LINE('Payment created: ' || RAWTOHEX(v_payment_id)
    || ', total paid=' || pkg_billing.total_paid(v_tr_id));

  v_items(1).product_id   := v_prod_id;
  v_items(1).quantity      := 4;
  v_items(1).instructions  := '1 tablet every 8 hours for 2 days';

  v_rx_id := pkg_billing.issue_prescription(v_tr_id, v_doctor_id, v_items);
  DBMS_OUTPUT.PUT_LINE('Prescription issued: ' || RAWTOHEX(v_rx_id));

  SELECT current_stock INTO v_num1 FROM pharmacy_products WHERE id = v_prod_id;
  DBMS_OUTPUT.PUT_LINE('Pharmacy stock after prescription: ' || v_num1 || ' (should be 1)');

  v_cert_id := pkg_billing.issue_certificate(
    v_tr_id, v_doctor_id, 'Attendance certificate',
    'This certifies the patient attended a dental checkup on ' || TO_CHAR(SYSDATE, 'DD/MM/YYYY')
  );
  DBMS_OUTPUT.PUT_LINE('Certificate issued: ' || RAWTOHEX(v_cert_id));

  DBMS_OUTPUT.PUT_LINE('=== 7) PKG_REPORTS: income, expenses, balance ===');
  v_cursor := pkg_reports.period_balance(TRUNC(SYSDATE) - 1, TRUNC(SYSDATE) + 1);
  FETCH v_cursor INTO v_dt1, v_dt2, v_num1, v_num2, v_num3;
  CLOSE v_cursor;
  DBMS_OUTPUT.PUT_LINE('Period balance: income=' || v_num1
    || ', expenses=' || v_num2 || ', balance=' || v_num3);

  DBMS_OUTPUT.PUT_LINE('=== DONE: all modules ran successfully ===');
END;
/
