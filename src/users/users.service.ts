import { Injectable } from '@nestjs/common';
import { OracleService } from '../oracle/oracle.service';
import { CreateStaffUserDto } from './dto/create-staff-user.dto';
import { UpdateStaffUserDto } from './dto/update-staff-user.dto';

@Injectable()
export class UsersService {
  constructor(private readonly oracle: OracleService) {}

  // Staff accounts only: patients are handled by /patients and don't show up here.
  listStaff() {
    return this.oracle.query(`
      SELECT RAWTOHEX(u.id) AS id, u.ci, u.names, u.paternal_surname,
             u.maternal_surname, u.username, u.email, u.phone, u.status,
             r.name AS role
      FROM users u
      JOIN user_roles ur ON ur.user_id = u.id
      JOIN roles r ON r.id = ur.role_id
      WHERE r.name != 'patient'
      ORDER BY r.name, u.paternal_surname
    `);
  }

  async createStaffUser(dto: CreateStaffUserDto) {
    const id = await this.oracle.callFunction(
      'api_create_staff_user',
      ['ci', 'names', 'maternalSurname', 'paternalSurname', 'username', 'email', 'password', 'role'],
      {
        ci: dto.ci,
        names: dto.names,
        maternalSurname: dto.maternalSurname,
        paternalSurname: dto.paternalSurname,
        username: dto.username,
        email: dto.email ?? null,
        password: dto.password,
        role: dto.role,
      },
      undefined,
      32,
    );
    return { id };
  }

  async updateStaffUser(id: string, dto: UpdateStaffUserDto) {
    await this.oracle.callProcedure(
      'api_update_user',
      ['userId', 'names', 'maternalSurname', 'paternalSurname', 'email', 'phone', 'role'],
      {
        userId: id,
        names: dto.names,
        maternalSurname: dto.maternalSurname,
        paternalSurname: dto.paternalSurname,
        email: dto.email ?? null,
        phone: dto.phone ?? null,
        role: dto.role,
      },
    );
    return { ok: true };
  }

  async deactivateStaffUser(id: string) {
    await this.oracle.callProcedure('api_deactivate_user', ['userId'], { userId: id });
    return { ok: true };
  }

  async reactivateStaffUser(id: string) {
    await this.oracle.callProcedure('api_reactivate_user', ['userId'], { userId: id });
    return { ok: true };
  }
}
