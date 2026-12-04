-- Starter catalog for the new Facturación de tratamientos screen.
-- Safe to re-run: skips any procedure that already exists by
-- (category, name) since procedures.name has no unique constraint of its own.

DECLARE
  PROCEDURE add_procedure(
    p_category IN VARCHAR2,
    p_name     IN VARCHAR2,
    p_desc     IN VARCHAR2,
    p_price    IN NUMBER,
    p_billing  IN VARCHAR2 DEFAULT 'UNIT'
  ) IS
    v_dummy RAW(16);
    v_id    RAW(16);
  BEGIN
    SELECT p.id INTO v_dummy
    FROM procedures p
    JOIN categories c ON c.id = p.category_id
    WHERE c.name = p_category AND p.name = p_name;
    DBMS_OUTPUT.PUT_LINE('Procedure "' || p_name || '" already exists, skipping.');
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_id := pkg_procedures.register_procedure(p_category, p_name, p_desc, p_price, p_billing);
      DBMS_OUTPUT.PUT_LINE('Procedure "' || p_name || '" created: ' || RAWTOHEX(v_id));
  END;
BEGIN
  add_procedure('Odontología general', 'Consulta / diagnóstico', 'Evaluación inicial del paciente.', 50.00);
  add_procedure('Odontología general', 'Limpieza dental (profilaxis)', 'Eliminación de placa y sarro.', 150.00);
  add_procedure('Odontología general', 'Resina / obturación', 'Restauración de una pieza dental.', 250.00, 'PIECE');
  add_procedure('Odontología general', 'Extracción simple', 'Extracción de una pieza dental.', 300.00, 'PIECE');
  add_procedure('Endodoncia', 'Tratamiento de conducto', 'Endodoncia de una pieza dental.', 800.00, 'PIECE');
  add_procedure('Ortodoncia', 'Control de ortodoncia', 'Sesión de control mensual.', 200.00, 'SESSION');
  add_procedure('Estética dental', 'Blanqueamiento dental', 'Tratamiento de blanqueamiento completo.', 600.00, 'TREATMENT');
  add_procedure('Cirugía oral', 'Extracción de muela del juicio', 'Extracción quirúrgica de tercer molar.', 700.00, 'PIECE');
END;
/
