import { Module } from '@nestjs/common';
import { OdontogramController } from './odontogram.controller';
import { OdontogramService } from './odontogram.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';

@Module({
  controllers: [OdontogramController],
  providers: [OdontogramService, JwtAuthGuard, RolesGuard],
})
export class OdontogramModule {}
