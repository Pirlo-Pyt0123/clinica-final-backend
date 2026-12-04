import { IsNumber, IsOptional, IsString, Min } from 'class-validator';

export class ChargeProcedureDto {
  @IsString()
  procedureId: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  discount?: number;

  @IsOptional()
  @IsString()
  observation?: string;
}
