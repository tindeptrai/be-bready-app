import { Controller, Get, Query, Req, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { StudyService } from './study.service';

@UseGuards(JwtAuthGuard)
@Controller('study')
export class StudyController {
  constructor(private study: StudyService) {}

  @Get('queue')
  getQueue(@Req() req: any, @Query('deckId') deckId: string) {
    return this.study.getQueue(req.user.id, deckId);
  }
}
