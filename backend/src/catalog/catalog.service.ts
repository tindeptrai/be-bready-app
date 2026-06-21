import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../common/prisma.service';
import {
  CreateCourseDto, UpdateCourseDto,
  CreateDeckDto, UpdateDeckDto,
  CreateCardDto, CreateCardsBulkDto, UpdateCardDto,
} from './catalog.dto';

@Injectable()
export class CatalogService {
  constructor(private prisma: PrismaService) {}

  // ── Courses ────────────────────────────────────────────────────────────────

  getCourses() {
    return this.prisma.course.findMany({ orderBy: { createdAt: 'asc' } });
  }

  createCourse(dto: CreateCourseDto) {
    return this.prisma.course.create({
      data: { ...(dto.id ? { id: dto.id } : {}), name: dto.name, description: dto.description ?? '' },
    });
  }

  async updateCourse(id: string, dto: UpdateCourseDto) {
    await this.assertCourse(id);
    return this.prisma.course.update({ where: { id }, data: dto });
  }

  async deleteCourse(id: string) {
    await this.assertCourse(id);
    // Cascade: decks → cards → user_cards handled by Prisma onDelete: Cascade
    return this.prisma.course.delete({ where: { id } });
  }

  // ── Decks ──────────────────────────────────────────────────────────────────

  getDecks(courseId?: string) {
    return this.prisma.deck.findMany({
      where: courseId ? { courseId } : undefined,
      orderBy: { createdAt: 'asc' },
    });
  }

  async getDeck(id: string) {
    const deck = await this.prisma.deck.findUnique({ where: { id } });
    if (!deck) throw new NotFoundException('Deck not found');
    return deck;
  }

  createDeck(dto: CreateDeckDto) {
    return this.prisma.deck.create({
      data: {
        ...(dto.id ? { id: dto.id } : {}),
        name: dto.name,
        description: dto.description ?? '',
        category: dto.category ?? 'Uncategorized',
        courseId: dto.courseId ?? null,
      },
    });
  }

  async updateDeck(id: string, dto: UpdateDeckDto) {
    await this.assertDeck(id);
    return this.prisma.deck.update({ where: { id }, data: dto });
  }

  async deleteDeck(id: string) {
    await this.assertDeck(id);
    // Cards + user_cards cascade via Prisma schema
    return this.prisma.deck.delete({ where: { id } });
  }

  // ── Cards ──────────────────────────────────────────────────────────────────

  async getCardsByDeck(deckId: string, userId: string) {
    const cards = await this.prisma.card.findMany({
      where: { deckId },
      orderBy: { position: 'asc' },
    });
    const userCards = await this.prisma.userCard.findMany({
      where: { userId, cardId: { in: cards.map(c => c.id) } },
    });
    const ucMap = new Map(userCards.map(uc => [uc.cardId, uc]));
    return cards.map(card => {
      const uc = ucMap.get(card.id);
      return {
        ...card,
        level: uc?.level ?? 0,
        easeFactor: uc?.easeFactor ?? 2.5,
        interval: uc?.interval ?? 1,
        repetition: uc?.repetition ?? 0,
        dueDate: uc?.dueDate?.toISOString() ?? new Date().toISOString(),
        skipped: uc?.skipped ?? false,
        forgotCount: uc?.forgotCount ?? 0,
        firstSeenDate: uc?.firstSeenDate?.toISOString() ?? null,
      };
    });
  }

  async createCard(dto: CreateCardDto) {
    const maxPos = await this.prisma.card.aggregate({
      where: { deckId: dto.deckId },
      _max: { position: true },
    });
    const position = dto.position ?? (maxPos._max.position ?? -1) + 1;
    return this.prisma.card.create({
      data: {
        ...(dto.id ? { id: dto.id } : {}),
        deckId: dto.deckId,
        front: dto.front,
        back: dto.back,
        example: dto.example ?? '',
        position,
      },
    });
  }

  async createCardsBulk(dto: CreateCardsBulkDto) {
    const results: any[] = [];
    for (const cardDto of dto.cards) {
      results.push(await this.createCard(cardDto));
    }
    return results;
  }

  async updateCard(id: string, dto: UpdateCardDto) {
    await this.assertCard(id);
    return this.prisma.card.update({ where: { id }, data: dto });
  }

  async deleteCard(id: string) {
    await this.assertCard(id);
    return this.prisma.card.delete({ where: { id } });
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  private async assertCourse(id: string) {
    const c = await this.prisma.course.findUnique({ where: { id } });
    if (!c) throw new NotFoundException('Course not found');
  }

  private async assertDeck(id: string) {
    const d = await this.prisma.deck.findUnique({ where: { id } });
    if (!d) throw new NotFoundException('Deck not found');
  }

  private async assertCard(id: string) {
    const c = await this.prisma.card.findUnique({ where: { id } });
    if (!c) throw new NotFoundException('Card not found');
  }
}
