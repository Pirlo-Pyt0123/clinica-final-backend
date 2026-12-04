# Cómo levantar la app completa (back + front)

1. Oracle ya tiene que estar corriendo:
   ```bash
   docker start oracle-xe21c
   ```

2. Backend (NestJS + node-oracledb), puerto 3001:
   ```bash
   cd ~/ClinicaFinalBD/backend
   pnpm install      # solo la primera vez
   npx nest build
   node dist/main.js
   ```

3. Frontend (Next.js), puerto 3000:
   ```bash
   cd ~/ClinicaFinalBD/frontend
   pnpm install      # solo la primera vez
   npm run dev
   ```

4. Abrir http://localhost:3000 — te manda a /login.

   Usuario de prueba (creado por `sql/09_test_run.sql`): `ana.mendez` / `Secret123`.

## Qué hay en cada pantalla

- **Pacientes**: lista real de pacientes con su `treatment_record_id` (lo necesitás para las otras pantallas).
- **Citas**: agenda citas validando cruce de horario (`PKG_APPOINTMENTS`).
- **Odontograma**: registra hallazgos por diente para un paciente (`PKG_ODONTOGRAM`).
- **Farmacia**: inventario — alta de producto, entrada/salida de stock con alerta de stock bajo (`PKG_PHARMACY`).
- **Recetas**: emitir una receta descuenta el stock de farmacia automáticamente (`PKG_BILLING` → `PKG_PHARMACY`, la prueba en vivo de modularidad).
- **Certificados**: emisión y anulación (`PKG_BILLING`).

Todo pasa por los paquetes PL/SQL reales a través de `sql/10_api_adapters.sql`
(funciones puente que traducen tipos para que Node pueda llamarlos).
