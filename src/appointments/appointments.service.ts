import { Injectable } from '@nestjs/common';
import { OracleService } from '../oracle/oracle.service';
import { ScheduleAppointmentDto } from './dto/schedule-appointment.dto';
import { ChangeStatusDto } from './dto/change-status.dto';
import { CancelAppointmentDto } from './dto/cancel-appointment.dto';

@Injectable()
export class AppointmentsService {
  constructor(private readonly oracle: OracleService) {}

  listDoctors() {
    return this.oracle.query(`
      SELECT RAWTOHEX(u.id) AS id, u.names, u.paternal_surname, u.maternal_surname
      FROM users u
      JOIN user_roles ur ON ur.user_id = u.id
      JOIN roles r ON r.id = ur.role_id
      WHERE r.name = 'doctor' AND u.status = 1
      ORDER BY u.paternal_surname
    `);
  }

  list() {
    return this.oracle.query(`
      SELECT RAWTOHEX(a.id) AS id, a.appt_date, a.start_time, a.end_time, a.status, a.observation,
             RAWTOHEX(a.doctor_id) AS doctor_id, u.names AS doctor_names, u.paternal_surname AS doctor_surname,
             RAWTOHEX(a.treatment_record_id) AS treatment_record_id,
             pu.names AS patient_names, pu.paternal_surname AS patient_surname
      FROM appointments a
      JOIN users u ON u.id = a.doctor_id
      JOIN treatment_records tr ON tr.id = a.treatment_record_id
      JOIN clinic_histories ch ON ch.id = tr.clinic_history_id
      JOIN patients p ON p.id = ch.patient_id
      JOIN users pu ON pu.id = p.user_id
      ORDER BY a.start_time DESC
    `);
  }

  async schedule(dto: ScheduleAppointmentDto) {
    const id = await this.oracle.callFunction(
      'api_schedule_appointment',
      ['treatmentRecordId', 'doctorId', 'apptDate', 'startTime', 'endTime', 'observation'],
      {
        treatmentRecordId: dto.treatmentRecordId,
        doctorId: dto.doctorId,
        apptDate: dto.apptDate,
        startTime: dto.startTime,
        endTime: dto.endTime,
        observation: dto.observation ?? null,
      },
      undefined,
      32,
    );
    return { id };
  }

  async changeStatus(id: string, dto: ChangeStatusDto) {
    await this.oracle.callProcedure(
      'api_change_appointment_status',
      ['id', 'status'],
      { id, status: dto.status },
    );
    return { ok: true };
  }

  async cancel(id: string, dto: CancelAppointmentDto) {
    await this.oracle.callProcedure('api_cancel_appointment', ['id', 'reason'], { id, reason: dto.reason });
    return { ok: true };
  }
}
