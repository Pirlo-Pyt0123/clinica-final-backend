-- PKG_PATIENTS
-- Module: patient registration and opening of their clinical record
-- (clinic history + odontogram). Error range: -20100 to -20199.

CREATE OR REPLACE PACKAGE pkg_patients AS

  ex_duplicate_patient EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_duplicate_patient, -20101);

  FUNCTION register_patient(
    p_ci               IN users.ci%TYPE,
    p_names            IN users.names%TYPE,
    p_maternal_surname IN users.maternal_surname%TYPE,
    p_paternal_surname IN users.paternal_surname%TYPE,
    p_username         IN users.username%TYPE,
    p_password         IN VARCHAR2,
    p_birth_date       IN patients.birth_date%TYPE,
    p_sex              IN patients.sex%TYPE,
    p_address          IN patients.address%TYPE
  ) RETURN RAW;  -- returns the patient_id

  PROCEDURE open_clinical_record(p_patient_id IN RAW);

  FUNCTION find_by_ci(p_ci IN users.ci%TYPE) RETURN SYS_REFCURSOR;

END pkg_patients;
/

CREATE OR REPLACE PACKAGE BODY pkg_patients AS

  FUNCTION register_patient(
    p_ci               IN users.ci%TYPE,
    p_names            IN users.names%TYPE,
    p_maternal_surname IN users.maternal_surname%TYPE,
    p_paternal_surname IN users.paternal_surname%TYPE,
    p_username         IN users.username%TYPE,
    p_password         IN VARCHAR2,
    p_birth_date       IN patients.birth_date%TYPE,
    p_sex              IN patients.sex%TYPE,
    p_address          IN patients.address%TYPE
  ) RETURN RAW IS
    v_user_id    RAW(16);
    v_patient_id RAW(16);
  BEGIN
    -- Reuses PKG_SECURITY: a patient is also a user with the 'patient'
    -- role. This is modularity: the user-creation logic is not repeated,
    -- just reused.
    v_user_id := pkg_security.create_user(
      p_ci, p_names, p_maternal_surname, p_paternal_surname,
      p_username, NULL, p_password, 'patient'
    );

    INSERT INTO patients(user_id, birth_date, sex, address)
    VALUES (v_user_id, p_birth_date, p_sex, p_address)
    RETURNING id INTO v_patient_id;

    open_clinical_record(v_patient_id);

    COMMIT;
    RETURN v_patient_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END register_patient;

  PROCEDURE open_clinical_record(p_patient_id IN RAW) IS
    v_history_id RAW(16);
  BEGIN
    INSERT INTO odontograms(patient_id) VALUES (p_patient_id);

    INSERT INTO clinic_histories(patient_id)
    VALUES (p_patient_id)
    RETURNING id INTO v_history_id;

    INSERT INTO treatment_records(clinic_history_id) VALUES (v_history_id);
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      RAISE_APPLICATION_ERROR(-20101, 'This patient already has a clinical record open.');
  END open_clinical_record;

  FUNCTION find_by_ci(p_ci IN users.ci%TYPE) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    OPEN v_cursor FOR
      SELECT p.id AS patient_id, u.ci, u.names, u.paternal_surname,
             u.maternal_surname, p.sex, p.birth_date
      FROM patients p
      JOIN users u ON u.id = p.user_id
      WHERE u.ci = p_ci;
    RETURN v_cursor;
  END find_by_ci;

END pkg_patients;
/
