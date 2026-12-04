import { Body, Controller, Get, Param, Post, Query, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { OdontogramService } from './odontogram.service';
import { RegisterToothDto } from './dto/register-tooth.dto';
import { RegisterFindingDto } from './dto/register-finding.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller()
export class OdontogramController {
  constructor(private readonly odontogramService: OdontogramService) {}

  @Get('teeth')
  listTeeth() {
    return this.odontogramService.listTeeth();
  }

  @Roles('admin', 'doctor')
  @Post('teeth')
  registerTooth(@Body() dto: RegisterToothDto) {
    return this.odontogramService.registerTooth(dto);
  }

  @Get('patients/:id/odontogram')
  getOdontogram(@Param('id') id: string) {
    return this.odontogramService.getOdontogram(id);
  }

  @Get('patients/:id/odontogram/history')
  getOdontogramHistory(
    @Param('id') id: string,
    @Query('page') page?: string,
    @Query('pageSize') pageSize?: string,
  ) {
    return this.odontogramService.getOdontogramHistory(id, Number(page) || 1, Number(pageSize) || 5);
  }

  @Roles('admin', 'doctor')
  @Post('patients/:id/odontogram/findings')
  registerFinding(@Param('id') id: string, @Body() dto: RegisterFindingDto) {
    return this.odontogramService.registerFinding(id, dto);
  }
}
