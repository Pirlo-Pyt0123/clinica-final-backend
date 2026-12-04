import { Injectable, UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { OracleService } from '../oracle/oracle.service';

@Injectable()
export class AuthService {
  constructor(
    private readonly oracle: OracleService,
    private readonly jwt: JwtService,
  ) {}

  async login(username: string, password: string) {
    let userId: string;
    try {
      userId = await this.oracle.callFunction(
        'api_login',
        ['username', 'password'],
        { username, password },
        undefined,
        64,
      );
    } catch {
      throw new UnauthorizedException('Invalid username or password.');
    }

    const roleRows = await this.oracle.query<{ name: string }>(
      `SELECT r.name FROM user_roles ur JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = HEXTORAW(:userId)`,
      { userId },
    );
    const role = roleRows[0]?.name ?? null;

    const token = this.jwt.sign({ sub: userId, role });
    return { userId, role, token };
  }
}
