import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { ClinicalService } from './clinical.service';
import { IssuePrescriptionDto } from './dto/issue-prescription.dto';
import { IssueCertificateDto } from './dto/issue-certificate.dto';

@UseGuards(JwtAuthGuard)
@Controller()
export class ClinicalController {
  constructor(private readonly clinicalService: ClinicalService) {}

  @Get('patients')
  listPatients() {
    return this.clinicalService.listPatients();
  }

  @Get('treatment-records/:id/prescriptions')
  prescriptions(@Param('id') id: string) {
    return this.clinicalService.prescriptions(id);
  }

  @Get('treatment-records/:id/certificates')
  certificates(@Param('id') id: string) {
    return this.clinicalService.certificates(id);
  }

  @Post('prescriptions')
  issuePrescription(@Body() dto: IssuePrescriptionDto, @CurrentUser() doctorId: string) {
    return this.clinicalService.issuePrescription(dto, doctorId);
  }

  @Post('prescriptions/:id/void')
  voidPrescription(@Param('id') id: string) {
    return this.clinicalService.voidPrescription(id);
  }

  @Post('certificates')
  issueCertificate(@Body() dto: IssueCertificateDto, @CurrentUser() doctorId: string) {
    return this.clinicalService.issueCertificate(dto, doctorId);
  }

  @Post('certificates/:id/void')
  voidCertificate(@Param('id') id: string) {
    return this.clinicalService.voidCertificate(id);
  }
}
