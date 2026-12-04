-- PKG_ODONTOGRAM
-- Module: recording clinical findings per tooth on a patient's odontogram.
-- Error range: -20300 to -20399.

CREATE OR REPLACE PACKAGE pkg_odontogram AS

  ex_tooth_not_found EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_tooth_not_found, -20301);

  FUNCTION register_tooth(
    p_code IN teeth.code%TYPE,
    p_name IN teeth.name%TYPE
  ) RETURN RAW;

  PROCEDURE register_finding(
    p_patient_id    IN RAW,
    p_tooth_code    IN teeth.code%TYPE,
    p_area_selected IN odontogram_teeth.area_selected%TYPE,
    p_observation   IN odontogram_teeth.observation%TYPE DEFAULT NULL
  );

  FUNCTION get_odontogram(p_patient_id IN RAW) RETURN SYS_REFCURSOR;

END pkg_odontogram;
/

CREATE OR REPLACE PACKAGE BODY pkg_odontogram AS

  FUNCTION register_tooth(
    p_code IN teeth.code%TYPE,
    p_name IN teeth.name%TYPE
  ) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    INSERT INTO teeth(code, name) VALUES (p_code, p_name)
    RETURNING id INTO v_id;
    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      SELECT id INTO v_id FROM teeth WHERE code = p_code;
      RETURN v_id;
  END register_tooth;

  PROCEDURE register_finding(
    p_patient_id    IN RAW,
    p_tooth_code    IN teeth.code%TYPE,
    p_area_selected IN odontogram_teeth.area_selected%TYPE,
    p_observation   IN odontogram_teeth.observation%TYPE DEFAULT NULL
  ) IS
    v_odontogram_id RAW(16);
    v_tooth_id      RAW(16);
  BEGIN
    SELECT id INTO v_odontogram_id FROM odontograms WHERE patient_id = p_patient_id;

    BEGIN
      SELECT id INTO v_tooth_id FROM teeth WHERE code = p_tooth_code;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20301,
          'Tooth with code "' || p_tooth_code || '" is not registered.');
    END;

    INSERT INTO odontogram_teeth(odontogram_id, tooth_id, area_selected, observation)
    VALUES (v_odontogram_id, v_tooth_id, p_area_selected, p_observation);

    COMMIT;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20302, 'The patient does not have an odontogram open.');
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END register_finding;

  FUNCTION get_odontogram(p_patient_id IN RAW) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    OPEN v_cursor FOR
      SELECT t.code, t.name, ot.area_selected, ot.observation, ot.created_at
      FROM odontogram_teeth ot
      JOIN odontograms o ON o.id = ot.odontogram_id
      JOIN teeth t ON t.id = ot.tooth_id
      WHERE o.patient_id = p_patient_id
      ORDER BY ot.created_at;
    RETURN v_cursor;
  END get_odontogram;

END pkg_odontogram;
/
