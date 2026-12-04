import { Body, Controller, Get, Param, Post, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { PharmacyService } from './pharmacy.service';
import { RegisterProductDto } from './dto/register-product.dto';
import { StockMoveDto } from './dto/stock-move.dto';

@UseGuards(JwtAuthGuard)
@Controller('pharmacy')
export class PharmacyController {
  constructor(private readonly pharmacyService: PharmacyService) {}

  @Get('products')
  listProducts() {
    return this.pharmacyService.listProducts();
  }

  @Get('products/low-stock')
  lowStock() {
    return this.pharmacyService.lowStock();
  }

  @Get('products/:id/movements')
  movements(@Param('id') id: string) {
    return this.pharmacyService.movements(id);
  }

  @Post('products')
  registerProduct(@Body() dto: RegisterProductDto) {
    return this.pharmacyService.registerProduct(dto);
  }

  @Post('products/:id/stock-in')
  stockIn(@Param('id') id: string, @Body() dto: StockMoveDto, @CurrentUser() userId: string) {
    return this.pharmacyService.stockIn(id, dto, userId);
  }

  @Post('products/:id/stock-out')
  stockOut(@Param('id') id: string, @Body() dto: StockMoveDto, @CurrentUser() userId: string) {
    return this.pharmacyService.stockOut(id, dto, userId);
  }
}
