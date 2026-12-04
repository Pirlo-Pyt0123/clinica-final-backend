import { Body, Controller, Get, Param, Post, Put, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { PharmacyService } from './pharmacy.service';
import { RegisterProductDto } from './dto/register-product.dto';
import { StockMoveDto } from './dto/stock-move.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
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

  @Roles('admin', 'front_desk')
  @Post('products')
  registerProduct(@Body() dto: RegisterProductDto) {
    return this.pharmacyService.registerProduct(dto);
  }

  @Roles('admin', 'front_desk')
  @Put('products/:id')
  updateProduct(@Param('id') id: string, @Body() dto: RegisterProductDto) {
    return this.pharmacyService.updateProduct(id, dto);
  }

  @Roles('admin', 'front_desk')
  @Post('products/:id/stock-in')
  stockIn(@Param('id') id: string, @Body() dto: StockMoveDto, @CurrentUser() userId: string) {
    return this.pharmacyService.stockIn(id, dto, userId);
  }

  @Roles('admin', 'front_desk')
  @Post('products/:id/stock-out')
  stockOut(@Param('id') id: string, @Body() dto: StockMoveDto, @CurrentUser() userId: string) {
    return this.pharmacyService.stockOut(id, dto, userId);
  }
}
