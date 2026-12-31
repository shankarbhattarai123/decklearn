export type CefrLevel = "A1" | "A2" | "B1" | "B2" | "C1" | "C2";

export interface CefrLevelSpec {
  code: CefrLevel;
  deckName: string;
  subtitle: string;
  file: string;
  accent: string;
  packId: string;
  r2Bin: string;
  r2Index: string;
}

export interface VocabItem {
  id: string;
  topicIndex: number;
  topicTitle: string;
  sectionTitle: string;
  orderIndex: number;
  front: string;
  article?: string | null;
  plural?: string | null;
  pronunciation?: string | null;
  back: string;
  notes?: string | null;
}

export interface SectionData {
  orderIndex: number;
  title: string;
  items: {
    orderIndex: number;
    front: string;
    article?: string | null;
    plural?: string | null;
    pronunciation?: string | null;
    back: string;
    notes?: string | null;
  }[];
}

export interface TopicData {
  orderIndex: number;
  title: string;
  subtitle?: string | null;
  sourceLabel?: string | null;
  sections: SectionData[];
}

export interface DeckData {
  name: string;
  targetDays?: number;
  dailyNewLimit?: number;
  topics: TopicData[];
}

export interface GrammarTable {
  caption?: string;
  headers: string[];
  rows: string[][];
}

export interface GrammarExample {
  german: string;
  english: string;
  pronunciation?: string;
  note?: string;
}

export interface GrammarSection {
  heading: string;
  explanation?: string;
  tables?: GrammarTable[];
  examples?: GrammarExample[];
  tips?: string[];
}

export interface GrammarQuizQuestion {
  prompt: string;
  options: string[];
  correctIndex: number;
  explanation: string;
}

export interface GrammarChapter {
  id: string;
  level: CefrLevel;
  number: number;
  title: string;
  subtitle: string;
  summary: string;
  sections: GrammarSection[];
  quiz: GrammarQuizQuestion[];
}

export interface GrammarGuide {
  title: string;
  chapters: GrammarChapter[];
}

export type CardStatus = "new" | "learning" | "review" | "mastered";

export interface CardState {
  itemId: string;
  status: CardStatus;
  repetitions: number;
  intervalDays: number;
  easeFactor: number;
  dueAt: number; // epoch ms
  lapses: number;
}

export type ThemeSetting = "system" | "light" | "dark";

export interface DailyProgress {
  dateKey: string;
  reviews: number;
  quizzes: number;
  games: number;
  xpEarned: number;
}

export interface PersistedAppState {
  level: CefrLevel;
  theme: ThemeSetting;
  voiceSpeed: number;
  autoPlayAudio: boolean;
  dailyNewLimit: number;
  targetDays: number;
  hasCompletedOnboarding: boolean;
  xp: number;
  streakDays: number;
  lastActiveDate: string | null;
  cardStates: Record<string, CardState>;
  completedPlanDays: Record<string, number[]>; // level -> day numbers
  today: DailyProgress;
}

export interface GeneratedSentence {
  german: string;
  english: string;
  level: CefrLevel;
  grammarHint: string;
  ruleTitle: string;
  structure: string;
  explanation: string;
  distractors: string[];
  blankTarget?: string;
}
