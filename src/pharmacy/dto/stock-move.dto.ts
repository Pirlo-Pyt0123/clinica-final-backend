import { IsPositive, IsString } from 'class-validator';

export class StockMoveDto {
  @IsPositive()
  quantity: number;

  @IsString()
  reason: string;
}
