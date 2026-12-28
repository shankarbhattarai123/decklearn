"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { ArrowLeft, CheckCircle2, RotateCcw, Undo2 } from "lucide-react";
import {
  articleColorClass,
  flattenDeckItems,
  formatFrontWithArticle,
  getLevelSpec,
  loadDeck,
} from "@/lib/data";
import { speakGerman } from "@/lib/audio";
import {
  buildTodayQueue,
  initialCardState,
  rateCard,
  type Sm2Rating,
} from "@/lib/sm2";
import { useAppStore } from "@/lib/store";
import type { CardState, VocabItem } from "@/lib/types";
import { AudioButton } from "@/components/AudioButton";
import { CardListShimmer } from "@/components/Shimmer";

export default function StudyPage() {
  const { state, recordCardState } = useAppStore();
  const [queue, setQueue] = useState<VocabItem[]>([]);
  const [index, setIndex] = useState(0);
  const [flipped, setFlipped] = useState(false);
  const [loading, setLoading] = useState(true);
  const [history, setHistory] = useState<{ index: number; prev: CardState }[]>([]);
  const spec = getLevelSpec(state.level);

  useEffect(() => {
    let active = true;
    setLoading(true);
    loadDeck(state.level)
      .then((d) => {
        if (!active) return;
        const all = flattenDeckItems(state.level, d);
        const built = buildTodayQueue(all, state.cardStates, state.dailyNewLimit);
        setQueue(built.queue.length > 0 ? built.queue : all.slice(0, 20));
        setIndex(0);
        setFlipped(false);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [state.level]);

  const current = queue[index] ?? null;
  const done = !loading && index >= queue.length;

  useEffect(() => {
    if (current && state.autoPlayAudio && !flipped) {
      void speakGerman(formatFrontWithArticle(current), {
        level: state.level,
        rate: state.voiceSpeed,
      });
    }
  }, [current, flipped, state.autoPlayAudio, state.level, state.voiceSpeed]);

  const handleRate = useCallback(
    (rating: Sm2Rating) => {
      if (!current) return;
      const prev = state.cardStates[current.id] ?? initialCardState(current.id);
      const next = rateCard(prev, rating);
      setHistory((h) => [...h, { index, prev }]);
      recordCardState(next, rating === 1 ? 5 : 10);

      if (rating === 1) {
        // Put "Again" card back into the session queue a few cards later
        setQueue((q) => {
          const copy = [...q];
          const insertAt = Math.min(copy.length, index + 4);
          copy.splice(insertAt, 0, current);
          return copy;
        });
      }
      setIndex((i) => i + 1);
      setFlipped(false);
    },
    [current, index, recordCardState, state.cardStates],
  );

  const handleUndo = useCallback(() => {
    if (history.length === 0) return;
    const last = history[history.length - 1];
    setHistory((h) => h.slice(0, -1));
    recordCardState(last.prev, 0);
    setIndex(last.index);
    setFlipped(false);
  }, [history, recordCardState]);

  // Desktop keyboard shortcuts: Space to flip, 1-4 to rate, A to speak
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (!current || done) return;
      if (e.code === "Space") {
        e.preventDefault();
        setFlipped((f) => !f);
      } else if (e.key.toLowerCase() === "a") {
        void speakGerman(formatFrontWithArticle(current), {
          level: state.level,
          rate: state.voiceSpeed,
        });
      } else if (flipped && ["1", "2", "3", "4"].includes(e.key)) {
        handleRate(Number(e.key) as Sm2Rating);
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [current, done, flipped, handleRate, state.level, state.voiceSpeed]);

  const progress = useMemo(
    () => (queue.length > 0 ? Math.min(100, Math.round((index / queue.length) * 100)) : 0),
    [index, queue.length],
  );

  if (loading) return <CardListShimmer count={3} />;

  return (
    <div className="w-full space-y-6">
      <header className="flex items-center justify-between">
        <Link
          href="/"
          className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-3 py-1.5 text-xs font-bold"
        >
          <ArrowLeft size={15} /> Home
        </Link>
        <span className="text-xs font-extrabold text-[var(--muted)]">
          {spec.code} Flashcards · {Math.min(index + 1, queue.length)} /{" "}
          {queue.length}
        </span>
        <button
          type="button"
          disabled={history.length === 0}
          onClick={handleUndo}
          className="inline-flex items-center gap-1 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-3 py-1.5 text-xs font-bold disabled:opacity-40"
        >
          <Undo2 size={14} /> Undo
        </button>
      </header>

      <div className="h-2 w-full overflow-hidden rounded-full bg-[var(--border)]">
        <div
          className="h-full rounded-full bg-[var(--hero-purple)] transition-all duration-300"
          style={{ width: `${progress}%` }}
        />
      </div>

      {done ? (
        <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
          <CheckCircle2 size={44} className="mx-auto text-emerald-600" />
          <h2 className="mt-3 text-2xl font-extrabold">Session Complete!</h2>
          <p className="mt-1 text-sm text-[var(--muted)]">
            Great work reviewing your {spec.code} flashcards.
          </p>
          <div className="mt-6 flex justify-center gap-3">
            <button
              type="button"
              onClick={() => {
                setIndex(0);
                setFlipped(false);
              }}
              className="inline-flex items-center gap-2 rounded-full bg-[var(--hero-purple)] px-5 py-3 text-sm font-extrabold text-white"
            >
              <RotateCcw size={16} /> Study Again
            </button>
            <Link
              href="/"
              className="inline-flex items-center rounded-full border border-[var(--border)] px-5 py-3 text-sm font-bold"
            >
              Back Home
            </Link>
          </div>
        </div>
      ) : (
        current && (
          <div className="space-y-5">
            <div
              onClick={() => setFlipped((f) => !f)}
              className="flex min-h-[340px] cursor-pointer flex-col items-center justify-center rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-10 text-center transition-colors hover:border-[var(--ink)]/35"
            >
              <span className="text-xs font-semibold tracking-wider text-[var(--muted)] uppercase">
                {current.topicTitle}
              </span>

              <div className="mt-8 flex items-center gap-4">
                <h2 className="font-display text-4xl sm:text-5xl">
                  {current.article && (
                    <span
                      className={`mr-2.5 italic ${articleColorClass(current.article)}`}
                    >
                      {current.article}
                    </span>
                  )}
                  {current.front}
                </h2>
                <AudioButton
                  text={formatFrontWithArticle(current)}
                  size="md"
                />
              </div>

              {current.pronunciation && (
                <p className="mt-3 text-sm italic text-[var(--muted)]">
                  {current.pronunciation}
                </p>
              )}

              {flipped ? (
                <div className="mt-8 w-full max-w-xl border-t border-[var(--border)] pt-6">
                  <p className="font-display text-2xl text-[var(--hero-purple)] sm:text-3xl">
                    {current.back}
                  </p>
                  {current.plural && (
                    <p className="mt-2 text-xs font-medium text-[var(--muted)]">
                      Plural: {current.plural}
                    </p>
                  )}
                </div>
              ) : (
                <p className="mt-12 text-xs text-[var(--muted)]">
                  Click card or press Space to reveal meaning
                </p>
              )}
            </div>

            {flipped ? (
              <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
                {(
                  [
                    { rating: 1, label: "Again", sub: "10m", color: "#EA4E3D" },
                    { rating: 2, label: "Hard", sub: "1d", color: "#F7B93E" },
                    { rating: 3, label: "Good", sub: "1–6d", color: "#2D6E52" },
                    { rating: 4, label: "Easy", sub: "4–10d", color: "#7A63C9" },
                  ] as const
                ).map((btn) => (
                  <button
                    key={btn.rating}
                    type="button"
                    onClick={() => handleRate(btn.rating)}
                    className="flex flex-col items-center rounded-full py-3.5 text-white transition-transform hover:-translate-y-0.5 active:scale-95"
                    style={{
                      backgroundColor: btn.color,
                      color: btn.color === "#F7B93E" ? "#0E0E10" : "#FFFFFF",
                    }}
                  >
                    <span className="text-sm font-bold">{btn.label}</span>
                    <span className="text-[11px] opacity-80">{btn.sub}</span>
                  </button>
                ))}
              </div>
            ) : (
              <button
                type="button"
                onClick={() => setFlipped(true)}
                className="w-full rounded-full bg-[var(--ink)] py-4 text-sm font-bold text-[var(--canvas)] transition-opacity hover:opacity-90"
              >
                Show Answer
              </button>
            )}
          </div>
        )
      )}
    </div>
  );
}
