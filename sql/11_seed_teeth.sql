-- Seeds the 32 permanent + 20 primary (FDI) teeth so the odontogram UI
-- always has every tooth button available. register_tooth is idempotent
-- on duplicate code, so this script is safe to re-run.

DECLARE
  TYPE t_pair IS RECORD(code VARCHAR2(5), name VARCHAR2(60));
  TYPE t_pairs IS TABLE OF t_pair;
  v_teeth t_pairs := t_pairs(
    -- Upper right permanent (11-18)
    t_pair('11', 'Upper right central incisor'), t_pair('12', 'Upper right lateral incisor'),
    t_pair('13', 'Upper right canine'), t_pair('14', 'Upper right first premolar'),
    t_pair('15', 'Upper right second premolar'), t_pair('16', 'Upper right first molar'),
    t_pair('17', 'Upper right second molar'), t_pair('18', 'Upper right third molar'),
    -- Upper left permanent (21-28)
    t_pair('21', 'Upper left central incisor'), t_pair('22', 'Upper left lateral incisor'),
    t_pair('23', 'Upper left canine'), t_pair('24', 'Upper left first premolar'),
    t_pair('25', 'Upper left second premolar'), t_pair('26', 'Upper left first molar'),
    t_pair('27', 'Upper left second molar'), t_pair('28', 'Upper left third molar'),
    -- Lower left permanent (31-38)
    t_pair('31', 'Lower left central incisor'), t_pair('32', 'Lower left lateral incisor'),
    t_pair('33', 'Lower left canine'), t_pair('34', 'Lower left first premolar'),
    t_pair('35', 'Lower left second premolar'), t_pair('36', 'Lower left first molar'),
    t_pair('37', 'Lower left second molar'), t_pair('38', 'Lower left third molar'),
    -- Lower right permanent (41-48)
    t_pair('41', 'Lower right central incisor'), t_pair('42', 'Lower right lateral incisor'),
    t_pair('43', 'Lower right canine'), t_pair('44', 'Lower right first premolar'),
    t_pair('45', 'Lower right second premolar'), t_pair('46', 'Lower right first molar'),
    t_pair('47', 'Lower right second molar'), t_pair('48', 'Lower right third molar'),
    -- Upper right primary (51-55)
    t_pair('51', 'Upper right primary central incisor'), t_pair('52', 'Upper right primary lateral incisor'),
    t_pair('53', 'Upper right primary canine'), t_pair('54', 'Upper right primary first molar'),
    t_pair('55', 'Upper right primary second molar'),
    -- Upper left primary (61-65)
    t_pair('61', 'Upper left primary central incisor'), t_pair('62', 'Upper left primary lateral incisor'),
    t_pair('63', 'Upper left primary canine'), t_pair('64', 'Upper left primary first molar'),
    t_pair('65', 'Upper left primary second molar'),
    -- Lower left primary (71-75)
    t_pair('71', 'Lower left primary central incisor'), t_pair('72', 'Lower left primary lateral incisor'),
    t_pair('73', 'Lower left primary canine'), t_pair('74', 'Lower left primary first molar'),
    t_pair('75', 'Lower left primary second molar'),
    -- Lower right primary (81-85)
    t_pair('81', 'Lower right primary central incisor'), t_pair('82', 'Lower right primary lateral incisor'),
    t_pair('83', 'Lower right primary canine'), t_pair('84', 'Lower right primary first molar'),
    t_pair('85', 'Lower right primary second molar')
  );
  v_raw RAW(16);
BEGIN
  FOR i IN 1 .. v_teeth.COUNT LOOP
    v_raw := pkg_odontogram.register_tooth(v_teeth(i).code, v_teeth(i).name);
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('Seeded ' || v_teeth.COUNT || ' teeth.');
END;
/
