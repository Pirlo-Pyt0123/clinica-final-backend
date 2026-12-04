# ClinicaFinalBD — Proyecto Final SIS306 (Oracle Database)

Implementación en PL/SQL de los procesos de negocio de la Clínica Dental (caso de
estudio), adaptando las entidades reales del proyecto **DentArt** (sistema propio
de gestión de clínica dental) y agregando lo que el caso pide y DentArt no tenía
(farmacia, recetas, certificados). Todo el código (tablas, columnas, paquetes,
procedimientos, comentarios) está en inglés, siguiendo la misma convención que ya
usa DentArt.

## 1) Reglas de diseño que aplicamos

- Un **paquete PL/SQL por proceso de negocio**, nunca lógica suelta en scripts.
- Cada paquete expone solo lo necesario en su `PACKAGE` (especificación); toda
  función auxiliar interna va en el `PACKAGE BODY` y no es visible desde afuera.
- Cada paquete tiene su **propio rango de códigos de error** (`RAISE_APPLICATION_ERROR`
  entre -20001 y -20699, un rango de 100 por paquete) para poder identificar de
  dónde viene cualquier excepción.
- Toda operación que escribe datos hace **COMMIT al terminar con éxito** y
  **ROLLBACK si algo falla**, nunca deja una transacción a medio camino.
- Los identificadores son `RAW(16)` generados con `SYS_GUID()` (equivalente al
  `uuid` que ya usa DentArt en Postgres).
- Un paquete puede llamar a otro paquete (ej. billing llama a pharmacy), pero
  nunca accede directo a las tablas internas de otro módulo si existe una función
  pública que ya hace esa validación.

## 2) Escenario funcional de cada módulo

| Paquete            | Qué hace |
|---------------------|----------|
| `PKG_SECURITY`      | Alta de roles y usuarios, asignación de rol, validación de acceso (login), baja de usuario. |
| `PKG_PATIENTS`      | Registro de pacientes (reutiliza `PKG_SECURITY` para crearlos como usuario) y apertura de su expediente clínico (historia + odontograma). |
| `PKG_APPOINTMENTS`  | Agendar citas validando que el doctor no tenga cruce de horario, cambiar estado, cancelar, consultar la agenda de un doctor. |
| `PKG_ODONTOGRAM`    | Registrar piezas dentales y hallazgos clínicos por diente sobre el odontograma de un paciente. |
| `PKG_PHARMACY`      | Inventario: registrar producto, entradas y salidas de stock (con bloqueo de fila), alerta de stock bajo. |
| `PKG_BILLING`       | Registrar/anular pagos de tratamientos, emitir recetas (descuenta stock de farmacia automáticamente) y certificados médicos. |
| `PKG_REPORTS`       | Reportes financieros: ingresos por día, egresos de farmacia, balance del periodo, total facturado por doctor. |

La "personalización de identidad visual" del caso de estudio es un tema de interfaz
de usuario (front), no de base de datos, así que no se modela como paquete: queda
fuera del alcance de esta capa.

## 3) Preparación de la estructura de datos

Tablas traducidas desde las entidades reales de DentArt
(`dentart-backend/src/resources/*/entities`): `roles`, `users`, `user_roles`,
`patients`, `odontograms`, `teeth`, `odontogram_teeth`, `clinic_histories`,
`treatment_records`, `appointments`, `categories`, `procedures`,
`appointment_procedures`, `payment_methods`, `payments`.

Tablas **nuevas que DentArt no tenía** y el caso de estudio exige:
`pharmacy_products`, `pharmacy_movements`, `prescriptions`, `prescription_items`,
`certificates`.

Índices creados pensando en las consultas más frecuentes:
- `ix_appt_doctor_date (doctor_id, appt_date)`: para buscar la agenda de un doctor por día (lo usa `PKG_APPOINTMENTS.doctor_schedule`).
- `ix_payments_record` y `ix_payments_date`: para calcular el total pagado de un tratamiento y los reportes por fecha.
- `ix_movements_product (product_id, movement_date)`: para el historial de movimientos de un producto de farmacia.

Ver `sql/01_schema.sql` para el DDL completo con sus `CHECK` constraints
(estados válidos, montos no negativos, stock no negativo, etc.).

## 4) Diseño del módulo principal

Cada módulo sigue el mismo patrón: `PACKAGE` (contrato público) + `PACKAGE BODY`
(implementación, con helpers privados cuando aplica). El módulo más representativo
es `PKG_BILLING.issue_prescription`, porque conecta tres capas: inserta la receta,
inserta cada item, y por cada item llama a `PKG_PHARMACY.register_stock_out` para
descontar el stock real — todo dentro de la misma transacción lógica (si un
producto no tiene stock suficiente, no se emite nada, ni la receta ni los
descuentos ya hechos).

## 5) Explicación de la arquitectura y de cada componente

- **Capa de seguridad** (`PKG_SECURITY`): base de todo, los demás módulos
  identifican a las personas (doctor, paciente, recepcionista) por su `user_id`.
- **Capa clínica** (`PKG_PATIENTS`, `PKG_APPOINTMENTS`, `PKG_ODONTOGRAM`): procesos
  alrededor del paciente y su atención.
- **Capa de inventario** (`PKG_PHARMACY`): independiente, no sabe nada de citas
  ni de pacientes, solo administra stock.
- **Capa financiera** (`PKG_BILLING`, `PKG_REPORTS`): se apoya en la capa
  clínica (qué tratamiento se cobra) y en farmacia (qué se descuenta al emitir
  una receta), y expone reportes de solo lectura.

Además de los paquetes, hay un **trigger** (`trg_pharmacy_stock_not_negative`)
como red de seguridad a nivel de tabla: aunque alguien actualice `current_stock`
sin pasar por `PKG_PHARMACY`, la base nunca permite que quede negativo.

## 6) Ejecución práctica del módulo

`sql/09_test_run.sql` compila y ejecuta los 7 paquetes en orden, con datos
reales de prueba: crea roles y un usuario doctor, registra un paciente (abre su
expediente), agenda una cita y prueba que rechace un cruce de horario, registra
hallazgos en el odontograma, mueve stock de farmacia y prueba que rechace una
salida sin stock, cobra un tratamiento, emite una receta (y verifica que el stock
bajó lo correcto) y un certificado, y finalmente calcula el balance financiero del
periodo. Se corrió contra un Oracle XE 21 real (Docker) y terminó sin errores.

## 7) Integración de buenas prácticas profesionales

**a. Modularidad:** 7 paquetes independientes, cada uno con su contrato público
(`PACKAGE`) separado de su implementación (`PACKAGE BODY`). `PKG_PATIENTS` y
`PKG_BILLING` **reutilizan** a `PKG_SECURITY` y `PKG_PHARMACY` respectivamente
en vez de repetir su lógica.

**b. Control de errores:** cada paquete define sus propias excepciones con
`PRAGMA EXCEPTION_INIT` (ej. `ex_schedule_conflict`, `ex_insufficient_stock`,
`ex_duplicate_user`), captura `NO_DATA_FOUND` / `DUP_VAL_ON_INDEX` donde
corresponde, y hace `ROLLBACK` explícito en el bloque `EXCEPTION WHEN OTHERS`
antes de relanzar el error con `RAISE`, para no dejar cambios a medias.

## 8) Administración y comprobación

Después de compilar cada paquete, se revisó con:

```sql
SHOW ERRORS PACKAGE BODY pkg_pharmacy;
```

y también se puede verificar el estado de todos los objetos del esquema con:

```sql
SELECT object_name, object_type, status
FROM user_objects
WHERE status != 'VALID';
```

(debe devolver 0 filas si todo compiló bien).

## 9) Ejercicios integradores de aprendizaje

Ejemplos que se pueden mostrar en vivo durante la defensa:
- Intentar agendar dos citas del mismo doctor en el mismo horario → debe fallar con `ORA-20201`.
- Intentar sacar más stock del que hay en farmacia → debe fallar con `ORA-20401`.
- Emitir una receta con un producto sin stock suficiente → ni la receta ni los items se guardan (transacción completa revertida).
- Anular un pago y verificar que `PKG_BILLING.total_paid` ya no lo cuenta.

## 10) Resultado esperado de la unidad integradora

Un esquema Oracle (`CLINICAFINALBD`) funcionando con 7 módulos PL/SQL
independientes que cubren: seguridad/roles, pacientes/expedientes, citas,
odontograma, farmacia, facturación (incluye recetas y certificados) y reportes
financieros — todos con control de errores, transacciones atómicas y
reutilización entre módulos, verificado corriendo contra una instancia Oracle
real.

## 11) Conclusión

Separar el sistema en paquetes por proceso de negocio (en vez de un solo script
gigante) permitió construir, probar y corregir cada módulo de forma aislada —
por ejemplo, el error de `STANDARD_HASH` en `PKG_SECURITY` se corrigió sin tocar
ningún otro paquete. La reutilización entre módulos (pharmacy llamada desde
billing) muestra en código real qué significa "modularidad": no repetir
lógica de negocio, sino exponerla una vez y consumirla donde se necesite.

---

## Cómo correrlo (para la defensa)

```bash
# el contenedor Oracle XE ya existe localmente, se llama oracle-xe21c
docker start oracle-xe21c

# conectarse a la base del proyecto
docker exec -it oracle-xe21c sqlplus clinicafinalbd/ClinicaFinal2026@//localhost:1521/XEPDB1

# dentro de sqlplus, para correr toda la demo con salida:
SET SERVEROUTPUT ON SIZE UNLIMITED
@sql/09_test_run.sql
```

También podés conectarte desde DBeaver con la conexión "ClinicaFinalBD"
(usuario `clinicafinalbd`, contraseña `ClinicaFinal2026`).

Usuario SYSTEM del contenedor: `system` / `ClinicaFinal2026` (se reseteó porque
la contraseña original no se conocía).
