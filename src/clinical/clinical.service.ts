import { Injectable } from '@nestjs/common';
import oracledb from 'oracledb';
import { OracleService } from '../oracle/oracle.service';
import { IssuePrescriptionDto } from './dto/issue-prescription.dto';
import { IssueCertificateDto } from './dto/issue-certificate.dto';

@Injectable()
export class ClinicalService {
  constructor(private readonly oracle: OracleService) {}

  listPatients() {
    return this.oracle.query(`
      SELECT RAWTOHEX(p.id) AS patient_id,
             RAWTOHEX(tr.id) AS treatment_record_id,
             u.names, u.paternal_surname, u.maternal_surname
      FROM patients p
      JOIN users u ON u.id = p.user_id
      JOIN clinic_histories ch ON ch.patient_id = p.id
      JOIN treatment_records tr ON tr.clinic_history_id = ch.id
      ORDER BY u.paternal_surname
    `);
  }

  prescriptions(treatmentRecordId: string) {
    return this.oracle.query(
      `
      SELECT RAWTOHEX(r.id) AS id, r.status, r.issued_at,
             RAWTOHEX(ri.product_id) AS product_id, pp.name AS product_name,
             ri.quantity, ri.instructions
      FROM prescriptions r
      JOIN prescription_items ri ON ri.prescription_id = r.id
      JOIN pharmacy_products pp ON pp.id = ri.product_id
      WHERE r.treatment_record_id = HEXTORAW(:treatmentRecordId)
      ORDER BY r.issued_at DESC
      `,
      { treatmentRecordId },
    );
  }

  certificates(treatmentRecordId: string) {
    return this.oracle.query(
      `
      SELECT RAWTOHEX(id) AS id, certificate_type, content, status, issued_at
      FROM certificates
      WHERE treatment_record_id = HEXTORAW(:treatmentRecordId)
      ORDER BY issued_at DESC
      `,
      { treatmentRecordId },
    );
  }

  async issuePrescription(dto: IssuePrescriptionDto, doctorId: string) {
    // The api_issue_prescription adapter reads snake_case keys via JSON_TABLE.
    const itemsForOracle = dto.items.map((i) => ({
      product_id: i.productId,
      quantity: i.quantity,
      instructions: i.instructions,
    }));

    const result = await this.oracle.execute(
      `BEGIN :ret := api_issue_prescription(:treatmentRecordId, :doctorId, :itemsJson); END;`,
      {
        treatmentRecordId: dto.treatmentRecordId,
        doctorId,
        itemsJson: { val: JSON.stringify(itemsForOracle), type: oracledb.STRING, maxSize: 32767 },
        ret: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 32 },
      },
    );
    return { id: (result.outBinds as any).ret };
  }

  async voidPrescription(id: string) {
    await this.oracle.callProcedure('api_void_prescription', ['id'], { id });
    return { ok: true };
  }

  async issueCertificate(dto: IssueCertificateDto, doctorId: string) {
    const id = await this.oracle.callFunction(
      'api_issue_certificate',
      ['treatmentRecordId', 'doctorId', 'certificateType', 'content'],
      {
        treatmentRecordId: dto.treatmentRecordId,
        doctorId,
        certificateType: dto.certificateType,
        content: dto.content,
      },
      undefined,
      32,
    );
    return { id };
  }

  async voidCertificate(id: string) {
    await this.oracle.callProcedure('api_void_certificate', ['id'], { id });
    return { ok: true };
  }
}
