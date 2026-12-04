import { Type } from 'class-transformer';
import { ArrayMinSize, IsArray, IsPositive, IsString, ValidateNested } from 'class-validator';

class PrescriptionItemDto {
  @IsString()
  productId: string;

  @IsPositive()
  quantity: number;

  @IsString()
  instructions: string;
}

export class IssuePrescriptionDto {
  @IsString()
  treatmentRecordId: string;

  @IsArray()
  @ArrayMinSize(1)
  @ValidateNested({ each: true })
  @Type(() => PrescriptionItemDto)
  items: PrescriptionItemDto[];
}
