import { Body, Controller, Get, Param, Patch, Put, Req, UseGuards } from '@nestjs/common';
import { IsArray, IsBoolean, IsString, ValidateNested } from 'class-validator';
import { Type } from 'class-transformer';

class BatchCardEntry {
  @IsString() cardId: string;
  @IsBoolean() skipped: boolean;
}
class BatchUpdateCardsDto {
  @IsArray() @ValidateNested({ each: true }) @Type(() => BatchCardEntry)
  entries: BatchCardEntry[];
}
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { SettingsService } from './settings.service';

@UseGuards(JwtAuthGuard)
@Controller()
export class SettingsController {
  constructor(private settings: SettingsService) {}

  @Get('settings')
  get(@Req() req: any) {
    return this.settings.get(req.user.id);
  }

  @Put('settings')
  update(@Req() req: any, @Body() dto: any) {
    return this.settings.update(req.user.id, dto);
  }

  @Get('notebook')
  getNotebook(@Req() req: any) {
    return this.settings.getNotebook(req.user.id);
  }

  @Patch('user-cards')
  batchUpdateCards(@Req() req: any, @Body() dto: BatchUpdateCardsDto) {
    return this.settings.batchUpdateSkipped(req.user.id, dto.entries);
  }

  @Patch('user-cards/:cardId')
  skipCard(
    @Req() req: any,
    @Param('cardId') cardId: string,
    @Body('skipped') skipped: boolean,
  ) {
    return this.settings.skipCard(req.user.id, cardId, skipped);
  }
}
