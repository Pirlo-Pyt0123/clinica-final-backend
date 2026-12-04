import { Module } from '@nestjs/common';
import { AppointmentsController } from './appointments.controller';
import { AppointmentsService } from './appointments.service';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';

@Module({
  controllers: [AppointmentsController],
  providers: [AppointmentsService, JwtAuthGuard],
})
export class AppointmentsModule {}
