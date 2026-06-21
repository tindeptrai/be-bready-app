import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '@prisma/client';
import { Pool } from 'pg';
import * as fs from 'fs';
import * as path from 'path';

interface Word {
  w: string;
  m: string;
  e: string;
}

interface Topic {
  name: string;
  category: string;
  words: Word[];
}

interface VocabData {
  course: { name: string; description: string };
  topics: Topic[];
}

async function main() {
  const pool = new Pool({ connectionString: process.env.DATABASE_URL });
  const adapter = new PrismaPg(pool);
  const prisma = new PrismaClient({ adapter } as any);

  const raw = fs.readFileSync(path.join(__dirname, 'vocab.json'), 'utf-8');
  const data: VocabData = JSON.parse(raw);

  // Upsert course (idempotent — có thể chạy lại nhiều lần)
  const course = await prisma.course.upsert({
    where: { id: 'seed-course-0001' },
    update: { name: data.course.name, description: data.course.description },
    create: {
      id: 'seed-course-0001',
      name: data.course.name,
      description: data.course.description,
    },
  });
  console.log(`✓ Course: ${course.name}`);

  let totalDecks = 0;
  let totalCards = 0;

  for (let ti = 0; ti < data.topics.length; ti++) {
    const topic = data.topics[ti];
    const deckId = `seed-deck-${String(ti + 1).padStart(4, '0')}`;

    const deck = await prisma.deck.upsert({
      where: { id: deckId },
      update: { name: topic.name, description: topic.category },
      create: {
        id: deckId,
        name: topic.name,
        description: topic.category,
        category: topic.category,
        courseId: course.id,
      },
    });
    totalDecks++;

    for (let wi = 0; wi < topic.words.length; wi++) {
      const word = topic.words[wi];
      const cardId = `seed-card-${String(ti + 1).padStart(4, '0')}-${String(wi + 1).padStart(4, '0')}`;

      await prisma.card.upsert({
        where: { id: cardId },
        update: { front: word.w, back: word.m, example: word.e },
        create: {
          id: cardId,
          deckId: deck.id,
          front: word.w,
          back: word.m,
          example: word.e,
          position: wi,
        },
      });
      totalCards++;
    }

    process.stdout.write(`  ✓ [${ti + 1}/${data.topics.length}] ${topic.name} (${topic.words.length} từ)\n`);
  }

  console.log(`\n🎉 Seed xong: ${totalDecks} chủ đề, ${totalCards} thẻ từ`);
  await prisma.$disconnect();
  await pool.end();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
