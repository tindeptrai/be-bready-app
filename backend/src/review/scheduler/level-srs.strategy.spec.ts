import { applyReview } from './level-srs.strategy';

const TODAY = new Date('2026-06-21T00:00:00.000Z');

function base(overrides: Partial<Parameters<typeof applyReview>[0]> = {}) {
  return {
    level: 2,
    easeFactor: 2.5,
    repetition: 1,
    forgotCount: 0,
    firstSeenDate: TODAY,
    known: true,
    practiceMode: false,
    today: TODAY,
    ...overrides,
  };
}

describe('LevelSrsStrategy — port 1:1 từ Dart', () => {
  describe('known = true (Biết rồi)', () => {
    it('tăng level lên 3 (từ 2)', () => {
      const r = applyReview(base({ level: 2, known: true }));
      expect(r.level).toBe(3);
    });

    it('level 5 không vượt MAX', () => {
      const r = applyReview(base({ level: 5, known: true }));
      expect(r.level).toBe(5);
    });

    it('easeFactor tăng 0.1', () => {
      const r = applyReview(base({ easeFactor: 2.5 }));
      expect(r.easeFactor).toBeCloseTo(2.6);
    });

    it('easeFactor clamp max 3.0', () => {
      const r = applyReview(base({ easeFactor: 3.0 }));
      expect(r.easeFactor).toBeCloseTo(3.0);
    });

    it('repeatInSession = false', () => {
      const r = applyReview(base());
      expect(r.repeatInSession).toBe(false);
    });

    it('dueDate = today + interval tính adapted (level 3: base=7)', () => {
      // level 2 → 3, baseInterval=7, adapted=round(7*2.5/2.5)=7
      const r = applyReview(base({ level: 2, easeFactor: 2.5 }));
      const expected = new Date(TODAY.getTime() + 7 * 86400000);
      expect(r.dueDate.getTime()).toBe(expected.getTime());
    });

    it('firstSeenDate set khi wasNew (level 0 → 1)', () => {
      const r = applyReview(base({ level: 0, firstSeenDate: null }));
      expect(r.firstSeenDate).toEqual(TODAY);
    });

    it('repetition tăng 1', () => {
      const r = applyReview(base({ repetition: 3 }));
      expect(r.repetition).toBe(4);
    });
  });

  describe('known = false (Chưa thuộc)', () => {
    it('hạ 2 cấp (level 4 → 2)', () => {
      const r = applyReview(base({ level: 4, known: false }));
      expect(r.level).toBe(2);
    });

    it('không xuống dưới 1 (level 1 → 1)', () => {
      const r = applyReview(base({ level: 1, known: false }));
      expect(r.level).toBe(1);
    });

    it('level 0 → clamp về 1', () => {
      const r = applyReview(base({ level: 0, known: false }));
      expect(r.level).toBe(1);
    });

    it('easeFactor giảm 0.2', () => {
      const r = applyReview(base({ easeFactor: 2.5, known: false }));
      expect(r.easeFactor).toBeCloseTo(2.3);
    });

    it('easeFactor clamp min 1.3', () => {
      const r = applyReview(base({ easeFactor: 1.3, known: false }));
      expect(r.easeFactor).toBeCloseTo(1.3);
    });

    it('repeatInSession = true', () => {
      const r = applyReview(base({ known: false }));
      expect(r.repeatInSession).toBe(true);
    });

    it('dueDate = today (đến hạn ngay)', () => {
      const r = applyReview(base({ known: false }));
      expect(r.dueDate.getTime()).toBe(TODAY.getTime());
    });

    it('forgotCount tăng 1', () => {
      const r = applyReview(base({ forgotCount: 2, known: false }));
      expect(r.forgotCount).toBe(3);
    });

    it('repetition reset về 0 khi không practiceMode', () => {
      const r = applyReview(base({ repetition: 5, known: false, practiceMode: false }));
      expect(r.repetition).toBe(0);
    });
  });

  describe('practiceMode = true (Ôn lại — nhẹ tay)', () => {
    it('sai chỉ hạ 1 cấp (level 4 → 3)', () => {
      const r = applyReview(base({ level: 4, known: false, practiceMode: true }));
      expect(r.level).toBe(3);
    });

    it('repetition KHÔNG reset khi sai ở practiceMode', () => {
      const r = applyReview(base({ repetition: 5, known: false, practiceMode: true }));
      expect(r.repetition).toBe(5);
    });
  });

  describe('từ đã thuộc lòng (cấp max) — giãn interval tiếp', () => {
    it('cấp 5 + interval cũ 30 → giãn > 30 ngày (không kẹt 30)', () => {
      const r = applyReview(base({ level: 5, known: true, interval: 30, easeFactor: 2.5 }));
      expect(r.level).toBe(5);
      // 30 * 2.2 * (2.6/2.5) ≈ 68
      expect(r.interval).toBeGreaterThan(30);
      expect(r.interval).toBeLessThanOrEqual(365);
    });

    it('không vượt trần 365 ngày', () => {
      const r = applyReview(base({ level: 5, known: true, interval: 300, easeFactor: 3.0 }));
      expect(r.interval).toBeLessThanOrEqual(365);
    });
  });

  describe('thưởng quá hạn (overdue credit)', () => {
    it('nhớ được dù trễ 20 ngày → interval dài hơn bình thường', () => {
      const late = new Date(TODAY.getTime() - 20 * 86400000); // hạn cũ 20 ngày trước
      const normal = applyReview(base({ level: 2, known: true, easeFactor: 2.5 }));
      const overdue = applyReview(
        base({ level: 2, known: true, easeFactor: 2.5, dueDate: late }),
      );
      expect(overdue.interval).toBeGreaterThan(normal.interval);
    });
  });

  describe('fuzz', () => {
    it('rng mặc định (0.5) → KHÔNG đổi interval (xác định)', () => {
      const r = applyReview(base({ level: 2, easeFactor: 2.5 }));
      expect(r.interval).toBe(7);
    });

    it('rng=0 → fuzz giảm ~10%; rng=1 → tăng ~10%', () => {
      const lo = applyReview(base({ level: 4, easeFactor: 2.5 }), () => 0); // base 30
      const hi = applyReview(base({ level: 4, easeFactor: 2.5 }), () => 1);
      expect(lo.interval).toBeLessThan(hi.interval);
      expect(lo.interval).toBeGreaterThanOrEqual(26); // ~27
      expect(hi.interval).toBeLessThanOrEqual(34); // ~33
    });
  });

  describe('firstSeenDate đóng dấu cả khi sai từ mới', () => {
    it('từ mới (level 0) trả lời SAI vẫn set firstSeenDate = today', () => {
      const r = applyReview(base({ level: 0, known: false, firstSeenDate: null }));
      expect(r.firstSeenDate).toEqual(TODAY);
    });
  });

  describe('edge cases', () => {
    it('EF=2.5, level 1 → 2, baseInterval=3, adapted=3', () => {
      const r = applyReview(base({ level: 1, easeFactor: 2.5 }));
      expect(r.level).toBe(2);
      expect(r.interval).toBe(3);
    });

    it('EF=1.3 (khó), level 2 → 3, baseInterval=7, adapted clamp >= 1', () => {
      const r = applyReview(base({ level: 2, easeFactor: 1.3 }));
      expect(r.interval).toBeGreaterThanOrEqual(1);
    });

    it('EF=3.0 (dễ), adapted không vượt baseInterval*3', () => {
      const r = applyReview(base({ level: 2, easeFactor: 3.0 }));
      // baseInterval cho level 3 = 7, max adapted = 21
      expect(r.interval).toBeLessThanOrEqual(21);
    });
  });
});
