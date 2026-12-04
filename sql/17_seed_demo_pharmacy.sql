-- Demo pharmacy products with real starting stock, so the Farmacia screen
-- doesn't look empty either. Safe to re-run: skips any product name that
-- already exists.

DECLARE
  v_admin_id RAW(16);

  PROCEDURE add_product(
    p_name    IN VARCHAR2,
    p_lab     IN VARCHAR2,
    p_unit    IN VARCHAR2,
    p_min     IN NUMBER,
    p_price   IN NUMBER,
    p_stock   IN NUMBER
  ) IS
    v_dummy RAW(16);
    v_id    RAW(16);
  BEGIN
    SELECT id INTO v_dummy FROM pharmacy_products WHERE name = p_name;
    DBMS_OUTPUT.PUT_LINE('Producto "' || p_name || '" ya existe, omitiendo.');
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      v_id := pkg_pharmacy.register_product(p_name, p_lab, p_unit, p_min, p_price);
      pkg_pharmacy.register_stock_in(v_id, p_stock, 'Stock inicial de demo', v_admin_id);
      DBMS_OUTPUT.PUT_LINE('Producto creado: ' || p_name);
  END;
BEGIN
  SELECT id INTO v_admin_id FROM users WHERE username = 'carla.admin';

  add_product('Paracetamol 500mg',          'Inti',       'tableta', 20, 0.50,  150);
  add_product('Amoxicilina 500mg',          'Lafar',      'capsula', 15, 1.20,  80);
  add_product('Lidocaina 2% inyectable',    'Septodont',  'ampolla', 10, 8.50,  40);
  add_product('Clorhexidina enjuague bucal','Oral-B',     'frasco',  5,  35.00, 25);
  add_product('Alginato para impresion',    'Zhermack',   'caja',    3,  120.00,10);
  add_product('Anestesia topica en gel',    'Dentsply',   'frasco',  5,  45.00, 15);
  add_product('Guantes de latex',           'Medline',    'caja',    10, 28.00, 50);
  add_product('Algodon dental',             'Generico',   'unidad',  30, 0.10,  200);
  add_product('Resina compuesta A2',        '3M',         'unidad',  5,  85.00, 20);
  add_product('Suero fisiologico',          'B. Braun',   'frasco',  10, 12.00, 30);
  add_product('Diclofenaco 50mg',           'Bago',       'tableta', 10, 0.70,  60);
END;
/
