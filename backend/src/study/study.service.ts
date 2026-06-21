import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.service';
import { todayInTz } from '../common/date.util';

// Trần số thẻ ôn (đến hạn) mỗi phiên — bảo vệ phiên học 5-10 phút khi
// người dùng tích lũy backlog. Phần dư đẩy sang phiên/ngày sau.
const MAX_DUE_PER_SESSION = 40;

@Injectable()
export class StudyService {
  constructor(private prisma: PrismaService) {}

  async getQueue(userId: string, deckId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { timezone: true, settings: { select: { cardsPerDay: true } } },
    });
    const tz = user?.timezone ?? 'Asia/Ho_Chi_Minh';
    const cardsPerDay = user?.settings?.cardsPerDay ?? 20;
    const today = todayInTz(tz);

    // Tổng số thẻ đến hạn (để báo backlog cho client)
    const dueTotal = await this.prisma.userCard.count({
      where: {
        userId,
        card: { deckId },
        level: { gte: 1 },
        skipped: false,
        dueDate: { lte: today },
      },
    });

    // Due cards: level>=1, không skipped, dueDate <= hôm nay.
    // Ưu tiên quá hạn lâu nhất (dueDate asc) và GIỚI HẠN mỗi phiên.
    const dueUserCards = await this.prisma.userCard.findMany({
      where: {
        userId,
        card: { deckId },
        level: { gte: 1 },
        skipped: false,
        dueDate: { lte: today },
      },
      include: { card: true },
      orderBy: { dueDate: 'asc' },
      take: MAX_DUE_PER_SESSION,
    });

    // Ngân sách thẻ mới: tính riêng cho từng deck (không chặn deck khác)
    const usedToday = await this.prisma.userCard.count({
      where: {
        userId,
        card: { deckId },
        firstSeenDate: today,
      },
    });
    const remaining = Math.max(0, cardsPerDay - usedToday);

    // New cards: cards trong deck chưa có user_card hoặc level=0
    const allDeckCardIds = await this.prisma.card.findMany({
      where: { deckId },
      select: { id: true },
      orderBy: { position: 'asc' },
    });
    const existingCardIds = new Set(
      (await this.prisma.userCard.findMany({
        where: { userId, card: { deckId }, level: { gte: 1 } },
        select: { cardId: true },
      })).map((uc) => uc.cardId),
    );

    const newCardIds = allDeckCardIds
      .map((c) => c.id)
      .filter((id) => !existingCardIds.has(id))
      .slice(0, remaining);

    const newCards = newCardIds.length > 0
      ? await this.prisma.card.findMany({
          where: { id: { in: newCardIds } },
          orderBy: { position: 'asc' },
        })
      : [];

    // Ghép: review trước, new sau, dedup
    const seen = new Set<string>();
    const queue: any[] = [];

    for (const uc of dueUserCards) {
      if (seen.has(uc.cardId)) continue;
      seen.add(uc.cardId);
      queue.push({
        cardId: uc.cardId,
        front: uc.card.front,
        back: uc.card.back,
        example: uc.card.example,
        level: uc.level,
        easeFactor: uc.easeFactor,
        dueDate: uc.dueDate,
        repetition: uc.repetition,
        forgotCount: uc.forgotCount,
        isNew: false,
      });
    }

    for (const card of newCards) {
      if (seen.has(card.id)) continue;
      seen.add(card.id);
      queue.push({
        cardId: card.id,
        front: card.front,
        back: card.back,
        example: card.example,
        level: 0,
        easeFactor: 2.5,
        dueDate: today,
        repetition: 0,
        forgotCount: 0,
        isNew: true,
      });
    }

    // Fallback: nếu queue rỗng (đã mastered tất cả, không có gì due)
    // → trả về toàn bộ cards trong deck để ôn lại
    if (queue.length === 0) {
      const allCards = await this.prisma.userCard.findMany({
        where: { userId, card: { deckId }, skipped: false, level: { gte: 1 } },
        include: { card: true },
        orderBy: { dueDate: 'asc' },
        take: MAX_DUE_PER_SESSION,
      });
      for (const uc of allCards) {
        queue.push({
          cardId: uc.cardId,
          front: uc.card.front,
          back: uc.card.back,
          example: uc.card.example,
          level: uc.level,
          easeFactor: uc.easeFactor,
          dueDate: uc.dueDate,
          repetition: uc.repetition,
          forgotCount: uc.forgotCount,
          isNew: false,
        });
      }
    }

    return {
      serverDate: today.toISOString().split('T')[0],
      remainingNewBudget: remaining,
      cards: queue,
      // Số thẻ đến hạn còn lại sau khi đã cắt theo trần phiên (backlog)
      dueRemaining: Math.max(0, dueTotal - dueUserCards.length),
      isReviewAll: queue.length > 0 && dueUserCards.length === 0 && newCardIds.length === 0,
    };
  }
}
