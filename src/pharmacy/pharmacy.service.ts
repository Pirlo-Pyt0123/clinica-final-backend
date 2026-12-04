import { Injectable } from '@nestjs/common';
import { OracleService } from '../oracle/oracle.service';
import { RegisterProductDto } from './dto/register-product.dto';
import { StockMoveDto } from './dto/stock-move.dto';

@Injectable()
export class PharmacyService {
  constructor(private readonly oracle: OracleService) {}

  listProducts() {
    return this.oracle.query(`
      SELECT RAWTOHEX(id) AS id, name, lab, unit_measure, current_stock,
             minimum_stock, price, status
      FROM pharmacy_products
      ORDER BY name
    `);
  }

  lowStock() {
    return this.oracle.query(`
      SELECT RAWTOHEX(id) AS id, name, current_stock, minimum_stock
      FROM pharmacy_products
      WHERE current_stock <= minimum_stock AND status = 1
      ORDER BY current_stock
    `);
  }

  movements(productId: string) {
    return this.oracle.query(
      `
      SELECT RAWTOHEX(id) AS id, movement_type, quantity, reason, movement_date
      FROM pharmacy_movements
      WHERE product_id = HEXTORAW(:productId)
      ORDER BY movement_date DESC
      `,
      { productId },
    );
  }

  async registerProduct(dto: RegisterProductDto) {
    const id = await this.oracle.callFunction(
      'api_register_product',
      ['name', 'lab', 'unitMeasure', 'minimumStock', 'price'],
      {
        name: dto.name,
        lab: dto.lab,
        unitMeasure: dto.unitMeasure,
        minimumStock: dto.minimumStock,
        price: dto.price,
      },
      undefined,
      32,
    );
    return { id };
  }

  async updateProduct(id: string, dto: RegisterProductDto) {
    await this.oracle.callProcedure(
      'api_update_product',
      ['id', 'name', 'lab', 'unitMeasure', 'minimumStock', 'price'],
      {
        id,
        name: dto.name,
        lab: dto.lab,
        unitMeasure: dto.unitMeasure,
        minimumStock: dto.minimumStock,
        price: dto.price,
      },
    );
    return { ok: true };
  }

  async stockIn(productId: string, dto: StockMoveDto, userId: string) {
    await this.oracle.callProcedure(
      'api_stock_in',
      ['productId', 'quantity', 'reason', 'userId'],
      { productId, quantity: dto.quantity, reason: dto.reason, userId },
    );
    return { ok: true };
  }

  async stockOut(productId: string, dto: StockMoveDto, userId: string) {
    await this.oracle.callProcedure(
      'api_stock_out',
      ['productId', 'quantity', 'reason', 'userId'],
      { productId, quantity: dto.quantity, reason: dto.reason, userId },
    );
    return { ok: true };
  }
}
