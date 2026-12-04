import { IsEmail, IsIn, IsOptional, IsString } from 'class-validator';

export class CreateStaffUserDto {
  @IsString()
  ci: string;

  @IsString()
  names: string;

  @IsString()
  maternalSurname: string;

  @IsString()
  paternalSurname: string;

  @IsString()
  username: string;

  @IsOptional()
  @IsEmail()
  email?: string;

  @IsString()
  password: string;

  @IsIn(['admin', 'doctor', 'front_desk'])
  role: 'admin' | 'doctor' | 'front_desk';
}
