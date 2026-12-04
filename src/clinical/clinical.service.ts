import { Injectable } from '@nestjs/common';
import oracledb from 'oracledb';
import { randomBytes, randomInt } from 'crypto';
import { OracleService } from '../oracle/oracle.service';
import { IssuePrescriptionDto } from './dto/issue-prescription.dto';
import { IssueCertificateDto } from './dto/issue-certificate.dto';
import { RegisterPatientDto } from './dto/register-patient.dto';
import { UpdatePatientDto } from './dto/update-patient.dto';

@Injectable()
export class ClinicalService {
  constructor(private readonly oracle: OracleService) {}

  // Patients never log in through this app, so there is no point asking
  // front desk/admin to invent credentials for them: the DB still requires
  // a username/password (a patient is also a `users` row), so we generate
  // throwaway ones here instead.
  async registerPatient(dto: RegisterPatientDto) {
    const username = `pac_${dto.ci}_${randomInt(1000, 9999)}`;
    const password = randomBytes(12).toString('hex');

    const patientId = await this.oracle.callFunction(
      'api_register_patient',
      ['ci', 'names', 'maternalSurname', 'paternalSurname', 'username', 'password', 'birthDate', 'sex', 'address', 'phone'],
      {
        ci: dto.ci,
        names: dto.names,
        maternalSurname: dto.maternalSurname,
        paternalSurname: dto.paternalSurname,
        username,
        password,
        birthDate: dto.birthDate,
        sex: dto.sex,
        address: dto.address ?? null,
        phone: dto.phone ?? null,
      },
      undefined,
      32,
    );
    return { patientId };
  }

  listPatients() {
    return this.oracle.query(`
      SELECT RAWTOHEX(p.id) AS patient_id,
             RAWTOHEX(tr.id) AS treatment_record_id,
             u.names, u.paternal_surname, u.maternal_surname,
             u.ci, u.phone, u.status, p.sex, p.address,
             TO_CHAR(p.birth_date, 'YYYY-MM-DD') AS birth_date
      FROM patients p
      JOIN users u ON u.id = p.user_id
      JOIN clinic_histories ch ON ch.patient_id = p.id
      JOIN treatment_records tr ON tr.clinic_history_id = ch.id
      ORDER BY u.paternal_surname
    `);
  }

  async updatePatient(patientId: string, dto: UpdatePatientDto) {
    await this.oracle.callProcedure(
      'api_update_patient',
      ['patientId', 'names', 'maternalSurname', 'paternalSurname', 'phone', 'birthDate', 'sex', 'address'],
      {
        patientId,
        names: dto.names,
        maternalSurname: dto.maternalSurname,
        paternalSurname: dto.paternalSurname,
        phone: dto.phone ?? null,
        birthDate: dto.birthDate,
        sex: dto.sex,
        address: dto.address ?? null,
      },
    );
    return { ok: true };
  }

  async deactivatePatient(patientId: string) {
    await this.oracle.callProcedure('api_deactivate_patient', ['patientId'], { patientId });
    return { ok: true };
  }

  async reactivatePatient(patientId: string) {
    await this.oracle.callProcedure('api_reactivate_patient', ['patientId'], { patientId });
    return { ok: true };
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
