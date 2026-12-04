-- ClinicaFinalBD - SIS306 Database II
-- Data structure. Adapted from the real DentArt project (dentart-backend),
-- translating types from Postgres/TypeORM to Oracle, and adding the new
-- tables required by the case study that DentArt does not have: pharmacy
-- inventory, prescriptions and certificates.
-- Run connected as clinicafinalbd.

-- ===========================================================
-- PHASE: Security (roles and users)
-- ===========================================================
CREATE TABLE roles (
  id          RAW(16)      DEFAULT SYS_GUID() PRIMARY KEY,
  name        VARCHAR2(30) NOT NULL UNIQUE,
  description VARCHAR2(200) NOT NULL,
  created_at  TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE users (
  id               RAW(16)       DEFAULT SYS_GUID() PRIMARY KEY,
  ci               VARCHAR2(8),
  names            VARCHAR2(50)  NOT NULL,
  maternal_surname VARCHAR2(50)  NOT NULL,
  paternal_surname VARCHAR2(50)  NOT NULL,
  username         VARCHAR2(200) NOT NULL UNIQUE,
  email            VARCHAR2(200),
  password_hash    VARCHAR2(200) NOT NULL,
  status           NUMBER(1) DEFAULT 1 NOT NULL CHECK (status IN (0,1)),
  birth_date       DATE,
  phone            VARCHAR2(15),
  created_at       TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE user_roles (
  id         RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  user_id    RAW(16) NOT NULL REFERENCES users(id),
  role_id    RAW(16) NOT NULL REFERENCES roles(id),
  created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  CONSTRAINT uq_user_role UNIQUE (user_id, role_id)
);

-- ===========================================================
-- PHASE: Patients and clinical records
-- ===========================================================
CREATE TABLE patients (
  id                 RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  user_id            RAW(16) NOT NULL REFERENCES users(id),
  birth_date         DATE,
  sex                CHAR(1) NOT NULL CHECK (sex IN ('M','F')),
  address            VARCHAR2(255),
  responsible_family VARCHAR2(120),
  created_at         TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE odontograms (
  id         RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  patient_id RAW(16) NOT NULL UNIQUE REFERENCES patients(id),
  created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE teeth (
  id   RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  code VARCHAR2(5) NOT NULL UNIQUE,   -- '11','12',... FDI numbering
  name VARCHAR2(60)
);

CREATE TABLE odontogram_teeth (
  id             RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  odontogram_id  RAW(16) NOT NULL REFERENCES odontograms(id),
  tooth_id       RAW(16) NOT NULL REFERENCES teeth(id),
  area_selected  VARCHAR2(100),      -- e.g. '1,3,5' (affected surfaces/areas)
  observation    VARCHAR2(255),
  created_at     TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE clinic_histories (
  id             RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  history_number NUMBER(10),
  patient_id     RAW(16) NOT NULL UNIQUE REFERENCES patients(id),
  created_at     TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE treatment_records (
  id                RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  clinic_history_id RAW(16) NOT NULL REFERENCES clinic_histories(id),
  created_at        TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

-- ===========================================================
-- PHASE: Appointments
-- ===========================================================
CREATE TABLE appointments (
  id                  RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  treatment_record_id RAW(16) NOT NULL REFERENCES treatment_records(id),
  doctor_id           RAW(16) NOT NULL REFERENCES users(id),
  appt_date           DATE NOT NULL,
  start_time          TIMESTAMP NOT NULL,
  end_time            TIMESTAMP NOT NULL,
  status              VARCHAR2(12) DEFAULT 'confirmed' NOT NULL
                       CHECK (status IN ('pending','process','confirmed','attended','unattended','canceled')),
  observation         VARCHAR2(500),
  created_at          TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
  CONSTRAINT ck_appt_times CHECK (end_time > start_time)
);

CREATE INDEX ix_appt_doctor_date ON appointments(doctor_id, appt_date);

-- ===========================================================
-- PHASE: Procedures and billing
-- ===========================================================
CREATE TABLE categories (
  id   RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  name VARCHAR2(60) NOT NULL UNIQUE
);

CREATE TABLE procedures (
  id             RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  category_id    RAW(16) NOT NULL REFERENCES categories(id),
  name           VARCHAR2(60) NOT NULL,
  description    VARCHAR2(500),
  price          NUMBER(10,2) NOT NULL CHECK (price >= 0),
  currency       VARCHAR2(15) DEFAULT 'BOB' NOT NULL,
  billing_type   VARCHAR2(15) DEFAULT 'UNIT' NOT NULL
                  CHECK (billing_type IN ('UNIT','SESSION','PIECE','TREATMENT')),
  status         NUMBER(1) DEFAULT 1 NOT NULL CHECK (status IN (0,1))
);

CREATE TABLE appointment_procedures (
  id                   RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  appointment_id       RAW(16) REFERENCES appointments(id),
  treatment_record_id  RAW(16) NOT NULL REFERENCES treatment_records(id),
  procedure_id         RAW(16) NOT NULL REFERENCES procedures(id),
  discount             NUMBER(10,2) DEFAULT 0,
  completed            NUMBER(1) DEFAULT 0 CHECK (completed IN (0,1)),
  price_original       NUMBER(10,2) NOT NULL CHECK (price_original >= 0),
  price_base           NUMBER(10,2) NOT NULL CHECK (price_base >= 0),
  observation          VARCHAR2(500),
  created_at           TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE payment_methods (
  id     RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  name   VARCHAR2(20) NOT NULL UNIQUE,
  status NUMBER(1) DEFAULT 1 NOT NULL CHECK (status IN (0,1))
);

CREATE TABLE payments (
  id                   RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  treatment_record_id  RAW(16) NOT NULL REFERENCES treatment_records(id),
  payment_method_id    RAW(16) NOT NULL REFERENCES payment_methods(id),
  amount               NUMBER(12,2) NOT NULL CHECK (amount > 0),
  payment_type         VARCHAR2(10) DEFAULT 'partial' NOT NULL
                        CHECK (payment_type IN ('advance','partial','final')),
  status               VARCHAR2(10) DEFAULT 'valid' NOT NULL CHECK (status IN ('valid','voided')),
  voided_reason        VARCHAR2(255),
  paid_at              TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE INDEX ix_payments_record ON payments(treatment_record_id);
CREATE INDEX ix_payments_date   ON payments(paid_at);

-- ===========================================================
-- PHASE: Pharmacy inventory -- new, does not exist in DentArt
-- ===========================================================
CREATE TABLE pharmacy_products (
  id            RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  name          VARCHAR2(80) NOT NULL,
  lab           VARCHAR2(80),
  unit_measure  VARCHAR2(20) DEFAULT 'unit' NOT NULL,
  current_stock NUMBER(10) DEFAULT 0 NOT NULL CHECK (current_stock >= 0),
  minimum_stock NUMBER(10) DEFAULT 0 NOT NULL CHECK (minimum_stock >= 0),
  price         NUMBER(10,2) NOT NULL CHECK (price >= 0),
  status        NUMBER(1) DEFAULT 1 NOT NULL CHECK (status IN (0,1))
);

CREATE TABLE pharmacy_movements (
  id           RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  product_id   RAW(16) NOT NULL REFERENCES pharmacy_products(id),
  movement_type VARCHAR2(10) NOT NULL CHECK (movement_type IN ('IN','OUT')),
  quantity     NUMBER(10) NOT NULL CHECK (quantity > 0),
  reason       VARCHAR2(255) NOT NULL,
  user_id      RAW(16) NOT NULL REFERENCES users(id),
  movement_date TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE INDEX ix_movements_product ON pharmacy_movements(product_id, movement_date);

-- ===========================================================
-- PHASE: Prescriptions and certificates -- new, does not exist in DentArt
-- ===========================================================
CREATE TABLE prescriptions (
  id                   RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  treatment_record_id  RAW(16) NOT NULL REFERENCES treatment_records(id),
  doctor_id            RAW(16) NOT NULL REFERENCES users(id),
  status               VARCHAR2(10) DEFAULT 'ISSUED' NOT NULL CHECK (status IN ('ISSUED','VOIDED')),
  issued_at            TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);

CREATE TABLE prescription_items (
  id              RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  prescription_id RAW(16) NOT NULL REFERENCES prescriptions(id),
  product_id      RAW(16) NOT NULL REFERENCES pharmacy_products(id),
  quantity        NUMBER(10) NOT NULL CHECK (quantity > 0),
  instructions    VARCHAR2(255) NOT NULL
);

CREATE TABLE certificates (
  id                   RAW(16) DEFAULT SYS_GUID() PRIMARY KEY,
  treatment_record_id  RAW(16) NOT NULL REFERENCES treatment_records(id),
  doctor_id            RAW(16) NOT NULL REFERENCES users(id),
  certificate_type     VARCHAR2(50) NOT NULL,
  content              VARCHAR2(2000) NOT NULL,
  status               VARCHAR2(10) DEFAULT 'ISSUED' NOT NULL CHECK (status IN ('ISSUED','VOIDED')),
  issued_at            TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);
