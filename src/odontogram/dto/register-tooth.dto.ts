import { IsString } from 'class-validator';

export class RegisterToothDto {
  @IsString()
  code: string;

  @IsString()
  name: string;
}
