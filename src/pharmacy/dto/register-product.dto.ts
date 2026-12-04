import { IsNumber, IsOptional, IsPositive, IsString, Min } from 'class-validator';

export class RegisterProductDto {
  @IsString()
  name: string;

  @IsOptional()
  @IsString()
  lab?: string;

  @IsString()
  unitMeasure: string;

  @IsNumber()
  @Min(0)
  minimumStock: number;

  @IsNumber()
  @IsPositive()
  price: number;
}
