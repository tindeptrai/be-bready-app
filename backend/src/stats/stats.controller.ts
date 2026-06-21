import { Controller, Get, Query, Req, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { StatsService } from './stats.service';

@UseGuards(JwtAuthGuard)
@Controller('stats')
export class StatsController {
  constructor(private stats: StatsService) {}

  @Get('today')
  getToday(@Req() req: any) {
    return this.stats.getToday(req.user.id);
  }

  @Get('streak')
  getStreak(@Req() req: any) {
    return this.stats.getStreak(req.user.id);
  }

  @Get('heatmap')
  getHeatmap(
    @Req() req: any,
    @Query('year') year: string,
    @Query('month') month: string,
  ) {
    return this.stats.getHeatmap(
      req.user.id,
      parseInt(year),
      parseInt(month),
    );
  }

  @Get('level-distribution')
  getLevelDistribution(@Req() req: any) {
    return this.stats.getLevelDistribution(req.user.id);
  }
}
