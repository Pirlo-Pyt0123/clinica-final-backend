import { IsIn, IsNumber, IsOptional, IsPositive, IsString } from 'class-validator';

export class CreatePaymentDto {
  @IsString()
  treatmentRecordId: string;

  @IsString()
  paymentMethodId: string;

  @IsNumber()
  @IsPositive()
  amount: number;

  @IsOptional()
  @IsIn(['advance', 'partial', 'final'])
  paymentType?: 'advance' | 'partial' | 'final';
}
