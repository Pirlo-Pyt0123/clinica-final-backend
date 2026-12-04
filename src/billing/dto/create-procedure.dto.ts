import { IsIn, IsNumber, IsOptional, IsPositive, IsString } from 'class-validator';

export class CreateProcedureDto {
  @IsString()
  categoryName: string;

  @IsString()
  name: string;

  @IsOptional()
  @IsString()
  description?: string;

  @IsNumber()
  @IsPositive()
  price: number;

  @IsOptional()
  @IsIn(['UNIT', 'SESSION', 'PIECE', 'TREATMENT'])
  billingType?: 'UNIT' | 'SESSION' | 'PIECE' | 'TREATMENT';
}
