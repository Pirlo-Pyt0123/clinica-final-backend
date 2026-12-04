import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { ReportsService } from './reports.service';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles('admin')
@Controller('reports')
export class ReportsController {
  constructor(private readonly reportsService: ReportsService) {}

  @Get('income-by-day')
  incomeByDay(@Query('start') start: string, @Query('end') end: string) {
    return this.reportsService.incomeByDay(start, end);
  }

  @Get('pharmacy-expenses')
  pharmacyExpenses(@Query('start') start: string, @Query('end') end: string) {
    return this.reportsService.pharmacyExpenses(start, end);
  }

  @Get('period-balance')
  periodBalance(@Query('start') start: string, @Query('end') end: string) {
    return this.reportsService.periodBalance(start, end);
  }

  @Get('doctor-billing')
  totalBilledByDoctor(
    @Query('doctorId') doctorId: string,
    @Query('start') start: string,
    @Query('end') end: string,
  ) {
    return this.reportsService.totalBilledByDoctor(doctorId, start, end);
  }
}
