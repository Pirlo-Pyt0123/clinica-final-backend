-- Adds the 'admin' role (doctor/front_desk/patient already come from
-- 09_test_run.sql) plus one test user per role we actually use in the app,
-- so the 3-role login flow (admin / doctor / front_desk) can be tested
-- end-to-end. Safe to re-run: skips anything that already exists.

DECLARE
  v_raw RAW(16);
BEGIN
  BEGIN
    v_raw := pkg_security.create_role('admin', 'Clinic administrator');
    DBMS_OUTPUT.PUT_LINE('Role "admin" created.');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20001 THEN
        DBMS_OUTPUT.PUT_LINE('Role "admin" already exists, skipping.');
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    v_raw := pkg_security.create_user(
      p_ci => '1000001', p_names => 'Carla', p_maternal_surname => 'Lima',
      p_paternal_surname => 'Vega', p_username => 'carla.admin',
      p_email => 'carla.admin@clinic.test', p_password => 'Admin123',
      p_role_name => 'admin'
    );
    DBMS_OUTPUT.PUT_LINE('Admin user created: ' || RAWTOHEX(v_raw));
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20001 THEN
        DBMS_OUTPUT.PUT_LINE('Admin user already exists, skipping.');
      ELSE
        RAISE;
      END IF;
  END;

  BEGIN
    v_raw := pkg_security.create_user(
      p_ci => '1000002', p_names => 'Jorge', p_maternal_surname => 'Paz',
      p_paternal_surname => 'Soliz', p_username => 'jorge.recepcion',
      p_email => 'jorge.recepcion@clinic.test', p_password => 'Front123',
      p_role_name => 'front_desk'
    );
    DBMS_OUTPUT.PUT_LINE('Front desk user created: ' || RAWTOHEX(v_raw));
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -20001 THEN
        DBMS_OUTPUT.PUT_LINE('Front desk user already exists, skipping.');
      ELSE
        RAISE;
      END IF;
  END;
END;
/
