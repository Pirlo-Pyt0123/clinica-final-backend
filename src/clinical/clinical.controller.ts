import { Body, Controller, Delete, Get, Param, Post, Put, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { ClinicalService } from './clinical.service';
import { IssuePrescriptionDto } from './dto/issue-prescription.dto';
import { IssueCertificateDto } from './dto/issue-certificate.dto';
import { RegisterPatientDto } from './dto/register-patient.dto';
import { UpdatePatientDto } from './dto/update-patient.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Controller()
export class ClinicalController {
  constructor(private readonly clinicalService: ClinicalService) {}

  @Get('patients')
  listPatients() {
    return this.clinicalService.listPatients();
  }

  @Roles('admin', 'front_desk')
  @Post('patients')
  registerPatient(@Body() dto: RegisterPatientDto) {
    return this.clinicalService.registerPatient(dto);
  }

  @Roles('admin', 'front_desk')
  @Put('patients/:id')
  updatePatient(@Param('id') id: string, @Body() dto: UpdatePatientDto) {
    return this.clinicalService.updatePatient(id, dto);
  }

  @Roles('admin', 'front_desk')
  @Delete('patients/:id')
  deactivatePatient(@Param('id') id: string) {
    return this.clinicalService.deactivatePatient(id);
  }

  @Roles('admin', 'front_desk')
  @Post('patients/:id/reactivate')
  reactivatePatient(@Param('id') id: string) {
    return this.clinicalService.reactivatePatient(id);
  }

  @Get('treatment-records/:id/prescriptions')
  prescriptions(@Param('id') id: string) {
    return this.clinicalService.prescriptions(id);
  }

  @Get('treatment-records/:id/certificates')
  certificates(@Param('id') id: string) {
    return this.clinicalService.certificates(id);
  }

  @Roles('admin', 'doctor')
  @Post('prescriptions')
  issuePrescription(@Body() dto: IssuePrescriptionDto, @CurrentUser() doctorId: string) {
    return this.clinicalService.issuePrescription(dto, doctorId);
  }

  @Roles('admin', 'doctor')
  @Post('prescriptions/:id/void')
  voidPrescription(@Param('id') id: string) {
    return this.clinicalService.voidPrescription(id);
  }

  @Roles('admin', 'doctor')
  @Post('certificates')
  issueCertificate(@Body() dto: IssueCertificateDto, @CurrentUser() doctorId: string) {
    return this.clinicalService.issueCertificate(dto, doctorId);
  }

  @Roles('admin', 'doctor')
  @Post('certificates/:id/void')
  voidCertificate(@Param('id') id: string) {
    return this.clinicalService.voidCertificate(id);
  }
}
