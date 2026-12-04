-- ClinicaFinalBD - SIS306 Base de Datos II
-- Crea el usuario/esquema del proyecto y le da los privilegios minimos necesarios.
-- Ejecutar conectado como SYSTEM (o SYS).

CREATE USER clinicafinalbd IDENTIFIED BY "ClinicaFinal2026"
  DEFAULT TABLESPACE users
  QUOTA UNLIMITED ON users;

GRANT CONNECT, RESOURCE TO clinicafinalbd;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE PROCEDURE,
      CREATE TRIGGER, CREATE VIEW, CREATE TYPE TO clinicafinalbd;

-- Roles de aplicacion (seguridad a nivel de base de datos, no solo de tabla).
-- Se usan despues en PKG_SEGURIDAD para dar/quitar privilegios reales a los
-- usuarios de la clinica, ademas del control que la propia app hace con la
-- tabla ROLES.
CREATE ROLE clinica_admin;
CREATE ROLE clinica_recepcion;
CREATE ROLE clinica_medico;

GRANT clinica_admin, clinica_recepcion, clinica_medico TO clinicafinalbd WITH ADMIN OPTION;
