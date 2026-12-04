import { Module } from '@nestjs/common';
import { BillingController } from './billing.controller';
import { BillingService } from './billing.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';

@Module({
  controllers: [BillingController],
  providers: [BillingService, JwtAuthGuard, RolesGuard],
  exports: [BillingService],
})
export class BillingModule {}
