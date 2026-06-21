import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.service';
import { toLocalDate } from '../common/date.util';
import { applyReview } from './scheduler/level-srs.strategy';
import { ReviewEventDto } from './review.dto';

@Injectable()
export class ReviewService {
  constructor(private prisma: PrismaService) {}

  async submitReviews(userId: string, events: ReviewEventDto[]) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { timezone: true },
    });
    const tz = user?.timezone ?? 'Asia/Ho_Chi_Minh';

    // Sắp xếp theo answeredAt để áp dụng đúng thứ tự
    const sorted = [...events].sort(
      (a, b) => new Date(a.answeredAt).getTime() - new Date(b.answeredAt).getTime(),
    );

    const results: any[] = [];
    for (const event of sorted) {
      const result = await this.applyOne(userId, event, tz);
      results.push(result);
    }
    return { results };
  }

  private async applyOne(userId: string, event: ReviewEventDto, tz: string) {
    const { clientEventId, cardId, known, practiceMode = false, answeredAt } = event;

    // Idempotency: nếu đã xử lý, trả kết quả cũ, không mutate
    const existing = await this.prisma.reviewLog.findUnique({
      where: { userId_clientEventId: { userId, clientEventId } },
    });
    if (existing) {
      const uc = await this.prisma.userCard.findUnique({
        where: { userId_cardId: { userId, cardId } },
      });
      return {
        clientEventId,
        cardId,
        userCard: uc
          ? {
              level: uc.level,
              easeFactor: uc.easeFactor,
              interval: uc.interval,
              dueDate: uc.dueDate,
              repetition: uc.repetition,
              forgotCount: uc.forgotCount,
              version: uc.version.toString(),
            }
          : null,
        repeatInSession: false,
      };
    }

    const today = toLocalDate(new Date(answeredAt), tz);

    // Kiểm tra card tồn tại trước khi tạo user_card
    const cardExists = await this.prisma.card.findUnique({ where: { id: cardId }, select: { id: true } });
    if (!cardExists) {
      return { clientEventId, cardId, userCard: null, repeatInSession: false, skipped: true };
    }

    // Lấy hoặc tạo mới user_card
    let uc = await this.prisma.userCard.findUnique({
      where: { userId_cardId: { userId, cardId } },
    });
    if (!uc) {
      uc = await this.prisma.userCard.create({
        data: {
          userId,
          cardId,
          dueDate: today,
        },
      });
    }

    const output = applyReview(
      {
        level: uc.level,
        easeFactor: uc.easeFactor,
        repetition: uc.repetition,
        forgotCount: uc.forgotCount,
        firstSeenDate: uc.firstSeenDate,
        known,
        practiceMode,
        today,
        dueDate: uc.dueDate, // để tính thưởng quá hạn
        interval: uc.interval, // để giãn từ đã thuộc lòng
      },
      Math.random, // bật fuzz ±10% ở production
    );

    const [updatedCard] = await this.prisma.$transaction([
      this.prisma.userCard.update({
        where: { userId_cardId: { userId, cardId } },
        data: {
          level: output.level,
          easeFactor: output.easeFactor,
          interval: output.interval,
          dueDate: output.dueDate,
          repetition: output.repetition,
          forgotCount: output.forgotCount,
          firstSeenDate: output.firstSeenDate,
          version: { increment: 1 },
        },
      }),
      this.prisma.reviewLog.create({
        data: {
          userId,
          cardId,
          reviewedAt: new Date(answeredAt),
          localDate: today,
          quality: known ? 5 : 1,
          clientEventId,
          algorithmVersion: 'level-srs-v1',
        },
      }),
    ]);

    return {
      clientEventId,
      cardId,
      userCard: {
        level: updatedCard.level,
        easeFactor: updatedCard.easeFactor,
        interval: updatedCard.interval,
        dueDate: updatedCard.dueDate,
        repetition: updatedCard.repetition,
        forgotCount: updatedCard.forgotCount,
        version: updatedCard.version.toString(),
      },
      repeatInSession: output.repeatInSession,
    };
  }
}
