# Thiết kế Backend cho EnglishApp (MochiVocab-style SRS)

> Quyết định đã chốt: **Node + TypeScript + Postgres**, **REST**, **Hybrid offline (cache + queue)**, **port nguyên thuật toán hiện tại**.

Tài liệu này mô tả: (1) kiến trúc & module, (2) schema DB, (3) luồng thuật toán review (port 1:1 từ Dart), (4) API tập trung vào learning logic, (5) phân chia backend/frontend trong mô hình hybrid, (6) các lỗi thiết kế cần tránh.

---

## 0. Nguyên tắc nền tảng (Hybrid = cache + queue)

Trong 3 lựa chọn offline, ta chọn **C — Hybrid**. Điều cốt lõi cần khắc cốt ghi tâm:

- **SRS math chỉ tồn tại ở backend.** Client KHÔNG được tự tính `level`, `dueDate`, `easeFactor`, `interval`. Nếu client tính lại → hai bên phân kỳ (đây chính là cái bẫy của phương án A).
- **Vòng lặp trong-phiên (in-session) chỉ phụ thuộc `known` / `not-known`** — thứ mà client tự biết. Nhờ vậy người dùng vẫn học offline trọn vẹn một phiên, chỉ có phần *lưu lịch ôn lâu dài* mới bị hoãn rồi đồng bộ sau.
- **Client cache sẵn N thẻ đến hạn + xếp hàng (queue) các câu trả lời offline**, rồi flush lên server theo thứ tự thời gian khi có mạng. Server là nguồn chân lý.

Một quan sát quan trọng làm hybrid khả thi: `repeatInSession = !known`. Client suy ra được điều này mà không cần SRS math → vòng học 3 phase (flashcard → spellListen → letterFill) chạy hoàn toàn local; còn `level/dueDate/EF` để server tính khi sync.

---

## 1. Kiến trúc & Module

**Stack đề xuất:** NestJS (cấu trúc module rõ ràng, DI tốt cho việc tách `SchedulerStrategy`) + Prisma + PostgreSQL. (Fastify thuần cũng được nhưng NestJS hợp với domain nhiều module như thế này.)

```
backend/
  src/
    auth/            # đăng ký/đăng nhập, JWT, quản lý device (cho sync)
    catalog/         # nội dung dùng chung: courses, decks, cards (front/back/example)
    progress/        # trạng thái SRS theo user: user_cards
    review/          # ENGINE SRS + endpoint apply review + ghi review_logs
      scheduler/     # SchedulerStrategy (LevelSrsStrategy = port 1:1; cổng để cắm FSRS sau)
    study/           # chọn hàng đợi học (due + new trong ngân sách ngày)
    stats/           # streak, heatmap, đếm hôm nay, phân bố level
    sync/            # pull thay đổi (delta) + push hàng đợi câu trả lời
    settings/        # cardsPerDay, companion, timezone
    common/          # date-truncate theo timezone, idempotency, guards
```

**Vì sao tách `catalog` (nội dung) khỏi `progress` (trạng thái user)?**
Trong app Hive hiện tại, một `Flashcard` trộn lẫn *nội dung* (`front/back/example`) và *trạng thái học* (`level/dueDate/EF/...`). Lên backend đa người dùng, nội dung là dùng chung (một bộ từ, nhiều người học), trạng thái là riêng từng user. Tách ra là bắt buộc để không nhân bản nội dung cho mỗi user.

> Dù chốt "port nguyên thuật toán", vẫn nên gói nó sau một interface `SchedulerStrategy` (1 file `LevelSrsStrategy`). Không phát sinh phức tạp đáng kể mà mở sẵn cửa cho FSRS/AI sau này. Ghi `algorithm_version` vào mỗi review log.

---

## 2. Schema Database (PostgreSQL)

```sql
-- Người dùng & thiết bị
users(
  id            uuid PK,
  email         text UNIQUE,
  password_hash text,
  timezone      text NOT NULL DEFAULT 'Asia/Ho_Chi_Minh',  -- QUAN TRỌNG cho streak/budget
  created_at    timestamptz
)

devices(                    -- để debug sync, có thể bỏ ở v1
  id uuid PK, user_id uuid FK, last_sync_at timestamptz
)

-- NỘI DUNG (dùng chung)
courses(id uuid PK, name text, description text, created_at timestamptz)

decks(
  id uuid PK, course_id uuid FK NULL, name text,
  description text, category text DEFAULT 'Uncategorized', created_at timestamptz
)

cards(                      -- = phần "nội dung" của Flashcard Hive
  id uuid PK, deck_id uuid FK,
  front text, back text, example text DEFAULT '',
  position int             -- giữ thứ tự để "lấy N thẻ mới đầu tiên"
)

-- TRẠNG THÁI SRS THEO USER (= phần "trạng thái" của Flashcard Hive)
user_cards(
  user_id        uuid FK,
  card_id        uuid FK,
  level          int     NOT NULL DEFAULT 0,    -- 0..5
  ease_factor    double  NOT NULL DEFAULT 2.5,  -- clamp 1.3..3.0
  interval       int     NOT NULL DEFAULT 1,
  due_date       date    NOT NULL,              -- LƯU DẠNG date (đã truncate theo tz user)
  repetition     int     NOT NULL DEFAULT 0,
  forgot_count   int     NOT NULL DEFAULT 0,
  first_seen_date date   NULL,                  -- ngày level 0→1, dùng cho ngân sách ngày
  skipped        boolean NOT NULL DEFAULT false,
  updated_at     timestamptz NOT NULL,
  version        bigint  NOT NULL DEFAULT 0,    -- tăng mỗi lần đổi, phục vụ sync delta
  PRIMARY KEY (user_id, card_id)
)
-- Index phục vụ chọn hàng đợi due nhanh:
CREATE INDEX ON user_cards (user_id, due_date) WHERE level >= 1 AND skipped = false;

-- NHẬT KÝ ÔN (cho streak/heatmap + idempotency)
review_logs(
  id              uuid PK,
  user_id         uuid FK,
  card_id         uuid FK,
  reviewed_at     timestamptz NOT NULL,
  local_date      date NOT NULL,               -- ngày theo tz user (cho streak/heatmap)
  quality         smallint NOT NULL,           -- known?5:1 (giữ nguyên quy ước hiện tại)
  client_event_id uuid NOT NULL,               -- chống double-submit khi flush queue
  algorithm_version text NOT NULL DEFAULT 'level-srs-v1',
  UNIQUE (user_id, client_event_id)            -- KHÓA IDEMPOTENCY
)

user_settings(
  user_id uuid PK FK,
  cards_per_day int NOT NULL DEFAULT 20,
  companion text NOT NULL DEFAULT 'happy'
)
```

**Ghi chú thiết kế schema:**
- `due_date` lưu kiểu `date` (không phải timestamp) để khớp đúng hành vi hiện tại (`DateTime(y,m,d)` — đã cắt giờ).
- `first_seen_date` + `local_date` là kiểu `date` tính theo **timezone của user**, không phải UTC (xem §6 lỗi #1).
- `version`/`updated_at` để client pull delta (chỉ tải thẻ thay đổi từ lần sync trước).

---

## 3. Luồng thuật toán Review (port 1:1 từ `level_srs.dart` + `review_service.dart`)

Đây là phần "logic cần đưa lên backend". Port **nguyên văn**, đặt trong `review/scheduler/level-srs.strategy.ts`.

### 3.1 Hằng số
```ts
const LEVEL_INTERVALS = [0, 1, 3, 7, 14, 30]; // index 0 không dùng
const MAX_LEVEL = 5;
```

### 3.2 Hàm thuần `reviewWord` (tương đương `reviewWord` Dart)
```
input: { level, known, easeFactor=2.5, today (date theo tz user) }

if (known):
  newLevel    = clamp(level + 1, 1, 5)
  baseInt     = LEVEL_INTERVALS[newLevel]
  adapted     = clamp( round(baseInt * easeFactor / 2.5), 1, baseInt * 3 )
  newEF       = clamp(easeFactor + 0.1, 1.3, 3.0)
  dueDate     = today + adapted (ngày)
  repeatInSession = false
else:                       # "Chưa thuộc"
  newEF       = clamp(easeFactor - 0.2, 1.3, 3.0)
  newLevel    = clamp(level - 2, 1, 5)    # hạ 2 cấp (không cứng về 1)
  dueDate     = today                     # đến hạn ngay hôm nay
  repeatInSession = true
```

### 3.3 `applyReview` (tương đương `ReviewService.applyReview` — phần mutate state)
```
wasNew = (level == 0)
r = reviewWord(level, known, easeFactor, today)

# practiceMode (màn "Ôn lại") nhẹ tay hơn: sai chỉ hạ 1 cấp
newLevel = (!known && practiceMode) ? clamp(level - 1, 1, 5) : r.newLevel

user_card.level        = newLevel
user_card.ease_factor  = r.newEF
user_card.interval     = clamp( (r.dueDate - today) tính theo ngày, 0, 365 )
user_card.repetition   = known ? repetition + 1 : (practiceMode ? repetition : 0)
user_card.due_date     = r.dueDate
user_card.forgot_count = known ? forgot_count : forgot_count + 1
if (wasNew && known && first_seen_date == null):
    first_seen_date = today      # khởi điểm ngân sách thẻ mới

ghi review_logs(quality = known ? 5 : 1, local_date = today, client_event_id, version++)
return { userCard, repeatInSession: r.repeatInSession }
```

> **Lưu ý port chuẩn xác:** ở Dart, `interval` được tính bằng `dueDate.difference(now)` với `now` còn cả giờ → dễ lệch ±1 ngày. Lên backend ta cắt cả hai về `date` theo tz user rồi trừ → khử off-by-one. Hành vi "đúng theo ý đồ" được giữ, chỉ bỏ bug giờ-giấc.

### 3.4 Ngân sách thẻ mới hàng ngày (port `newCardsIntroducedToday` + `getDueCards`)
```
usedToday  = COUNT(user_cards WHERE user_id=? AND first_seen_date = today_in_user_tz)
remaining  = clamp(cardsPerDay - usedToday, 0, cardsPerDay)

review = user_cards WHERE level>=1 AND skipped=false AND due_date <= today   # đến hạn
new    = cards chưa có user_card hoặc level=0, theo `position`, LIMIT remaining
queue  = dedup([...review, ...new])   # review trước, new sau (giữ nguyên thứ tự hiện tại)
```
Ngân sách là **TOÀN CỤC theo ngày** (mọi deck), đúng như hiện tại — tính ở server, atomic.

### 3.5 Streak (port `StatsRepository.streak`)
```
dates = DISTINCT local_date FROM review_logs WHERE user_id=? ORDER BY desc
if dates rỗng → 0
if dates[0] < (today - 1 ngày) → 0          # đứt chuỗi
đếm số ngày liên tiếp lùi dần (diff == 1 ngày) → streak
```
Tất cả so sánh ngày dùng `local_date` (đã theo tz user).

---

## 4. REST API (tập trung vào learning logic)

Quy ước: JWT bearer; mọi endpoint ngầm gắn `user_id`.

### 4.1 Vòng học cốt lõi

**`GET /study/queue?deckId=<id>`** — lấy hàng đợi phiên học
- Server tính ngân sách + chọn due/new (§3.4), trả về **nội dung thẻ + trạng thái user_card** đã ghép sẵn.
- Response:
```json
{
  "serverDate": "2026-06-21",
  "remainingNewBudget": 12,
  "cards": [
    { "cardId":"...", "front":"...", "back":"...", "example":"...",
      "level":2, "easeFactor":2.6, "dueDate":"2026-06-21", "isNew":false }
  ]
}
```

**`POST /reviews`** — endpoint **DUY NHẤT** áp dụng kết quả ôn (dùng cho cả online 1-câu lẫn flush queue offline). Luôn là **batch**.
```json
{ "events": [
  { "clientEventId":"uuid", "cardId":"...", "known":false,
    "practiceMode":false, "answeredAt":"2026-06-21T09:30:00+07:00" }
]}
```
- Server **sắp xếp theo `answeredAt`**, áp dụng tuần tự per-card (§3.3), **idempotent theo `clientEventId`** (đã xử lý thì bỏ qua, không mutate lại).
- Response trả trạng thái mới + cờ điều khiển in-session:
```json
{ "results": [
  { "clientEventId":"uuid", "cardId":"...",
    "userCard": { "level":1, "easeFactor":2.3, "dueDate":"2026-06-21", "forgotCount":3 },
    "repeatInSession": true }
]}
```

### 4.2 Sync (hybrid)

- **`GET /sync/pull?since=<version|timestamp>`** → trả `user_cards` thay đổi + `settings` (delta) để client refresh cache offline.
- **`POST /sync/push`** → alias/cùng cơ chế `POST /reviews` cho hàng đợi đã tích lũy offline (idempotent). Có thể gộp làm một.

### 4.3 Phụ trợ
- `GET /courses`, `GET /decks?courseId=`, `GET /decks/:id/cards` — catalog.
- `GET /stats/streak`, `GET /stats/heatmap?year=&month=`, `GET /stats/today`, `GET /stats/level-distribution`.
- `PATCH /user-cards/:cardId` `{ skipped: true }` — bỏ chọn ôn tập (port cờ `skipped`).
- `GET /notebook` — từ `forgot_count > 0 AND !skipped`, sort theo `forgot_count` desc (port `notebookProvider`).
- `GET /settings`, `PUT /settings` `{ cardsPerDay, companion }`.

---

## 5. Phân chia Backend / Frontend (mô hình hybrid)

| Trách nhiệm | Backend | Frontend (Flutter) |
|---|---|---|
| SRS math (`level/EF/interval/dueDate`) | ✅ nguồn chân lý duy nhất | ❌ không bao giờ tự tính |
| Chọn due + ngân sách thẻ mới/ngày | ✅ atomic, theo tz user | nhận kết quả, cache lại |
| Ghi `review_logs`, idempotency, streak | ✅ | gửi `clientEventId` |
| Vòng lặp in-session (repeat khi sai, cap 3) | trả cờ `repeatInSession` | ✅ điều phối hàng đợi phiên |
| 3 phase drill (flashcard → spellListen → letterFill) | — | ✅ thuần UX/validation local |
| TTS, animation, mascot, overlay | — | ✅ |
| Cache N thẻ đến hạn + queue offline + replay | — | ✅ |
| Optimistic UI | — | ✅ (hiển thị thẻ kế tiếp ngay) |

**Luồng trả lời (online):** optimistic chuyển thẻ kế → `POST /reviews` (batch 1) → nhận `userCard` chính thức → cập nhật cache.

**Luồng offline:** đẩy `{clientEventId=uuid, cardId, known, practiceMode, answeredAt}` vào queue local. Vòng học vẫn chạy nhờ `repeatInSession = !known` (client tự suy ra). Khi có mạng: `POST /reviews` cả queue theo thứ tự `answeredAt` → nhận trạng thái chính thức → ghi đè cache.

**Quyết định cần chốt khi code (gating drill):** trong code Dart hiện tại, `shouldDrill = card.repetition > 0 || card.forgotCount >= 1` được kiểm tra **sau** khi `applyReview` đã mutate (`repetition` về 0, `forgotCount` +1) → trên thực tế **luôn = true** với câu sai. Ý đồ comment ("giảm ma sát cho người mới") không khớp hành vi thật. Khi port: client tự quyết drill dựa trên trạng thái **trước khi** áp review (server có thể trả kèm `prevRepetition/prevForgotCount`), hoặc giữ nguyên hành vi "luôn drill khi sai". → Đây là 1 quyết định nhỏ cần xác nhận, không phải bug chặn.

---

## 6. Các lỗi thiết kế cần tránh

1. **Timezone (nguy hiểm nhất).** `streak`, ngân sách thẻ mới, `first_seen_date == today` đều dựa trên khái niệm "hôm nay". Nếu cắt ngày theo UTC, người dùng VN học lúc 23:00 sẽ bị sai ngày → đứt streak oan, ngân sách reset lệch. → **Lưu `timezone` trong `users`, mọi phép cắt ngày dùng tz user** (`local_date`, `first_seen_date`, `due_date`).

2. **Idempotency của queue.** Flush offline có thể gửi lại cùng một câu trả lời (mất mạng giữa chừng, retry). Áp `applyReview` hai lần sẽ làm `level/forgotCount` sai. → `UNIQUE(user_id, client_event_id)`; nếu trùng thì trả về kết quả đã lưu, **không mutate lại**.

3. **Thứ tự áp dụng path-dependent.** Một thẻ có thể bị trả lời nhiều lần trong một phiên (lặp khi sai). `level` phụ thuộc thứ tự. → Server **sắp theo `answeredAt`** và áp tuần tự per-card; không xử lý song song trên cùng card.

4. **Đừng nhân đôi SRS math ra client** (cạm bẫy phương án A). Client chỉ "echo" kết quả server. Nếu client tự đoán `dueDate` để hiển thị, phải đánh dấu rõ là *tạm tính* và luôn ghi đè bằng giá trị server.

5. **Race ngân sách thẻ mới giữa nhiều thiết bị.** Ngân sách toàn cục/ngày; hai device cùng giới thiệu thẻ mới có thể vượt hạn mức. → Set `first_seen_date` **atomic** ở server lúc áp review; tính `remaining` tại thời điểm `/study/queue` và lúc push, không tin con số client.

6. **Cache đến hạn bị cũ.** Thẻ trong cache có thể đã được học/►`skipped` ở thiết bị khác. → Pull delta theo `version` trước mỗi phiên; reconcile khi push (server thắng).

7. **Bug giờ-giấc của `interval`.** `dueDate.difference(now).inDays` ở Dart lệch theo giờ trong ngày. → Khi port, cắt cả hai về `date` theo tz user rồi trừ.

8. **Đừng coi `interval` là nguồn chân lý.** `interval` chỉ là dẫn xuất từ `due_date - today`. Giữ `due_date` là authoritative; `interval` chỉ để hiển thị/tham khảo.

9. **Khóa cứng `quality = 5/1`.** Hiện log chỉ nhị phân known/not-known. Giữ nguyên cho v1, nhưng để cột `quality smallint` + `algorithm_version` để sau này nâng cấp (Hard/Good/Easy hoặc FSRS) không phải migrate phá vỡ.

10. **Cô lập scheduler.** Đặt toàn bộ math sau `SchedulerStrategy`. Port `LevelSrsStrategy` y nguyên hôm nay; mai cắm `FsrsStrategy` mà không đụng `review/study` controller.

---

## 7. Thứ tự triển khai đề xuất

1. Scaffold NestJS + Prisma + Postgres; migrate schema §2.
2. `catalog` + seed dữ liệu (import từ Hive hiện có → courses/decks/cards).
3. `auth` (JWT) + `user_settings` + `timezone`.
4. `review/scheduler/LevelSrsStrategy` (port §3) + **unit test đối chiếu 1:1 với test Dart hiện có** (đây là lưới an toàn quan trọng nhất).
5. `study/queue` (ngân sách + chọn due) + `POST /reviews` (batch, idempotent, sort theo answeredAt).
6. `stats` (streak/heatmap/today/level-distribution).
7. `sync/pull` (delta theo version).
8. Flutter: tầng repository gọi API + cache (Hive làm cache) + queue offline + replay; bỏ `ReviewService`/`level_srs` khỏi đường ghi (chỉ giữ để hiển thị tạm nếu cần).
