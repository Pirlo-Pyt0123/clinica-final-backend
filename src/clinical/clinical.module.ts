import { Module } from '@nestjs/common';
import { ClinicalController } from './clinical.controller';
import { ClinicalService } from './clinical.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';

@Module({
  controllers: [ClinicalController],
  providers: [ClinicalService, JwtAuthGuard, RolesGuard],
})
export class ClinicalModule {}
