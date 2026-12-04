import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { AppointmentsService } from './appointments.service';
import { ScheduleAppointmentDto } from './dto/schedule-appointment.dto';
import { ChangeStatusDto } from './dto/change-status.dto';
import { CancelAppointmentDto } from './dto/cancel-appointment.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('appointments')
export class AppointmentsController {
  constructor(private readonly appointmentsService: AppointmentsService) {}

  @Get()
  list() {
    return this.appointmentsService.list();
  }

  @Get('doctors')
  listDoctors() {
    return this.appointmentsService.listDoctors();
  }

  @Roles('admin', 'front_desk')
  @Post()
  schedule(@Body() dto: ScheduleAppointmentDto) {
    return this.appointmentsService.schedule(dto);
  }

  @Post(':id/status')
  changeStatus(@Param('id') id: string, @Body() dto: ChangeStatusDto) {
    return this.appointmentsService.changeStatus(id, dto);
  }

  @Post(':id/cancel')
  cancel(@Param('id') id: string, @Body() dto: CancelAppointmentDto) {
    return this.appointmentsService.cancel(id, dto);
  }
}
