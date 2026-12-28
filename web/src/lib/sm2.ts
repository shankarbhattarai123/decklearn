import type { CardState, VocabItem } from "./types";

export type Sm2Rating = 1 | 2 | 3 | 4; // 1=Again, 2=Hard, 3=Good, 4=Easy

export function initialCardState(itemId: string): CardState {
  return {
    itemId,
    status: "new",
    repetitions: 0,
    intervalDays: 0,
    easeFactor: 2.5,
    dueAt: 0,
    lapses: 0,
  };
}

export function rateCard(
  prev: CardState,
  rating: Sm2Rating,
  nowMs = Date.now(),
): CardState {
  const dayMs = 24 * 60 * 60 * 1000;
  let { repetitions, intervalDays, easeFactor, lapses } = prev;

  if (rating === 1) {
    // Again: reset streak and show again soon
    repetitions = 0;
    intervalDays = 0;
    lapses += 1;
    easeFactor = Math.max(1.3, easeFactor - 0.2);
    return {
      ...prev,
      status: "learning",
      repetitions,
      intervalDays,
      easeFactor,
      lapses,
      dueAt: nowMs + 10 * 60 * 1000,
    };
  }

  if (repetitions === 0) {
    intervalDays = rating === 2 ? 1 : rating === 3 ? 1 : 4;
  } else if (repetitions === 1) {
    intervalDays = rating === 2 ? 3 : rating === 3 ? 6 : 10;
  } else {
    const mult = rating === 2 ? 1.2 : rating === 3 ? easeFactor : easeFactor * 1.3;
    intervalDays = Math.max(1, Math.round(intervalDays * mult));
  }

  repetitions += 1;
  if (rating === 2) easeFactor = Math.max(1.3, easeFactor - 0.15);
  if (rating === 4) easeFactor = Math.min(3.0, easeFactor + 0.15);

  const status = intervalDays >= 21 ? "mastered" : "review";
  return {
    ...prev,
    status,
    repetitions,
    intervalDays,
    easeFactor,
    lapses,
    dueAt: nowMs + intervalDays * dayMs,
  };
}

export function buildTodayQueue(
  items: VocabItem[],
  states: Record<string, CardState>,
  dailyNewLimit: number,
  nowMs = Date.now(),
): { due: VocabItem[]; fresh: VocabItem[]; queue: VocabItem[] } {
  const due: VocabItem[] = [];
  const fresh: VocabItem[] = [];

  for (const item of items) {
    const st = states[item.id];
    if (!st || st.status === "new") {
      if (fresh.length < dailyNewLimit) fresh.push(item);
    } else if (st.dueAt <= nowMs) {
      due.push(item);
    }
  }

  return { due, fresh, queue: [...due, ...fresh] };
}
