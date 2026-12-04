import { Module } from '@nestjs/common';
import { PharmacyController } from './pharmacy.controller';
import { PharmacyService } from './pharmacy.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';

@Module({
  controllers: [PharmacyController],
  providers: [PharmacyService, JwtAuthGuard],
  exports: [PharmacyService],
})
export class PharmacyModule {}
