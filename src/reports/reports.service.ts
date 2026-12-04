import { Injectable } from '@nestjs/common';
import oracledb from 'oracledb';
import { OracleService } from '../oracle/oracle.service';

@Injectable()
export class ReportsService {
  constructor(private readonly oracle: OracleService) {}

  incomeByDay(startDate: string, endDate: string) {
    return this.oracle.callFunctionCursor('api_income_by_day', ['startDate', 'endDate'], { startDate, endDate });
  }

  pharmacyExpenses(startDate: string, endDate: string) {
    return this.oracle.callFunctionCursor('api_pharmacy_expenses', ['startDate', 'endDate'], { startDate, endDate });
  }

  async periodBalance(startDate: string, endDate: string) {
    const rows = await this.oracle.callFunctionCursor<{
      from_date: string;
      to_date: string;
      income: number;
      expenses: number;
      balance: number;
    }>('api_period_balance', ['startDate', 'endDate'], { startDate, endDate });
    return rows[0];
  }

  async totalBilledByDoctor(doctorId: string, startDate: string, endDate: string) {
    const total = await this.oracle.callFunction<number>(
      'api_total_billed_by_doctor',
      ['doctorId', 'startDate', 'endDate'],
      { doctorId, startDate, endDate },
      oracledb.NUMBER,
    );
    return { total: Number(total ?? 0) };
  }
}
