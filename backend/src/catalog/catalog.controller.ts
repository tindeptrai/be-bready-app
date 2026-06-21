import { Body, Controller, Delete, Get, Param, Post, Put, Query, Request, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CatalogService } from './catalog.service';
import {
  CreateCourseDto, UpdateCourseDto,
  CreateDeckDto, UpdateDeckDto,
  CreateCardDto, CreateCardsBulkDto, UpdateCardDto,
} from './catalog.dto';

@UseGuards(JwtAuthGuard)
@Controller()
export class CatalogController {
  constructor(private catalog: CatalogService) {}

  // ── Courses ────────────────────────────────────────────────────────────────
  @Get('courses')
  getCourses() { return this.catalog.getCourses(); }

  @Post('courses')
  createCourse(@Body() dto: CreateCourseDto) { return this.catalog.createCourse(dto); }

  @Put('courses/:id')
  updateCourse(@Param('id') id: string, @Body() dto: UpdateCourseDto) {
    return this.catalog.updateCourse(id, dto);
  }

  @Delete('courses/:id')
  deleteCourse(@Param('id') id: string) { return this.catalog.deleteCourse(id); }

  // ── Decks ──────────────────────────────────────────────────────────────────
  @Get('decks')
  getDecks(@Query('courseId') courseId?: string) { return this.catalog.getDecks(courseId); }

  @Get('decks/:id')
  getDeck(@Param('id') id: string) { return this.catalog.getDeck(id); }

  @Post('decks')
  createDeck(@Body() dto: CreateDeckDto) { return this.catalog.createDeck(dto); }

  @Put('decks/:id')
  updateDeck(@Param('id') id: string, @Body() dto: UpdateDeckDto) {
    return this.catalog.updateDeck(id, dto);
  }

  @Delete('decks/:id')
  deleteDeck(@Param('id') id: string) { return this.catalog.deleteDeck(id); }

  @Get('decks/:id/cards')
  getCards(@Param('id') deckId: string, @Request() req: any) {
    return this.catalog.getCardsByDeck(deckId, req.user.userId);
  }

  // ── Cards ──────────────────────────────────────────────────────────────────
  @Post('cards')
  createCard(@Body() dto: CreateCardDto) { return this.catalog.createCard(dto); }

  @Post('cards/bulk')
  createCardsBulk(@Body() dto: CreateCardsBulkDto) { return this.catalog.createCardsBulk(dto); }

  @Put('cards/:id')
  updateCard(@Param('id') id: string, @Body() dto: UpdateCardDto) {
    return this.catalog.updateCard(id, dto);
  }

  @Delete('cards/:id')
  deleteCard(@Param('id') id: string) { return this.catalog.deleteCard(id); }
}
