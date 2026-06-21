/**
 * Port 1:1 từ level_srs.dart + review_service.dart.
 * SRS math chỉ tồn tại ở đây — client không tự tính.
 */

const LEVEL_INTERVALS = [0, 1, 3, 7, 14, 30]; // index 0 unused
const MAX_LEVEL = 5;

// Từ đã "thuộc lòng" (đang ở cấp tối đa) tiếp tục giãn interval thay vì kẹt ở 30 ngày.
const MATURE_GROWTH = 2.2;
const MAX_INTERVAL = 365;

// Thưởng quá hạn: nhớ được dù trễ → trí nhớ bền hơn ước lượng, kéo dài thêm.
const OVERDUE_CREDIT = 0.5;

// Nhiễu ngẫu nhiên ±10% để tránh các từ học cùng ngày dồn cục về sau.
const FUZZ_SPREAD = 0.2; // 0.9 .. 1.1
const FUZZ_MIN_INTERVAL = 3; // không fuzz interval ngắn (1-2 ngày)

export interface ReviewInput {
  level: number;
  easeFactor: number;
  repetition: number;
  forgotCount: number;
  firstSeenDate: Date | null;
  known: boolean;
  practiceMode: boolean;
  today: Date; // ngày đã cắt theo tz user (00:00 UTC)
  dueDate?: Date; // hạn cũ — để tính thưởng quá hạn
  interval?: number; // interval cũ — để giãn từ đã thuộc lòng
}

export interface ReviewOutput {
  level: number;
  easeFactor: number;
  interval: number;
  dueDate: Date;
  repetition: number;
  forgotCount: number;
  firstSeenDate: Date | null;
  repeatInSession: boolean;
}

function clamp(v: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, v));
}

function addDays(date: Date, days: number): Date {
  return new Date(date.getTime() + days * 86400 * 1000);
}

function diffDays(a: Date, b: Date): number {
  return Math.round((a.getTime() - b.getTime()) / 86400000);
}

/**
 * @param rng nguồn ngẫu nhiên cho fuzz. Mặc định trả 0.5 → KHÔNG jitter
 *   (giữ tính xác định cho test). Production truyền Math.random.
 */
export function applyReview(
  input: ReviewInput,
  rng: () => number = () => 0.5,
): ReviewOutput {
  const {
    level,
    easeFactor,
    repetition,
    forgotCount,
    firstSeenDate,
    known,
    practiceMode,
    today,
  } = input;
  const wasNew = level === 0;
  const prevInterval = input.interval ?? 0;
  const prevDueDate = input.dueDate ?? today;

  let newLevel: number;
  let newEF: number;
  let dueDate: Date;
  let repeatInSession: boolean;

  if (known) {
    const nextLevel = clamp(level + 1, 1, MAX_LEVEL);
    newEF = clamp(easeFactor + 0.1, 1.3, 3.0);
    newLevel = nextLevel;

    // Cơ sở interval: thang cố định cho cấp 1-4; từ đã ở cấp max thì giãn
    // tiếp từ interval cũ (30 → ~66 → ~145 → 365) thay vì kẹt 30 ngày.
    let adapted: number;
    if (level >= MAX_LEVEL) {
      const grown = Math.round(prevInterval * MATURE_GROWTH * (newEF / 2.5));
      adapted = clamp(Math.max(LEVEL_INTERVALS[MAX_LEVEL], grown), 1, MAX_INTERVAL);
    } else {
      const baseInterval = LEVEL_INTERVALS[nextLevel];
      adapted = clamp(
        Math.round((baseInterval * easeFactor) / 2.5),
        1,
        baseInterval * 3,
      );
    }

    // Thưởng quá hạn: nhớ được dù đã trễ → cộng một phần số ngày trễ.
    const daysLate = Math.max(0, diffDays(today, prevDueDate));
    if (daysLate > 0) {
      adapted = clamp(adapted + Math.round(daysLate * OVERDUE_CREDIT), 1, MAX_INTERVAL);
    }

    // Fuzz ±10% (chỉ cho interval đủ dài) để tránh dồn cục về sau.
    if (adapted >= FUZZ_MIN_INTERVAL) {
      const factor = 1 - FUZZ_SPREAD / 2 + rng() * FUZZ_SPREAD;
      adapted = clamp(Math.round(adapted * factor), 1, MAX_INTERVAL);
    }

    dueDate = addDays(today, adapted);
    repeatInSession = false;
  } else {
    newEF = clamp(easeFactor - 0.2, 1.3, 3.0);
    if (practiceMode) {
      // Ôn lại: sai chỉ hạ 1 cấp, nhẹ tay hơn
      newLevel = clamp(level - 1, 1, MAX_LEVEL);
    } else {
      newLevel = clamp(level - 2, 1, MAX_LEVEL);
    }
    dueDate = today;
    repeatInSession = true;
  }

  const interval = clamp(diffDays(dueDate, today), 0, MAX_INTERVAL);

  const newRepetition = known
    ? repetition + 1
    : practiceMode
      ? repetition
      : 0;

  const newForgotCount = known ? forgotCount : forgotCount + 1;

  // Đóng dấu firstSeenDate ngay lần đầu gặp từ — KỂ CẢ khi trả lời sai —
  // để từ mới bị sai vẫn được tính vào ngân sách từ mới trong ngày.
  const newFirstSeenDate =
    wasNew && firstSeenDate == null ? today : firstSeenDate;

  return {
    level: newLevel,
    easeFactor: newEF,
    interval,
    dueDate,
    repetition: newRepetition,
    forgotCount: newForgotCount,
    firstSeenDate: newFirstSeenDate,
    repeatInSession,
  };
}
