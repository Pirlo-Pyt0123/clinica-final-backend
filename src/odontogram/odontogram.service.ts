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

  getOdontogram(patientId: string) {
    return this.oracle.query(
      `
      SELECT t.code, t.name, ot.area_selected, ot.observation, ot.created_at
      FROM odontogram_teeth ot
      JOIN odontograms o ON o.id = ot.odontogram_id
      JOIN teeth t ON t.id = ot.tooth_id
      WHERE o.patient_id = HEXTORAW(:patientId)
      ORDER BY ot.created_at
      `,
      { patientId },
    );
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
