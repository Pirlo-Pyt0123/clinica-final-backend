import { Module } from '@nestjs/common';
import { OracleModule } from './oracle/oracle.module';
import { TokenModule } from './common/token.module';
import { AuthModule } from './auth/auth.module';
import { PharmacyModule } from './pharmacy/pharmacy.module';
import { ClinicalModule } from './clinical/clinical.module';
import { OdontogramModule } from './odontogram/odontogram.module';
import { AppointmentsModule } from './appointments/appointments.module';
import { BillingModule } from './billing/billing.module';
import { UsersModule } from './users/users.module';
import { ReportsModule } from './reports/reports.module';

@Module({
  imports: [
    OracleModule,
    TokenModule,
    AuthModule,
    PharmacyModule,
    ClinicalModule,
    OdontogramModule,
    AppointmentsModule,
    BillingModule,
    UsersModule,
    ReportsModule,
  ],
})
export class AppModule {}
