import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.service';

@Injectable()
export class SyncService {
  constructor(private prisma: PrismaService) {}

  /**
   * Pull delta: trả về tất cả user_cards có version > sinceVersion.
   * Client lưu version cao nhất để dùng làm `since` cho lần pull tiếp.
   */
  async pull(userId: string, sinceVersion: bigint) {
    const changed = await this.prisma.userCard.findMany({
      where: {
        userId,
        version: { gt: sinceVersion },
      },
      include: { card: true },
      orderBy: { version: 'asc' },
    });

    const maxVersion = changed.length > 0
      ? changed[changed.length - 1].version.toString()
      : sinceVersion.toString();

    return {
      maxVersion,
      userCards: changed.map((uc) => ({
        cardId: uc.cardId,
        front: uc.card.front,
        back: uc.card.back,
        example: uc.card.example,
        level: uc.level,
        easeFactor: uc.easeFactor,
        interval: uc.interval,
        dueDate: uc.dueDate,
        repetition: uc.repetition,
        forgotCount: uc.forgotCount,
        firstSeenDate: uc.firstSeenDate,
        skipped: uc.skipped,
        version: uc.version.toString(),
        updatedAt: uc.updatedAt,
      })),
    };
  }
}
