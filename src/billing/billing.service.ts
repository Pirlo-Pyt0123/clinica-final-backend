import { Injectable } from '@nestjs/common';
import oracledb from 'oracledb';
import { OracleService } from '../oracle/oracle.service';
import { CreatePaymentDto } from './dto/create-payment.dto';
import { VoidPaymentDto } from './dto/void-payment.dto';
import { CreateProcedureDto } from './dto/create-procedure.dto';
import { UpdateProcedureDto } from './dto/update-procedure.dto';
import { ChargeProcedureDto } from './dto/charge-procedure.dto';

@Injectable()
export class BillingService {
  constructor(private readonly oracle: OracleService) {}

  listProcedures() {
    return this.oracle.query(`
      SELECT RAWTOHEX(p.id) AS id, c.name AS category, p.name, p.description,
             p.price, p.billing_type, p.status
      FROM procedures p
      JOIN categories c ON c.id = p.category_id
      ORDER BY c.name, p.name
    `);
  }

  async createProcedure(dto: CreateProcedureDto) {
    const id = await this.oracle.callFunction(
      'api_register_procedure',
      ['categoryName', 'name', 'description', 'price', 'billingType'],
      {
        categoryName: dto.categoryName,
        name: dto.name,
        description: dto.description ?? null,
        price: dto.price,
        billingType: dto.billingType ?? 'UNIT',
      },
      undefined,
      32,
    );
    return { id };
  }

  async updateProcedure(id: string, dto: UpdateProcedureDto) {
    await this.oracle.callProcedure(
      'api_update_procedure',
      ['id', 'categoryName', 'name', 'description', 'price', 'billingType'],
      {
        id,
        categoryName: dto.categoryName,
        name: dto.name,
        description: dto.description ?? null,
        price: dto.price,
        billingType: dto.billingType,
      },
    );
    return { ok: true };
  }

  async deactivateProcedure(id: string) {
    await this.oracle.callProcedure('api_deactivate_procedure', ['id'], { id });
    return { ok: true };
  }

  async reactivateProcedure(id: string) {
    await this.oracle.callProcedure('api_reactivate_procedure', ['id'], { id });
    return { ok: true };
  }

  charges(treatmentRecordId: string) {
    return this.oracle.query(
      `
      SELECT RAWTOHEX(ap.id) AS id, c.name AS category, pr.name AS procedure_name,
             ap.price_original, ap.discount, ap.price_base, ap.observation, ap.created_at
      FROM appointment_procedures ap
      JOIN procedures pr ON pr.id = ap.procedure_id
      JOIN categories c ON c.id = pr.category_id
      WHERE ap.treatment_record_id = HEXTORAW(:treatmentRecordId)
      ORDER BY ap.created_at DESC
      `,
      { treatmentRecordId },
    );
  }

  async chargeProcedure(treatmentRecordId: string, dto: ChargeProcedureDto) {
    const id = await this.oracle.callFunction(
      'api_charge_procedure',
      ['treatmentRecordId', 'procedureId', 'discount', 'observation'],
      {
        treatmentRecordId,
        procedureId: dto.procedureId,
        discount: dto.discount ?? 0,
        observation: dto.observation ?? null,
      },
      undefined,
      32,
    );
    return { id };
  }

  async removeCharge(id: string) {
    await this.oracle.callProcedure('api_remove_charge', ['id'], { id });
    return { ok: true };
  }

  async totalBilled(treatmentRecordId: string) {
    const total = await this.oracle.callFunction<number>(
      'api_total_billed',
      ['treatmentRecordId'],
      { treatmentRecordId },
      oracledb.NUMBER,
    );
    return { total: Number(total ?? 0) };
  }

  listPaymentMethods() {
    return this.oracle.query(`
      SELECT RAWTOHEX(id) AS id, name
      FROM payment_methods
      WHERE status = 1
      ORDER BY name
    `);
  }

  payments(treatmentRecordId: string) {
    return this.oracle.query(
      `
      SELECT RAWTOHEX(p.id) AS id, pm.name AS payment_method, p.amount,
             p.payment_type, p.status, p.voided_reason, p.paid_at
      FROM payments p
      JOIN payment_methods pm ON pm.id = p.payment_method_id
      WHERE p.treatment_record_id = HEXTORAW(:treatmentRecordId)
      ORDER BY p.paid_at DESC
      `,
      { treatmentRecordId },
    );
  }

  async totalPaid(treatmentRecordId: string) {
    const total = await this.oracle.callFunction<number>(
      'api_total_paid',
      ['treatmentRecordId'],
      { treatmentRecordId },
      oracledb.NUMBER,
    );
    return { total: Number(total ?? 0) };
  }

  async createPayment(dto: CreatePaymentDto) {
    const id = await this.oracle.callFunction(
      'api_create_payment',
      ['treatmentRecordId', 'paymentMethodId', 'amount', 'paymentType'],
      {
        treatmentRecordId: dto.treatmentRecordId,
        paymentMethodId: dto.paymentMethodId,
        amount: dto.amount,
        paymentType: dto.paymentType ?? 'partial',
      },
      undefined,
      32,
    );
    return { id };
  }

  async voidPayment(id: string, dto: VoidPaymentDto) {
    await this.oracle.callProcedure('api_void_payment', ['id', 'reason'], { id, reason: dto.reason });
    return { ok: true };
  }
}
