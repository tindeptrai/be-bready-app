import { Injectable } from '@nestjs/common';
import { PrismaService } from '../common/prisma.service';
import { todayInTz, toLocalDate } from '../common/date.util';

@Injectable()
export class StatsService {
  constructor(private prisma: PrismaService) {}

  private async getUserTz(userId: string): Promise<string> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { timezone: true },
    });
    return user?.timezone ?? 'Asia/Ho_Chi_Minh';
  }

  async getToday(userId: string) {
    const tz = await this.getUserTz(userId);
    const today = todayInTz(tz);
    // Đếm số từ độc lập học hôm nay (không đếm lại khi cùng 1 từ review nhiều lần)
    const rows = await this.prisma.reviewLog.findMany({
      where: { userId, localDate: today },
      select: { cardId: true },
      distinct: ['cardId'],
    });
    return { date: today.toISOString().split('T')[0], count: rows.length };
  }

  async getStreak(userId: string) {
    const tz = await this.getUserTz(userId);
    const today = todayInTz(tz);

    const logs = await this.prisma.reviewLog.findMany({
      where: { userId },
      select: { localDate: true },
      distinct: ['localDate'],
      orderBy: { localDate: 'desc' },
    });

    if (logs.length === 0) return { streak: 0 };

    const dates = logs.map((l) => l.localDate.getTime());
    const todayMs = today.getTime();
    const yesterday = todayMs - 86400000;

    // Chuỗi đứt nếu ngày gần nhất không phải hôm nay hoặc hôm qua
    if (dates[0] < yesterday) return { streak: 0 };

    let count = 1;
    for (let i = 1; i < dates.length; i++) {
      const diff = (dates[i - 1] - dates[i]) / 86400000;
      if (Math.round(diff) === 1) {
        count++;
      } else {
        break;
      }
    }
    return { streak: count };
  }

  async getHeatmap(userId: string, year: number, month: number) {
    const tz = await this.getUserTz(userId);
    const startDate = new Date(Date.UTC(year, month - 1, 1));
    const endDate = new Date(Date.UTC(year, month, 1));

    const logs = await this.prisma.reviewLog.findMany({
      where: {
        userId,
        localDate: { gte: startDate, lt: endDate },
      },
      select: { localDate: true },
    });

    const heatmap: Record<string, number> = {};
    for (const log of logs) {
      const key = log.localDate.toISOString().split('T')[0];
      heatmap[key] = (heatmap[key] ?? 0) + 1;
    }
    return { year, month, heatmap };
  }

  async getLevelDistribution(userId: string) {
    const groups = await this.prisma.userCard.groupBy({
      by: ['level'],
      where: { userId, level: { gte: 1, lte: 5 } },
      _count: { level: true },
    });

    const dist = Array(5).fill(0);
    for (const g of groups) {
      dist[g.level - 1] = g._count.level;
    }
    return { distribution: dist };
  }
}
