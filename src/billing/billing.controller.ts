import { Body, Controller, Delete, Get, Param, Post, Put, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { BillingService } from './billing.service';
import { CreatePaymentDto } from './dto/create-payment.dto';
import { VoidPaymentDto } from './dto/void-payment.dto';
import { CreateProcedureDto } from './dto/create-procedure.dto';
import { UpdateProcedureDto } from './dto/update-procedure.dto';
import { ChargeProcedureDto } from './dto/charge-procedure.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('billing')
export class BillingController {
  constructor(private readonly billingService: BillingService) {}

  @Get('procedures')
  listProcedures() {
    return this.billingService.listProcedures();
  }

  @Roles('admin')
  @Post('procedures')
  createProcedure(@Body() dto: CreateProcedureDto) {
    return this.billingService.createProcedure(dto);
  }

  @Roles('admin')
  @Put('procedures/:id')
  updateProcedure(@Param('id') id: string, @Body() dto: UpdateProcedureDto) {
    return this.billingService.updateProcedure(id, dto);
  }

  @Roles('admin')
  @Delete('procedures/:id')
  deactivateProcedure(@Param('id') id: string) {
    return this.billingService.deactivateProcedure(id);
  }

  @Roles('admin')
  @Post('procedures/:id/reactivate')
  reactivateProcedure(@Param('id') id: string) {
    return this.billingService.reactivateProcedure(id);
  }

  @Get('treatment-records/:id/charges')
  charges(@Param('id') id: string) {
    return this.billingService.charges(id);
  }

  @Roles('admin', 'doctor', 'front_desk')
  @Post('treatment-records/:id/charges')
  chargeProcedure(@Param('id') id: string, @Body() dto: ChargeProcedureDto) {
    return this.billingService.chargeProcedure(id, dto);
  }

  @Roles('admin', 'doctor', 'front_desk')
  @Delete('charges/:id')
  removeCharge(@Param('id') id: string) {
    return this.billingService.removeCharge(id);
  }

  @Get('treatment-records/:id/total-billed')
  totalBilled(@Param('id') id: string) {
    return this.billingService.totalBilled(id);
  }

  @Get('payment-methods')
  listPaymentMethods() {
    return this.billingService.listPaymentMethods();
  }

  @Get('treatment-records/:id/payments')
  payments(@Param('id') id: string) {
    return this.billingService.payments(id);
  }

  @Get('treatment-records/:id/total-paid')
  totalPaid(@Param('id') id: string) {
    return this.billingService.totalPaid(id);
  }

  @Roles('admin', 'front_desk')
  @Post('payments')
  createPayment(@Body() dto: CreatePaymentDto) {
    return this.billingService.createPayment(dto);
  }

  @Roles('admin', 'front_desk')
  @Post('payments/:id/void')
  voidPayment(@Param('id') id: string, @Body() dto: VoidPaymentDto) {
    return this.billingService.voidPayment(id, dto);
  }
}
