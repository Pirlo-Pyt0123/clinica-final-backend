# clinica-final-backend

API REST (NestJS) para ClinicaFinalBD. No usa ORM: todo pasa por paquetes
PL/SQL en Oracle (`sql/`) a través de una capa de funciones/procedimientos
"adaptadoras" (`sql/10_api_adapters.sql`) pensada para que `node-oracledb`
pueda invocarlos sin lidiar con tipos RAW ni tipos PL/SQL-only.

Repo hermano del frontend: [clinica-final-web](https://github.com/Pirlo-Pyt0123/clinica-final-web).

## Requisitos

- Node 20+, pnpm
- Docker (para Oracle XE)

## 1. Levantar Oracle

```bash
docker run -d --name oracle-xe21c \
  -p 1521:1521 \
  -e ORACLE_PASSWORD=TuPasswordSys \
  gvenzl/oracle-xe:21-full
```

Esperá a que el contenedor esté `healthy` (`docker logs -f oracle-xe21c` hasta
ver "DATABASE IS READY TO USE!"), y después corré todo `sql/` en orden contra
la PDB `XEPDB1`:

```bash
for f in sql/00_create_schema_user.sql sql/01_schema.sql sql/02_pkg_security.sql \
         sql/03_pkg_patients.sql sql/04_pkg_appointments.sql sql/05_pkg_odontogram.sql \
         sql/06_pkg_pharmacy.sql sql/07_pkg_billing.sql sql/08_pkg_reports.sql; do
  docker cp "$f" oracle-xe21c:/tmp/
done

# 00 corre como SYSTEM (crea el usuario clinicafinalbd)
docker exec -i oracle-xe21c sqlplus -S system/TuPasswordSys@//localhost:1521/XEPDB1 @/tmp/00_create_schema_user.sql

# el resto corre como el usuario de la app
docker exec -i oracle-xe21c sqlplus -S clinicafinalbd/ClinicaFinal2026@//localhost:1521/XEPDB1 <<'EOF'
@/tmp/01_schema.sql
@/tmp/02_pkg_security.sql
@/tmp/03_pkg_patients.sql
@/tmp/04_pkg_appointments.sql
@/tmp/05_pkg_odontogram.sql
@/tmp/06_pkg_pharmacy.sql
@/tmp/07_pkg_billing.sql
@/tmp/08_pkg_reports.sql
EOF
```

Luego cargá la capa de API y el seed de datos de prueba:

```bash
docker cp sql/10_api_adapters.sql oracle-xe21c:/tmp/
docker cp sql/11_seed_teeth.sql oracle-xe21c:/tmp/
docker cp sql/09_test_run.sql oracle-xe21c:/tmp/
docker exec -i oracle-xe21c sqlplus -S clinicafinalbd/ClinicaFinal2026@//localhost:1521/XEPDB1 <<'EOF'
SET SERVEROUTPUT ON
@/tmp/09_test_run.sql
@/tmp/10_api_adapters.sql
@/tmp/11_seed_teeth.sql
EOF
```

`09_test_run.sql` crea el usuario de prueba `ana.mendez` / `Secret123` y un
paciente de ejemplo con historia clínica abierta.

## 2. Levantar el backend

```bash
pnpm install
pnpm approve-builds oracledb   # solo la primera vez
pnpm run start:dev
```

Queda escuchando en `http://localhost:3001/api`. Variables de entorno
opcionales (todas tienen default apuntando al setup de arriba):

```
ORACLE_USER=clinicafinalbd
ORACLE_PASSWORD=ClinicaFinal2026
ORACLE_CONNECT_STRING=localhost:1521/XEPDB1
JWT_SECRET=clinicafinalbd-dev-secret
PORT=3001
```

## Estructura

- `sql/` — schema completo + 7 paquetes PL/SQL (`PKG_SECURITY`,
  `PKG_PATIENTS`, `PKG_APPOINTMENTS`, `PKG_ODONTOGRAM`, `PKG_PHARMACY`,
  `PKG_BILLING`, `PKG_REPORTS`) + capa de adaptadores para Node.
- `src/` — módulos NestJS, uno por recurso (`auth`, `pharmacy`, `clinical`,
  `odontogram`, `appointments`), todos detrás de `JwtAuthGuard`.
- `docs/explicacion.md` — documento de defensa del proyecto (en español,
  pensado para la sustentación del examen de Base de Datos II).
- `docs/como_correr_app.md` — guía rápida para levantar todo (back + front).
