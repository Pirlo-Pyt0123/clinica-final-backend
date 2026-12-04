import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { OdontogramService } from './odontogram.service';
import { RegisterToothDto } from './dto/register-tooth.dto';
import { RegisterFindingDto } from './dto/register-finding.dto';

@UseGuards(JwtAuthGuard)
@Controller()
export class OdontogramController {
  constructor(private readonly odontogramService: OdontogramService) {}

  @Get('teeth')
  listTeeth() {
    return this.odontogramService.listTeeth();
  }

  @Post('teeth')
  registerTooth(@Body() dto: RegisterToothDto) {
    return this.odontogramService.registerTooth(dto);
  }

  @Get('patients/:id/odontogram')
  getOdontogram(@Param('id') id: string) {
    return this.odontogramService.getOdontogram(id);
  }

  @Post('patients/:id/odontogram/findings')
  registerFinding(@Param('id') id: string, @Body() dto: RegisterFindingDto) {
    return this.odontogramService.registerFinding(id, dto);
  }
}
