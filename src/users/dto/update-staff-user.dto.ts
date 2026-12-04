import { IsEmail, IsIn, IsOptional, IsString } from 'class-validator';

export class UpdateStaffUserDto {
  @IsString()
  names: string;

  @IsString()
  maternalSurname: string;

  @IsString()
  paternalSurname: string;

  @IsOptional()
  @IsEmail()
  email?: string;

  @IsOptional()
  @IsString()
  phone?: string;

  @IsIn(['admin', 'doctor', 'front_desk'])
  role: 'admin' | 'doctor' | 'front_desk';
}
