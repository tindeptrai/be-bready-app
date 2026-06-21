import dayjs from 'dayjs';
import utc from 'dayjs/plugin/utc';
import timezone from 'dayjs/plugin/timezone';

dayjs.extend(utc);
dayjs.extend(timezone);

/** Trả về "ngày hôm nay" theo timezone user, dưới dạng Date (00:00:00 UTC). */
export function todayInTz(tz: string): Date {
  const d = dayjs().tz(tz);
  return new Date(Date.UTC(d.year(), d.month(), d.date()));
}

/** Chuyển một Date (bất kỳ giờ) về Date đại diện ngày theo timezone user. */
export function toLocalDate(date: Date, tz: string): Date {
  const d = dayjs(date).tz(tz);
  return new Date(Date.UTC(d.year(), d.month(), d.date()));
}

/** Tính số ngày giữa hai Date (đã cắt theo ngày). */
export function diffDays(a: Date, b: Date): number {
  const msPerDay = 86400 * 1000;
  return Math.round((a.getTime() - b.getTime()) / msPerDay);
}

/** Cộng thêm [days] ngày vào một ngày. */
export function addDays(date: Date, days: number): Date {
  return new Date(date.getTime() + days * 86400 * 1000);
}
