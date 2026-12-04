import { IsOptional, IsString } from 'class-validator';

export class ScheduleAppointmentDto {
  @IsString()
  treatmentRecordId: string;

  @IsString()
  doctorId: string;

  @IsString()
  apptDate: string; // 'YYYY-MM-DD'

  @IsString()
  startTime: string; // 'YYYY-MM-DD HH:mm'

  @IsString()
  endTime: string; // 'YYYY-MM-DD HH:mm'

  @IsOptional()
  @IsString()
  observation?: string;
}
