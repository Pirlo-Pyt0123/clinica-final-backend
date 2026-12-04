import { Global, Module, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { OracleService } from './oracle.service';

@Global()
@Module({
  providers: [OracleService],
  exports: [OracleService],
})
export class OracleModule implements OnModuleInit, OnModuleDestroy {
  constructor(private readonly oracleService: OracleService) {}

  async onModuleInit() {
    await this.oracleService.init();
  }

  async onModuleDestroy() {
    await this.oracleService.close();
  }
}
