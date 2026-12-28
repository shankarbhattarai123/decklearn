"use client";

import React, { createContext, useContext, useEffect, useState } from "react";
import type {
  CardState,
  CefrLevel,
  PersistedAppState,
  ThemeSetting,
} from "./types";

const STORAGE_KEY = "decklearn_web_state_v1";

function todayKey(): string {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`;
}

function defaultState(): PersistedAppState {
  return {
    level: "A1",
    theme: "system",
    voiceSpeed: 1.0,
    autoPlayAudio: false,
    dailyNewLimit: 20,
    targetDays: 30,
    hasCompletedOnboarding: false,
    xp: 0,
    streakDays: 0,
    lastActiveDate: null,
    cardStates: {},
    completedPlanDays: {},
    today: {
      dateKey: todayKey(),
      reviews: 0,
      quizzes: 0,
      games: 0,
      xpEarned: 0,
    },
  };
}

interface AppStoreValue {
  state: PersistedAppState;
  hydrated: boolean;
  setLevel: (level: CefrLevel) => void;
  setTheme: (theme: ThemeSetting) => void;
  setVoiceSpeed: (speed: number) => void;
  setAutoPlayAudio: (enabled: boolean) => void;
  setPlanSettings: (targetDays: number, dailyNewLimit: number) => void;
  completeOnboarding: () => void;
  replayOnboarding: () => void;
  recordCardState: (next: CardState, xpDelta?: number) => void;
  recordQuizCompleted: (xpDelta: number) => void;
  recordGameCompleted: (xpDelta: number) => void;
  togglePlanDay: (level: CefrLevel, dayNumber: number) => void;
}

const AppStoreContext = createContext<AppStoreValue | null>(null);

export function AppStoreProvider({ children }: { children: React.ReactNode }) {
  const [state, setState] = useState<PersistedAppState>(defaultState);
  const [hydrated, setHydrated] = useState(false);

  useEffect(() => {
    try {
      const raw = window.localStorage.getItem(STORAGE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw) as Partial<PersistedAppState>;
        const tk = todayKey();
        const today =
          parsed.today?.dateKey === tk
            ? parsed.today
            : { dateKey: tk, reviews: 0, quizzes: 0, games: 0, xpEarned: 0 };
        setState({
          ...defaultState(),
          ...parsed,
          today,
        });
      }
    } catch {
      // ignore corrupted storage
    }
    setHydrated(true);
  }, []);

  useEffect(() => {
    if (!hydrated) return;
    try {
      window.localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // ignore quota errors
    }
  }, [state, hydrated]);

  // Apply light/dark class on <html>
  useEffect(() => {
    const root = document.documentElement;
    const prefersDark = window.matchMedia("(prefers-color-scheme: dark)").matches;
    const isDark =
      state.theme === "dark" || (state.theme === "system" && prefersDark);
    root.classList.toggle("dark", isDark);
  }, [state.theme]);

  function bumpActivity(
    prev: PersistedAppState,
    delta: { xp?: number; reviews?: number; quizzes?: number; games?: number },
  ): PersistedAppState {
    const tk = todayKey();
    const isNewDay = prev.lastActiveDate !== tk;
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    const yKey = `${yesterday.getFullYear()}-${String(yesterday.getMonth() + 1).padStart(2, "0")}-${String(yesterday.getDate()).padStart(2, "0")}`;

    let streak = prev.streakDays;
    if (isNewDay) {
      streak = prev.lastActiveDate === yKey ? prev.streakDays + 1 : 1;
    }

    const baseToday =
      prev.today.dateKey === tk
        ? prev.today
        : { dateKey: tk, reviews: 0, quizzes: 0, games: 0, xpEarned: 0 };

    return {
      ...prev,
      xp: prev.xp + (delta.xp ?? 0),
      streakDays: streak,
      lastActiveDate: tk,
      today: {
        dateKey: tk,
        reviews: baseToday.reviews + (delta.reviews ?? 0),
        quizzes: baseToday.quizzes + (delta.quizzes ?? 0),
        games: baseToday.games + (delta.games ?? 0),
        xpEarned: baseToday.xpEarned + (delta.xp ?? 0),
      },
    };
  }

  const value: AppStoreValue = {
    state,
    hydrated,
    setLevel: (level) => setState((s) => ({ ...s, level })),
    setTheme: (theme) => setState((s) => ({ ...s, theme })),
    setVoiceSpeed: (voiceSpeed) => setState((s) => ({ ...s, voiceSpeed })),
    setAutoPlayAudio: (autoPlayAudio) =>
      setState((s) => ({ ...s, autoPlayAudio })),
    setPlanSettings: (targetDays, dailyNewLimit) =>
      setState((s) => ({ ...s, targetDays, dailyNewLimit })),
    completeOnboarding: () =>
      setState((s) => ({ ...s, hasCompletedOnboarding: true })),
    replayOnboarding: () =>
      setState((s) => ({ ...s, hasCompletedOnboarding: false })),
    recordCardState: (next, xpDelta = 10) =>
      setState((s) => ({
        ...bumpActivity(s, { xp: xpDelta, reviews: 1 }),
        cardStates: { ...s.cardStates, [next.itemId]: next },
      })),
    recordQuizCompleted: (xpDelta) =>
      setState((s) => bumpActivity(s, { xp: xpDelta, quizzes: 1 })),
    recordGameCompleted: (xpDelta) =>
      setState((s) => bumpActivity(s, { xp: xpDelta, games: 1 })),
    togglePlanDay: (level, dayNumber) =>
      setState((s) => {
        const list = s.completedPlanDays[level] ?? [];
        const exists = list.includes(dayNumber);
        const nextList = exists
          ? list.filter((d) => d !== dayNumber)
          : [...list, dayNumber];
        return {
          ...s,
          completedPlanDays: { ...s.completedPlanDays, [level]: nextList },
        };
      }),
  };

  return (
    <AppStoreContext.Provider value={value}>
      {children}
    </AppStoreContext.Provider>
  );
}

export function useAppStore(): AppStoreValue {
  const ctx = useContext(AppStoreContext);
  if (!ctx) throw new Error("useAppStore must be used inside AppStoreProvider");
  return ctx;
}
