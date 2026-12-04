import { IsIn, IsOptional, IsString } from 'class-validator';

export class RegisterPatientDto {
  @IsString()
  ci: string;

  @IsString()
  names: string;

  @IsString()
  maternalSurname: string;

  @IsString()
  paternalSurname: string;

  @IsString()
  birthDate: string;

  @IsIn(['M', 'F'])
  sex: 'M' | 'F';

  @IsOptional()
  @IsString()
  address?: string;

  @IsOptional()
  @IsString()
  phone?: string;
}
