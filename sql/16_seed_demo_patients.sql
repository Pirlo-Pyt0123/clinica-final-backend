-- Demo patients so the UI doesn't look empty right after a fresh deploy.
-- Not every field is filled in (just enough to look real); safe to re-run,
-- skips any CI that already exists. register_patient already opens the
-- clinical record internally, so there's nothing else to do after it.

DECLARE
  PROCEDURE add_patient(
    p_ci       IN VARCHAR2,
    p_names    IN VARCHAR2,
    p_maternal IN VARCHAR2,
    p_paternal IN VARCHAR2,
    p_birth    IN VARCHAR2,
    p_sex      IN VARCHAR2,
    p_address  IN VARCHAR2,
    p_phone    IN VARCHAR2
  ) IS
    v_dummy      RAW(16);
    v_patient_id RAW(16);
    v_username   VARCHAR2(60);
  BEGIN
    SELECT id INTO v_dummy FROM users WHERE ci = p_ci;
    DBMS_OUTPUT.PUT_LINE('Paciente CI ' || p_ci || ' ya existe, omitiendo.');
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_username := 'pac_' || p_ci;
      v_patient_id := pkg_patients.register_patient(
        p_ci, p_names, p_maternal, p_paternal,
        v_username, 'Patient123',
        TO_DATE(p_birth, 'YYYY-MM-DD'), p_sex, p_address, p_phone
      );
      DBMS_OUTPUT.PUT_LINE('Paciente creado: ' || p_names || ' ' || p_paternal);
  END;
BEGIN
  add_patient('5010001', 'Maria',    'Flores', 'Condori',  '1990-03-14', 'F', 'Zona Sopocachi, calle 15', '71234501');
  add_patient('5010002', 'Jose',     'Rojas',  'Mamani',   '1985-07-22', 'M', 'Zona Miraflores',          '71234502');
  add_patient('5010003', 'Rosa',     'Apaza',  'Quispe',   '2001-11-02', 'F', NULL,                       '71234503');
  add_patient('5010004', 'Carlos',   'Vargas', 'Choque',   '1978-01-30', 'M', 'Zona San Pedro',           NULL);
  add_patient('5010005', 'Daniela',  'Lopez',  'Gutierrez','1995-05-18', 'F', 'Zona Achumani',            '71234505');
  add_patient('5010006', 'Miguel',   'Ticona', 'Huanca',   '1988-09-09', 'M', NULL,                       '71234506');
  add_patient('5010007', 'Valeria',  'Poma',   'Siles',    '2010-12-25', 'F', 'Zona Villa Fatima',        '71234507');
  add_patient('5010008', 'Fernando', 'Cruz',   'Alvarez',  '1970-04-11', 'M', 'Zona Obrajes',             '71234508');
  add_patient('5010009', 'Camila',   'Yujra',  'Nina',     '1999-02-28', 'F', NULL,                       '71234509');
  add_patient('5010010', 'Ricardo',  'Mendoza','Soliz',    '1965-08-06', 'M', 'Zona Calacoto',            '71234510');
  add_patient('5010011', 'Andrea',   'Colque', 'Vila',     '1993-06-17', 'F', 'Zona Alto Obrajes',        NULL);
  add_patient('5010012', 'Gabriel',  'Fernandez','Paredes','2005-10-04', 'M', NULL,                       '71234512');
  add_patient('5010013', 'Lucia',    'Baptista','Herrera', '1982-03-23', 'F', 'Zona Sopocachi',           '71234513');
  add_patient('5010014', 'Diego',    'Escobar','Zabala',   '1991-07-07', 'M', 'Zona Cota Cota',           '71234514');
  add_patient('5010015', 'Paola',    'Guzman', 'Rivera',   '2000-01-15', 'F', 'Zona Seguencoma',          '71234515');
END;
/
