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

    const token = this.jwt.sign({ sub: userId });
    return { userId, token };
  }
}
