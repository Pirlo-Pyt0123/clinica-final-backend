import { Injectable } from '@nestjs/common';
import oracledb from 'oracledb';

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;
oracledb.autoCommit = true;

@Injectable()
export class OracleService {
  private pool: oracledb.Pool;

  async init() {
    this.pool = await oracledb.createPool({
      user: process.env.ORACLE_USER || 'clinicafinalbd',
      password: process.env.ORACLE_PASSWORD || 'ClinicaFinal2026',
      connectString: process.env.ORACLE_CONNECT_STRING || 'localhost:1521/XEPDB1',
      poolMin: 1,
      poolMax: 5,
    });
  }

  async close() {
    await this.pool?.close(5);
  }

  // Plain SELECTs for read-only listings. Oracle returns column names in
  // UPPERCASE by default; this lowercases the keys so the frontend gets
  // plain lowercase_snake_case fields instead of SHOUTING_CASE.
  async query<T = any>(sql: string, binds: Record<string, any> = {}): Promise<T[]> {
    const conn = await this.pool.getConnection();
    try {
      const result = await conn.execute(sql, binds);
      return (result.rows as any[]).map((row) => {
        const lower: Record<string, any> = {};
        for (const key of Object.keys(row)) lower[key.toLowerCase()] = row[key];
        return lower;
      }) as T[];
    } finally {
      await conn.close();
    }
  }

  // Calls a standalone function that returns a scalar (string/number).
  async callFunction<T = any>(
    fnName: string,
    params: string[],
    binds: Record<string, any>,
    returnType: any = oracledb.STRING,
    maxSize = 4000,
  ): Promise<T> {
    const conn = await this.pool.getConnection();
    try {
      const sql = `BEGIN :ret := ${fnName}(${params.map((p) => `:${p}`).join(', ')}); END;`;
      const result = await conn.execute(sql, {
        ...binds,
        ret: { dir: oracledb.BIND_OUT, type: returnType, maxSize },
      });
      return (result.outBinds as any).ret;
    } finally {
      await conn.close();
    }
  }

  // Calls a function that returns a SYS_REFCURSOR, reading all rows and
  // closing the cursor before returning plain lowercased objects.
  async callFunctionCursor<T = any>(fnName: string, params: string[], binds: Record<string, any>): Promise<T[]> {
    const conn = await this.pool.getConnection();
    try {
      const sql = `BEGIN :cursor := ${fnName}(${params.map((p) => `:${p}`).join(', ')}); END;`;
      const result = await conn.execute(sql, {
        ...binds,
        cursor: { dir: oracledb.BIND_OUT, type: oracledb.CURSOR },
      });
      const rs = (result.outBinds as any).cursor;
      const rows: T[] = [];
      let row;
      while ((row = await rs.getRow())) {
        const lower: Record<string, any> = {};
        for (const key of Object.keys(row)) lower[key.toLowerCase()] = row[key];
        rows.push(lower as T);
      }
      await rs.close();
      return rows;
    } finally {
      await conn.close();
    }
  }

  // Low-level escape hatch for calls that need custom bind definitions
  // (e.g. CLOB parameters with an explicit maxSize).
  async execute(sql: string, binds: Record<string, any> = {}) {
    const conn = await this.pool.getConnection();
    try {
      return await conn.execute(sql, binds);
    } finally {
      await conn.close();
    }
  }

  // Calls a procedure with no return value.
  async callProcedure(procName: string, params: string[], binds: Record<string, any>): Promise<void> {
    const conn = await this.pool.getConnection();
    try {
      const sql = `BEGIN ${procName}(${params.map((p) => `:${p}`).join(', ')}); END;`;
      await conn.execute(sql, binds);
    } finally {
      await conn.close();
    }
  }
}
