import { Module } from '@nestjs/common';
import { ClinicalController } from './clinical.controller';
import { ClinicalService } from './clinical.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';

@Module({
  controllers: [ClinicalController],
  providers: [ClinicalService, JwtAuthGuard],
})
export class ClinicalModule {}
