import { Module } from '@nestjs/common';
import { OdontogramController } from './odontogram.controller';
import { OdontogramService } from './odontogram.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';

@Module({
  controllers: [OdontogramController],
  providers: [OdontogramService, JwtAuthGuard],
})
export class OdontogramModule {}
