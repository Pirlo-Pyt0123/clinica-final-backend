import { Injectable } from '@nestjs/common';
import { OracleService } from '../oracle/oracle.service';
import { RegisterToothDto } from './dto/register-tooth.dto';
import { RegisterFindingDto } from './dto/register-finding.dto';

@Injectable()
export class OdontogramService {
  constructor(private readonly oracle: OracleService) {}

  listTeeth() {
    return this.oracle.query(`SELECT RAWTOHEX(id) AS id, code, name FROM teeth ORDER BY code`);
  }

  async registerTooth(dto: RegisterToothDto) {
    const id = await this.oracle.callFunction(
      'api_register_tooth',
      ['code', 'name'],
      { code: dto.code, name: dto.name },
      undefined,
      32,
    );
    return { id };
  }

  // Current state of the odontogram: only the latest finding per tooth.
  getOdontogram(patientId: string) {
    return this.oracle.query(
      `
      SELECT code, name, area_selected, observation, created_at FROM (
        SELECT t.code, t.name, ot.area_selected, ot.observation, ot.created_at,
               ROW_NUMBER() OVER (PARTITION BY t.code ORDER BY ot.created_at DESC) AS rn
        FROM odontogram_teeth ot
        JOIN odontograms o ON o.id = ot.odontogram_id
        JOIN teeth t ON t.id = ot.tooth_id
        WHERE o.patient_id = HEXTORAW(:patientId)
      )
      WHERE rn = 1
      `,
      { patientId },
    );
  }

  // Full, paginated history log (every finding ever registered, newest first).
  async getOdontogramHistory(patientId: string, page: number, pageSize: number) {
    const offset = (page - 1) * pageSize;
    const [data, totalRows] = await Promise.all([
      this.oracle.query(
        `
        SELECT t.code, t.name, ot.area_selected, ot.observation, ot.created_at
        FROM odontogram_teeth ot
        JOIN odontograms o ON o.id = ot.odontogram_id
        JOIN teeth t ON t.id = ot.tooth_id
        WHERE o.patient_id = HEXTORAW(:patientId)
        ORDER BY ot.created_at DESC
        OFFSET :offset ROWS FETCH NEXT :pageSize ROWS ONLY
        `,
        { patientId, offset, pageSize },
      ),
      this.oracle.query<{ total: number }>(
        `
        SELECT COUNT(*) AS total
        FROM odontogram_teeth ot
        JOIN odontograms o ON o.id = ot.odontogram_id
        WHERE o.patient_id = HEXTORAW(:patientId)
        `,
        { patientId },
      ),
    ]);
    return { data, total: totalRows[0].total, page, pageSize };
  }

  async registerFinding(patientId: string, dto: RegisterFindingDto) {
    await this.oracle.callProcedure(
      'api_register_finding',
      ['patientId', 'toothCode', 'areaSelected', 'observation'],
      {
        patientId,
        toothCode: dto.toothCode,
        areaSelected: dto.areaSelected,
        observation: dto.observation ?? null,
      },
    );
    return { ok: true };
  }
}
