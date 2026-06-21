import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.service';

export interface UpdateSettingsDto {
  cardsPerDay?: number;
  companion?: string;
  timezone?: string;
}

@Injectable()
export class SettingsService {
  constructor(private prisma: PrismaService) {}

  async get(userId: string) {
    const [settings, user] = await Promise.all([
      this.prisma.userSetting.findUnique({ where: { userId } }),
      this.prisma.user.findUnique({ where: { id: userId }, select: { timezone: true } }),
    ]);
    return {
      cardsPerDay: settings?.cardsPerDay ?? 20,
      companion: settings?.companion ?? 'happy',
      timezone: user?.timezone ?? 'Asia/Ho_Chi_Minh',
    };
  }

  async update(userId: string, dto: UpdateSettingsDto) {
    const updates: any = {};
    if (dto.cardsPerDay !== undefined) updates.cardsPerDay = dto.cardsPerDay;
    if (dto.companion !== undefined) updates.companion = dto.companion;

    if (Object.keys(updates).length > 0) {
      await this.prisma.userSetting.upsert({
        where: { userId },
        update: updates,
        create: { userId, ...updates },
      });
    }

    if (dto.timezone !== undefined) {
      await this.prisma.user.update({
        where: { id: userId },
        data: { timezone: dto.timezone },
      });
    }

    return this.get(userId);
  }

  async getNotebook(userId: string) {
    // Lấy tất cả thẻ đã gặp (có user_card) và chưa bị skip
    // Ưu tiên: forgotCount cao → level thấp → mới gặp
    const cards = await this.prisma.userCard.findMany({
      where: { userId, skipped: false },
      include: { card: true },
      orderBy: [{ forgotCount: 'desc' }, { level: 'asc' }, { updatedAt: 'desc' }],
    });
    return cards.map((uc) => ({
      cardId: uc.cardId,
      front: uc.card.front,
      back: uc.card.back,
      example: uc.card.example,
      level: uc.level,
      forgotCount: uc.forgotCount,
      skipped: uc.skipped,
      dueDate: uc.dueDate?.toISOString() ?? new Date().toISOString(),
    }));
  }

  async batchUpdateSkipped(userId: string, entries: { cardId: string; skipped: boolean }[]) {
    await Promise.all(
      entries.map(({ cardId, skipped }) =>
        this.prisma.userCard.update({
          where: { userId_cardId: { userId, cardId } },
          data: { skipped },
        }),
      ),
    );
    return { updated: entries.length };
  }

  async skipCard(userId: string, cardId: string, skipped: boolean) {
    return this.prisma.userCard.upsert({
      where: { userId_cardId: { userId, cardId } },
      update: { skipped, version: { increment: 1 } },
      create: {
        userId,
        cardId,
        skipped,
        dueDate: new Date(),
      },
    });
  }
}
