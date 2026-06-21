import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '@prisma/client';
import { Pool } from 'pg';

// Picsum Photos: ảnh chất lượng cao, seed theo từ → cùng từ luôn ra cùng ảnh
const img = (word: string) =>
  `https://picsum.photos/seed/${encodeURIComponent(word)}/400/300.jpg`;

interface Word { w: string; m: string; e: string; img: string }
interface Deck { id: string; name: string; cat: string; words: Word[] }
interface Course { id: string; name: string; desc: string; decks: Deck[] }

const courses: Course[] = [
  // ─── Tiếng Anh cho IT ─────────────────────────────────────────────────────
  {
    id: 'seed-course-0002',
    name: 'Tiếng Anh cho IT',
    desc: 'Từ vựng chuyên ngành lập trình, hạ tầng và DevOps',
    decks: [
      {
        id: 'seed-deck-0101',
        name: 'Lập trình cơ bản',
        cat: 'Technology',
        words: [
          { w: 'algorithm',    m: 'thuật toán',          e: 'A sorting algorithm arranges data in order.',          img: img('algorithm') },
          { w: 'variable',     m: 'biến',                e: 'Declare a variable before using it in the program.',   img: img('variable') },
          { w: 'function',     m: 'hàm',                 e: 'This function returns the sum of two numbers.',        img: img('function') },
          { w: 'loop',         m: 'vòng lặp',            e: 'The loop runs until the condition is false.',          img: img('loop') },
          { w: 'array',        m: 'mảng',                e: 'An array stores multiple values in one variable.',     img: img('array') },
          { w: 'string',       m: 'chuỗi ký tự',         e: 'A string is a sequence of characters.',               img: img('string') },
          { w: 'boolean',      m: 'kiểu logic',          e: 'A boolean can be either true or false.',              img: img('boolean') },
          { w: 'class',        m: 'lớp (OOP)',           e: 'A class is a blueprint for creating objects.',        img: img('class') },
          { w: 'debug',        m: 'gỡ lỗi',              e: 'She spent two hours to debug the program.',           img: img('debug') },
          { w: 'compile',      m: 'biên dịch',           e: 'Compile the code before running the application.',    img: img('compile') },
        ],
      },
      {
        id: 'seed-deck-0102',
        name: 'Hạ tầng & Mạng',
        cat: 'Technology',
        words: [
          { w: 'server',       m: 'máy chủ',             e: 'The server handles thousands of requests per second.', img: img('server') },
          { w: 'database',     m: 'cơ sở dữ liệu',       e: 'All user data is stored in a database.',              img: img('database') },
          { w: 'cloud',        m: 'điện toán đám mây',   e: 'We migrated our app to the cloud last year.',         img: img('cloud') },
          { w: 'API',          m: 'giao diện lập trình', e: 'The API allows two apps to communicate.',             img: img('API') },
          { w: 'firewall',     m: 'tường lửa',           e: 'A firewall protects the network from attacks.',       img: img('firewall') },
          { w: 'bandwidth',    m: 'băng thông',          e: 'High bandwidth allows faster data transfer.',         img: img('bandwidth') },
          { w: 'encryption',   m: 'mã hóa',              e: 'Encryption keeps your data safe from hackers.',      img: img('encryption') },
          { w: 'backup',       m: 'sao lưu',             e: 'Always backup your files before an update.',         img: img('backup') },
          { w: 'latency',      m: 'độ trễ',              e: 'Low latency is critical for online gaming.',         img: img('latency') },
          { w: 'VPN',          m: 'mạng riêng ảo',       e: 'Use a VPN to secure your internet connection.',      img: img('VPN') },
        ],
      },
      {
        id: 'seed-deck-0103',
        name: 'Git & DevOps',
        cat: 'Technology',
        words: [
          { w: 'repository',   m: 'kho lưu trữ mã nguồn', e: 'Clone the repository to your local machine.',      img: img('repository') },
          { w: 'commit',       m: 'lưu thay đổi',         e: 'Commit your changes with a clear message.',        img: img('commit') },
          { w: 'branch',       m: 'nhánh',                e: 'Create a new branch for each feature.',            img: img('branch') },
          { w: 'merge',        m: 'hợp nhất',             e: 'Merge the feature branch into main.',              img: img('merge') },
          { w: 'pull request', m: 'yêu cầu kéo code',    e: 'Open a pull request for code review.',             img: img('pull-request') },
          { w: 'pipeline',     m: 'đường ống CI/CD',      e: 'The pipeline runs tests on every commit.',         img: img('pipeline') },
          { w: 'container',    m: 'bộ chứa (Docker)',     e: 'Run the app in a Docker container.',               img: img('container') },
          { w: 'deploy',       m: 'triển khai',           e: 'Deploy the new version to production.',            img: img('deploy') },
          { w: 'rollback',     m: 'hoàn nguyên',          e: 'Rollback to the previous version if it fails.',   img: img('rollback') },
          { w: 'monitoring',   m: 'giám sát hệ thống',   e: 'Monitoring tools alert you when something breaks.', img: img('monitoring') },
        ],
      },
    ],
  },

  // ─── Tiếng Anh du lịch ────────────────────────────────────────────────────
  {
    id: 'seed-course-0003',
    name: 'Tiếng Anh du lịch',
    desc: 'Từ vựng cho sân bay, khách sạn và tham quan',
    decks: [
      {
        id: 'seed-deck-0111',
        name: 'Sân bay & Di chuyển',
        cat: 'Travel',
        words: [
          { w: 'passport',       m: 'hộ chiếu',           e: 'Keep your passport safe while travelling.',         img: img('passport') },
          { w: 'boarding pass',  m: 'thẻ lên máy bay',    e: 'Show your boarding pass at the gate.',             img: img('boarding-pass') },
          { w: 'luggage',        m: 'hành lý',            e: 'Pack your luggage the night before.',              img: img('luggage') },
          { w: 'customs',        m: 'hải quan',           e: 'Declare items at customs when you arrive.',        img: img('customs') },
          { w: 'departure',      m: 'khởi hành',          e: 'Check the departure time on your ticket.',         img: img('departure') },
          { w: 'arrival',        m: 'đến nơi',            e: 'We waited at the arrival hall for our friends.',   img: img('arrival') },
          { w: 'check-in',       m: 'làm thủ tục',        e: 'Online check-in saves time at the airport.',      img: img('check-in') },
          { w: 'layover',        m: 'chuyến tiếp',        e: 'We have a 3-hour layover in Singapore.',           img: img('layover') },
          { w: 'immigration',    m: 'nhập cảnh',          e: 'Queue at immigration to get your passport stamped.', img: img('immigration') },
          { w: 'terminal',       m: 'nhà ga sân bay',     e: 'The flight departs from Terminal 2.',              img: img('terminal') },
        ],
      },
      {
        id: 'seed-deck-0112',
        name: 'Khách sạn & Lưu trú',
        cat: 'Travel',
        words: [
          { w: 'reservation',    m: 'đặt phòng trước',    e: 'Make a reservation at least a week in advance.',   img: img('reservation') },
          { w: 'receptionist',   m: 'lễ tân',             e: 'The receptionist gave us a warm welcome.',         img: img('receptionist') },
          { w: 'suite',          m: 'phòng cao cấp',      e: 'The honeymoon suite has a beautiful ocean view.',  img: img('suite') },
          { w: 'amenities',      m: 'tiện nghi',          e: 'The hotel amenities include a spa and gym.',       img: img('amenities') },
          { w: 'complimentary',  m: 'miễn phí',           e: 'Breakfast is complimentary for all guests.',       img: img('complimentary') },
          { w: 'checkout',       m: 'trả phòng',          e: 'Checkout time is 12 noon.',                        img: img('checkout') },
          { w: 'housekeeping',   m: 'dọn phòng',          e: 'Please do not disturb, housekeeping is in progress.', img: img('housekeeping') },
          { w: 'concierge',      m: 'nhân viên hỗ trợ',  e: 'The concierge booked us a restaurant.',           img: img('concierge') },
          { w: 'lobby',          m: 'sảnh khách sạn',     e: 'We met in the hotel lobby at 8 AM.',              img: img('lobby') },
          { w: 'room service',   m: 'dịch vụ phòng',      e: 'I ordered room service at midnight.',              img: img('room-service') },
        ],
      },
      {
        id: 'seed-deck-0113',
        name: 'Tham quan & Ẩm thực',
        cat: 'Travel',
        words: [
          { w: 'sightseeing',    m: 'tham quan',          e: 'We spent the morning sightseeing around the city.', img: img('sightseeing') },
          { w: 'souvenir',       m: 'đồ lưu niệm',       e: 'I bought a souvenir fridge magnet.',               img: img('souvenir') },
          { w: 'itinerary',      m: 'lịch trình du lịch', e: 'Plan your itinerary before the trip.',            img: img('itinerary') },
          { w: 'excursion',      m: 'chuyến tham quan',   e: 'We joined a boat excursion to the island.',       img: img('excursion') },
          { w: 'local cuisine',  m: 'ẩm thực địa phương', e: 'Try the local cuisine when you visit a new place.', img: img('local-cuisine') },
          { w: 'appetizer',      m: 'món khai vị',        e: 'We ordered spring rolls as an appetizer.',        img: img('appetizer') },
          { w: 'main course',    m: 'món chính',          e: 'The main course was a grilled salmon fillet.',    img: img('main-course') },
          { w: 'dessert',        m: 'tráng miệng',        e: 'We shared a chocolate cake for dessert.',         img: img('dessert') },
          { w: 'tip',            m: 'tiền boa',           e: 'Leave a tip for good service at a restaurant.',   img: img('tip') },
          { w: 'guidebook',      m: 'sách hướng dẫn',    e: 'The guidebook recommends this hidden gem cafe.',  img: img('guidebook') },
        ],
      },
    ],
  },

  // ─── Tiếng Anh công sở ────────────────────────────────────────────────────
  {
    id: 'seed-course-0004',
    name: 'Tiếng Anh công sở',
    desc: 'Từ vựng giao tiếp văn phòng, email và thăng tiến',
    decks: [
      {
        id: 'seed-deck-0121',
        name: 'Cuộc họp & Giao tiếp',
        cat: 'Business',
        words: [
          { w: 'deadline',       m: 'hạn chót',           e: 'The deadline for this project is Friday.',          img: img('deadline') },
          { w: 'agenda',         m: 'chương trình họp',   e: 'Please send the agenda before the meeting.',       img: img('agenda') },
          { w: 'presentation',   m: 'bài thuyết trình',   e: 'She gave a great presentation to the board.',     img: img('presentation') },
          { w: 'feedback',       m: 'phản hồi',           e: 'Please give me feedback on my report.',            img: img('feedback') },
          { w: 'proposal',       m: 'đề xuất',            e: 'Submit your proposal by the end of the week.',    img: img('proposal') },
          { w: 'brainstorm',     m: 'động não, lên ý tưởng', e: 'Let\'s brainstorm some ideas for the campaign.', img: img('brainstorm') },
          { w: 'consensus',      m: 'đồng thuận',         e: 'We reached a consensus after a long discussion.',  img: img('consensus') },
          { w: 'delegate',       m: 'ủy quyền, phân công', e: 'A good manager knows how to delegate tasks.',    img: img('delegate') },
          { w: 'follow up',      m: 'theo dõi, nhắc lại', e: 'I will follow up with the client tomorrow.',     img: img('follow-up') },
          { w: 'minutes',        m: 'biên bản cuộc họp',  e: 'Please take the minutes during the meeting.',     img: img('minutes') },
        ],
      },
      {
        id: 'seed-deck-0122',
        name: 'Email & Tài liệu',
        cat: 'Business',
        words: [
          { w: 'attachment',     m: 'tệp đính kèm',       e: 'Please find the report in the attachment.',        img: img('attachment') },
          { w: 'CC',             m: 'gửi bản sao',        e: 'CC your manager on all client emails.',            img: img('CC') },
          { w: 'subject line',   m: 'tiêu đề email',      e: 'Write a clear subject line for your email.',      img: img('subject-line') },
          { w: 'draft',          m: 'bản nháp',           e: 'Save the draft and finish it later.',              img: img('draft') },
          { w: 'signature',      m: 'chữ ký',             e: 'Add your name and title to the email signature.', img: img('signature') },
          { w: 'urgent',         m: 'khẩn cấp',           e: 'Mark the email as urgent if it needs immediate attention.', img: img('urgent') },
          { w: 'confidential',   m: 'bảo mật, riêng tư', e: 'This document is confidential. Do not share.',    img: img('confidential') },
          { w: 'acknowledge',    m: 'xác nhận đã nhận',   e: 'Please acknowledge this email within 24 hours.',  img: img('acknowledge') },
          { w: 'forward',        m: 'chuyển tiếp email',  e: 'Forward the invoice to the finance department.',  img: img('forward') },
          { w: 'reply all',      m: 'trả lời tất cả',     e: 'Use "reply all" to keep everyone informed.',      img: img('reply-all') },
        ],
      },
      {
        id: 'seed-deck-0123',
        name: 'Nhân sự & Thăng tiến',
        cat: 'Business',
        words: [
          { w: 'appraisal',      m: 'đánh giá hiệu suất', e: 'Your annual appraisal is scheduled for December.', img: img('appraisal') },
          { w: 'promotion',      m: 'thăng chức',         e: 'She received a promotion to Senior Manager.',     img: img('promotion') },
          { w: 'resignation',    m: 'từ chức',            e: 'He handed in his resignation letter this morning.', img: img('resignation') },
          { w: 'probation',      m: 'thử việc',           e: 'New employees are on probation for three months.',img: img('probation') },
          { w: 'bonus',          m: 'tiền thưởng',        e: 'The team received a year-end bonus.',              img: img('bonus') },
          { w: 'overtime',       m: 'làm thêm giờ',       e: 'We worked overtime to meet the deadline.',         img: img('overtime') },
          { w: 'payroll',        m: 'bảng lương',         e: 'HR processes the payroll at the end of each month.', img: img('payroll') },
          { w: 'onboarding',     m: 'định hướng nhân viên mới', e: 'The onboarding process takes one week.',    img: img('onboarding') },
          { w: 'KPI',            m: 'chỉ số hiệu suất',  e: 'Set clear KPIs at the start of each quarter.',   img: img('KPI') },
          { w: 'reference',      m: 'thư giới thiệu',     e: 'Please provide two professional references.',     img: img('reference') },
        ],
      },
    ],
  },
];

async function main() {
  const pool = new Pool({ connectionString: process.env.DATABASE_URL });
  const adapter = new PrismaPg(pool);
  const prisma = new PrismaClient({ adapter } as any);

  let totalDecks = 0;
  let totalCards = 0;

  for (const course of courses) {
    await prisma.course.upsert({
      where: { id: course.id },
      update: { name: course.name, description: course.desc },
      create: { id: course.id, name: course.name, description: course.desc },
    });
    console.log(`✓ Course: ${course.name}`);

    for (const deck of course.decks) {
      await prisma.deck.upsert({
        where: { id: deck.id },
        update: { name: deck.name, description: deck.cat, category: deck.cat },
        create: {
          id: deck.id,
          name: deck.name,
          description: deck.cat,
          category: deck.cat,
          courseId: course.id,
        },
      });
      totalDecks++;

      for (let i = 0; i < deck.words.length; i++) {
        const w = deck.words[i];
        const cardId = `${deck.id}-card-${String(i + 1).padStart(4, '0')}`;
        await prisma.card.upsert({
          where: { id: cardId },
          update: { front: w.w, back: w.m, example: w.e },
          create: {
            id: cardId,
            deckId: deck.id,
            front: w.w,
            back: w.m,
            example: w.e,
            position: i,
          },
        });
        totalCards++;
      }
      process.stdout.write(`  ✓ ${deck.name} (${deck.words.length} từ)\n`);
    }
  }

  console.log(`\n🎉 Seed xong: ${courses.length} khóa học, ${totalDecks} chủ đề, ${totalCards} thẻ từ`);
  await prisma.$disconnect();
  await pool.end();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
