-- PKG_SECURITY
-- Module: user, role and access control management.
-- Own error code range: -20001 to -20099.

CREATE OR REPLACE PACKAGE pkg_security AS

  ex_duplicate_user EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_duplicate_user, -20001);

  ex_role_not_found EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_role_not_found, -20002);

  ex_invalid_credentials EXCEPTION;
  PRAGMA EXCEPTION_INIT(ex_invalid_credentials, -20003);

  FUNCTION create_role(
    p_name        IN roles.name%TYPE,
    p_description IN roles.description%TYPE
  ) RETURN RAW;

  FUNCTION create_user(
    p_ci               IN users.ci%TYPE,
    p_names            IN users.names%TYPE,
    p_maternal_surname IN users.maternal_surname%TYPE,
    p_paternal_surname IN users.paternal_surname%TYPE,
    p_username         IN users.username%TYPE,
    p_email            IN users.email%TYPE,
    p_password         IN VARCHAR2,
    p_role_name        IN roles.name%TYPE
  ) RETURN RAW;

  PROCEDURE assign_role(
    p_user_id   IN RAW,
    p_role_name IN roles.name%TYPE
  );

  PROCEDURE update_user(
    p_user_id          IN RAW,
    p_names            IN users.names%TYPE,
    p_maternal_surname IN users.maternal_surname%TYPE,
    p_paternal_surname IN users.paternal_surname%TYPE,
    p_email            IN users.email%TYPE,
    p_phone            IN users.phone%TYPE,
    p_role_name        IN roles.name%TYPE
  );

  PROCEDURE deactivate_user(p_user_id IN RAW);

  PROCEDURE reactivate_user(p_user_id IN RAW);

  FUNCTION validate_login(
    p_username IN users.username%TYPE,
    p_password IN VARCHAR2
  ) RETURN RAW;  -- returns the user id if the credentials are valid

END pkg_security;
/

CREATE OR REPLACE PACKAGE BODY pkg_security AS

  -- Private: not in the spec, nobody outside calls it directly.
  -- STANDARD_HASH is a SQL function, not PL/SQL: it must be called via SELECT.
  FUNCTION hash_password(p_password IN VARCHAR2) RETURN VARCHAR2 IS
    v_hash VARCHAR2(200);
  BEGIN
    SELECT STANDARD_HASH(p_password, 'SHA256') INTO v_hash FROM dual;
    RETURN v_hash;
  END hash_password;

  FUNCTION create_role(
    p_name        IN roles.name%TYPE,
    p_description IN roles.description%TYPE
  ) RETURN RAW IS
    v_id RAW(16);
  BEGIN
    INSERT INTO roles(name, description)
    VALUES (p_name, p_description)
    RETURNING id INTO v_id;
    COMMIT;
    RETURN v_id;
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20001, 'Role "' || p_name || '" already exists.');
  END create_role;

  FUNCTION create_user(
    p_ci               IN users.ci%TYPE,
    p_names            IN users.names%TYPE,
    p_maternal_surname IN users.maternal_surname%TYPE,
    p_paternal_surname IN users.paternal_surname%TYPE,
    p_username         IN users.username%TYPE,
    p_email            IN users.email%TYPE,
    p_password         IN VARCHAR2,
    p_role_name        IN roles.name%TYPE
  ) RETURN RAW IS
    v_user_id RAW(16);
    v_hash    VARCHAR2(200);
  BEGIN
    v_hash := hash_password(p_password);

    INSERT INTO users(ci, names, maternal_surname, paternal_surname,
                       username, email, password_hash)
    VALUES (p_ci, p_names, p_maternal_surname, p_paternal_surname,
            p_username, p_email, v_hash)
    RETURNING id INTO v_user_id;

    -- assign_role does its own commit/rollback; if it fails, we also roll
    -- back the user creation so we never leave a user without a role.
    assign_role(v_user_id, p_role_name);

    RETURN v_user_id;
  EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20001, 'User "' || p_username || '" already exists.');
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END create_user;

  PROCEDURE assign_role(
    p_user_id   IN RAW,
    p_role_name IN roles.name%TYPE
  ) IS
    v_role_id RAW(16);
  BEGIN
    SELECT id INTO v_role_id FROM roles WHERE name = p_role_name;

    INSERT INTO user_roles(user_id, role_id) VALUES (p_user_id, v_role_id);
    COMMIT;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20002, 'Role "' || p_role_name || '" does not exist.');
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;  -- the user already had that role assigned, not a serious error
  END assign_role;

  PROCEDURE update_user(
    p_user_id          IN RAW,
    p_names            IN users.names%TYPE,
    p_maternal_surname IN users.maternal_surname%TYPE,
    p_paternal_surname IN users.paternal_surname%TYPE,
    p_email            IN users.email%TYPE,
    p_phone            IN users.phone%TYPE,
    p_role_name        IN roles.name%TYPE
  ) IS
    v_role_id RAW(16);
  BEGIN
    SELECT id INTO v_role_id FROM roles WHERE name = p_role_name;

    UPDATE users
       SET names = p_names,
           maternal_surname = p_maternal_surname,
           paternal_surname = p_paternal_surname,
           email = p_email,
           phone = p_phone
     WHERE id = p_user_id;

    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20004, 'The given user does not exist.');
    END IF;

    -- Replace whatever role(s) the user had with the new one.
    DELETE FROM user_roles WHERE user_id = p_user_id;
    INSERT INTO user_roles(user_id, role_id) VALUES (p_user_id, v_role_id);

    COMMIT;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20002, 'Role "' || p_role_name || '" does not exist.');
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END update_user;

  PROCEDURE deactivate_user(p_user_id IN RAW) IS
  BEGIN
    UPDATE users SET status = 0 WHERE id = p_user_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20004, 'The given user does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END deactivate_user;

  PROCEDURE reactivate_user(p_user_id IN RAW) IS
  BEGIN
    UPDATE users SET status = 1 WHERE id = p_user_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20004, 'The given user does not exist.');
    END IF;
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE;
  END reactivate_user;

  FUNCTION validate_login(
    p_username IN users.username%TYPE,
    p_password IN VARCHAR2
  ) RETURN RAW IS
    v_id     RAW(16);
    v_hash   VARCHAR2(200);
    v_status NUMBER(1);
  BEGIN
    SELECT id, password_hash, status INTO v_id, v_hash, v_status
    FROM users WHERE username = p_username;

    IF v_status = 0 OR v_hash != hash_password(p_password) THEN
      RAISE_APPLICATION_ERROR(-20003, 'Invalid username or password.');
    END IF;

    RETURN v_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20003, 'Invalid username or password.');
  END validate_login;

END pkg_security;
/
