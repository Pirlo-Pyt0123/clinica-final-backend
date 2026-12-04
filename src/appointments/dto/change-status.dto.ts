import { IsIn } from 'class-validator';

export class ChangeStatusDto {
  @IsIn(['pending', 'process', 'confirmed', 'attended', 'unattended', 'canceled'])
  status: string;
}
