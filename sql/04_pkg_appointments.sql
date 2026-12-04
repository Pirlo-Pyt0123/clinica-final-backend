-- PKG_APPOINTMENTS
-- Module: appointment scheduling (doctor's agenda). Error range: -20200 to -20299.

CREATE OR REPLACE PACKAGE pkg_appointments AS

  ex_schedule_conflict EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_schedule_conflict, -20201);

  ex_invalid_status EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_invalid_status, -20202);

  FUNCTION schedule_appointment(
    p_treatment_record_id IN RAW,
    p_doctor_id           IN RAW,
    p_appt_date           IN DATE,
    p_start_time          IN TIMESTAMP,
    p_end_time            IN TIMESTAMP,
    p_observation         IN appointments.observation%TYPE DEFAULT NULL
  ) RETURN RAW;

  PROCEDURE change_status(
    p_appointment_id IN RAW,
    p_new_status     IN appointments.status%TYPE
  );

  PROCEDURE cancel_appointment(
    p_appointment_id IN RAW,
    p_reason         IN VARCHAR2
  );

  FUNCTION doctor_schedule(
    p_doctor_id IN RAW,
    p_date      IN DATE
  ) RETURN SYS_REFCURSOR;

END pkg_appointments;
/

CREATE OR REPLACE PACKAGE BODY pkg_appointments AS

  -- Private: checks whether the doctor already has another active
  -- appointment that overlaps the given time range before scheduling a new one.
  FUNCTION has_schedule_conflict(
    p_doctor_id  IN RAW,
    p_start_time IN TIMESTAMP,
    p_end_time   IN TIMESTAMP
  ) RETURN BOOLEAN IS
    v_count NUMBER;
  BEGIN
    SELECT COUNT(*) INTO v_count
    FROM appointments
    WHERE doctor_id = p_doctor_id
      AND status NOT IN ('canceled', 'unattended')
      AND start_time < p_end_time
      AND end_time   > p_start_time;
    RETURN v_count > 0;
  END has_schedule_conflict;

  FUNCTION schedule_appointment(
    p_treatment_record_id IN RAW,
    p_doctor_id           IN RAW,
    p_appt_date           IN DATE,
    p_start_time          IN TIMESTAMP,
    p_end_time            IN TIMESTAMP,
    p_observation         IN appointments.observation%TYPE DEFAULT NULL
  ) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    IF has_schedule_conflict(p_doctor_id, p_start_time, p_end_time) THEN
      RAISE_APPLICATION_ERROR(-20201,
        'The doctor already has an appointment at that time.');
    END IF;

    INSERT INTO appointments(
      treatment_record_id, doctor_id, appt_date,
      start_time, end_time, observation
    ) VALUES (
      p_treatment_record_id, p_doctor_id, p_appt_date,
      p_start_time, p_end_time, p_observation
    ) RETURNING id INTO v_id;

    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END schedule_appointment;

  PROCEDURE change_status(
    p_appointment_id IN RAW,
    p_new_status     IN appointments.status%TYPE
  ) IS
  BEGIN
    IF p_new_status NOT IN
       ('pending','process','confirmed','attended','unattended','canceled')
    THEN
      RAISE_APPLICATION_ERROR(-20202, 'Invalid appointment status: ' || p_new_status);
    END IF;

    UPDATE appointments SET status = p_new_status WHERE id = p_appointment_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20203, 'The given appointment does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END change_status;

  PROCEDURE cancel_appointment(
    p_appointment_id IN RAW,
    p_reason         IN VARCHAR2
  ) IS
  BEGIN
    UPDATE appointments
       SET status = 'canceled',
           observation = observation || ' | Canceled: ' || p_reason
     WHERE id = p_appointment_id;

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20203, 'The given appointment does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END cancel_appointment;

  FUNCTION doctor_schedule(
    p_doctor_id IN RAW,
    p_date      IN DATE
  ) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    OPEN v_cursor FOR
      SELECT id, start_time, end_time, status, observation
      FROM appointments
      WHERE doctor_id = p_doctor_id AND appt_date = p_date
      ORDER BY start_time;
    RETURN v_cursor;
  END doctor_schedule;

END pkg_appointments;
/
