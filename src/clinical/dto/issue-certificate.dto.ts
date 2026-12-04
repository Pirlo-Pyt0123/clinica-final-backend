import { IsString } from 'class-validator';

export class IssueCertificateDto {
  @IsString()
  treatmentRecordId: string;

  @IsString()
  certificateType: string;

  @IsString()
  content: string;
}
