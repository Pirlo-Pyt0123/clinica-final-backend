import { Module } from '@nestjs/common';
import { PharmacyController } from './pharmacy.controller';
import { PharmacyService } from './pharmacy.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';

@Module({
  controllers: [PharmacyController],
  providers: [PharmacyService, JwtAuthGuard, RolesGuard],
  exports: [PharmacyService],
})
export class PharmacyModule {}
