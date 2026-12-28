import type {
  CefrLevel,
  CefrLevelSpec,
  DeckData,
  GrammarChapter,
  GrammarGuide,
  VocabItem,
} from "./types";

export const CEFR_LEVELS: CefrLevelSpec[] = [
  {
    code: "A1",
    deckName: "German A1 Vocabulary",
    subtitle: "Beginner",
    file: "/data/sample_deck.json",
    accent: "#2D6E52",
    packId: "a1_a2",
    r2Bin: "german_pack.bin",
    r2Index: "german_pack_index.json",
  },
  {
    code: "A2",
    deckName: "German A2 Vocabulary",
    subtitle: "Elementary",
    file: "/data/german_a2_deck.json",
    accent: "#7A63C9",
    packId: "a1_a2",
    r2Bin: "german_pack.bin",
    r2Index: "german_pack_index.json",
  },
  {
    code: "B1",
    deckName: "German B1 Vocabulary",
    subtitle: "Intermediate",
    file: "/data/german_b1_deck.json",
    accent: "#F7B93E",
    packId: "b1",
    r2Bin: "german_b1_pack.bin",
    r2Index: "german_b1_pack_index.json",
  },
  {
    code: "B2",
    deckName: "German B2 Vocabulary",
    subtitle: "Upper-Int",
    file: "/data/german_b2_deck.json",
    accent: "#EA4E3D",
    packId: "b2",
    r2Bin: "german_b2_pack.bin",
    r2Index: "german_b2_pack_index.json",
  },
  {
    code: "C1",
    deckName: "German C1 Vocabulary",
    subtitle: "Advanced",
    file: "/data/german_c1_deck.json",
    accent: "#3A86FF",
    packId: "c1",
    r2Bin: "german_c1_pack.bin",
    r2Index: "german_c1_pack_index.json",
  },
  {
    code: "C2",
    deckName: "German C2 Vocabulary",
    subtitle: "Mastery",
    file: "/data/german_c2_deck.json",
    accent: "#1B8A7A",
    packId: "c2",
    r2Bin: "german_c2_pack.bin",
    r2Index: "german_c2_pack_index.json",
  },
];

export const R2_BASE_URL =
  "https://pub-6a10b3f0eb1e4b6fbdc7f29e81e81893.r2.dev/decklearn";

export function getLevelSpec(level: CefrLevel): CefrLevelSpec {
  return CEFR_LEVELS.find((l) => l.code === level) ?? CEFR_LEVELS[0];
}

const deckCache = new Map<CefrLevel, DeckData>();
let grammarCache: GrammarGuide | null = null;

export async function loadDeck(level: CefrLevel): Promise<DeckData> {
  const cached = deckCache.get(level);
  if (cached) return cached;
  const spec = getLevelSpec(level);
  const res = await fetch(spec.file);
  if (!res.ok) throw new Error(`Failed to load ${spec.deckName}`);
  const data = (await res.json()) as DeckData;
  deckCache.set(level, data);
  return data;
}

export function flattenDeckItems(level: CefrLevel, deck: DeckData): VocabItem[] {
  const items: VocabItem[] = [];
  deck.topics.forEach((topic, tIdx) => {
    topic.sections.forEach((section, sIdx) => {
      section.items.forEach((it, iIdx) => {
        items.push({
          id: `${level}_${tIdx}_${sIdx}_${iIdx}`,
          topicIndex: tIdx,
          topicTitle: topic.title,
          sectionTitle: section.title,
          orderIndex: it.orderIndex ?? iIdx,
          front: it.front,
          article: it.article,
          plural: it.plural,
          pronunciation: it.pronunciation,
          back: it.back,
          notes: it.notes,
        });
      });
    });
  });
  return items;
}

export async function loadGrammarGuide(): Promise<GrammarGuide> {
  if (grammarCache) return grammarCache;
  const res = await fetch("/data/grammar_guide.json");
  if (!res.ok) throw new Error("Failed to load grammar guide");
  const raw = (await res.json()) as {
    title: string;
    chapters: (Omit<GrammarChapter, "level"> & { level?: CefrLevel })[];
  };
  const chapters: GrammarChapter[] = raw.chapters.map((c) => ({
    ...c,
    level: c.level ?? "A1",
  }));
  grammarCache = { title: raw.title, chapters };
  return grammarCache;
}

export function formatFrontWithArticle(item: VocabItem): string {
  if (!item.article) return item.front;
  const trimmedFront = item.front.trim();
  const trimmedArticle = item.article.trim();
  if (trimmedFront.toLowerCase().startsWith(`${trimmedArticle.toLowerCase()} `)) {
    return trimmedFront;
  }
  return `${trimmedArticle} ${trimmedFront}`;
}

export function articleColorClass(article?: string | null): string {
  const a = article?.trim().toLowerCase();
  if (a === "der") return "text-blue-600 dark:text-blue-400";
  if (a === "die") return "text-rose-600 dark:text-rose-400";
  if (a === "das") return "text-emerald-700 dark:text-emerald-400";
  return "";
}
