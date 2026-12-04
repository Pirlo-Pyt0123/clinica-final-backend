import { IsOptional, IsString } from 'class-validator';

export class RegisterFindingDto {
  @IsString()
  toothCode: string;

  @IsString()
  areaSelected: string;

  @IsOptional()
  @IsString()
  observation?: string;
}
