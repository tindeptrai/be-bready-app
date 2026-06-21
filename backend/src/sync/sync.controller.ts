import { Controller, Get, Query, Req, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { SyncService } from './sync.service';

@UseGuards(JwtAuthGuard)
@Controller('sync')
export class SyncController {
  constructor(private sync: SyncService) {}

  @Get('pull')
  pull(@Req() req: any, @Query('since') since?: string) {
    const sinceVersion = BigInt(since ?? '0');
    return this.sync.pull(req.user.id, sinceVersion);
  }
}
