"use client";

import React, { useEffect, useMemo, useState } from "react";
import { CheckSquare, SlidersHorizontal, Square, X } from "lucide-react";
import { getLevelSpec, loadDeck } from "@/lib/data";
import { useAppStore } from "@/lib/store";
import type { DeckData } from "@/lib/types";
import { CardListShimmer } from "@/components/Shimmer";

export default function PlanPage() {
  const { state, togglePlanDay, setPlanSettings } = useAppStore();
  const [deck, setDeck] = useState<DeckData | null>(null);
  const [loading, setLoading] = useState(true);
  const [showModal, setShowModal] = useState(false);
  const [daysInput, setDaysInput] = useState(String(state.targetDays));
  const [limitInput, setLimitInput] = useState(String(state.dailyNewLimit));

  const spec = getLevelSpec(state.level);
  const completedDays = state.completedPlanDays[state.level] ?? [];

  useEffect(() => {
    let active = true;
    setLoading(true);
    loadDeck(state.level)
      .then((d) => {
        if (active) setDeck(d);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [state.level]);

  const planDays = useMemo(() => {
    if (!deck) return [];
    const totalDays = Math.max(7, Math.min(90, state.targetDays));
    const topics = deck.topics;
    const days: { day: number; title: string; itemCount: number; review: boolean }[] = [];

    for (let d = 1; d <= totalDays; d++) {
      if (d % 7 === 0) {
        days.push({
          day: d,
          title: "Weekly Review & Mini-Games",
          itemCount: state.dailyNewLimit,
          review: true,
        });
      } else {
        const topicIdx = Math.floor(((d - 1) / totalDays) * topics.length);
        const topic = topics[Math.min(topicIdx, topics.length - 1)];
        const count = topic.sections.reduce((s, sec) => s + sec.items.length, 0);
        days.push({
          day: d,
          title: topic.title,
          itemCount: Math.min(count, state.dailyNewLimit * 2),
          review: false,
        });
      }
    }
    return days;
  }, [deck, state.targetDays, state.dailyNewLimit]);

  const progressPct =
    planDays.length > 0
      ? Math.round((completedDays.length / planDays.length) * 100)
      : 0;

  return (
    <div className="w-full space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-4 border-b border-[var(--border)] pb-5">
        <div className="space-y-1.5">
          <p className="text-xs font-medium text-[var(--muted)]">
            <span
              className="mr-2 inline-block h-2 w-2 rounded-full align-middle"
              style={{ backgroundColor: spec.accent }}
            />
            {spec.deckName} · {completedDays.length} of {planDays.length} days
            completed ({progressPct}%)
          </p>
          <h1 className="font-display text-3xl leading-tight sm:text-4xl">
            {state.targetDays}-Day Study Plan
          </h1>
          <p className="text-sm text-[var(--muted)]">
            {state.dailyNewLimit} new cards per day · tap any day to check it
            off.
          </p>
        </div>
        <button
          type="button"
          onClick={() => {
            setDaysInput(String(state.targetDays));
            setLimitInput(String(state.dailyNewLimit));
            setShowModal(true);
          }}
          className="inline-flex items-center gap-1.5 rounded-full border border-[var(--ink)]/20 px-4 py-2 text-xs font-bold hover:border-[var(--ink)]"
        >
          <SlidersHorizontal size={14} /> Adjust pace
        </button>
      </header>

      <div className="h-1.5 w-full overflow-hidden rounded-full bg-[var(--border)]">
        <div
          className="h-full rounded-full bg-[var(--ink)] transition-all duration-300"
          style={{ width: `${progressPct}%` }}
        />
      </div>

      {loading ? (
        <CardListShimmer count={6} />
      ) : (
        <div className="grid grid-cols-1 gap-3.5 md:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4">
          {planDays.map((d) => {
            const done = completedDays.includes(d.day);
            return (
              <button
                key={d.day}
                type="button"
                onClick={() => togglePlanDay(state.level, d.day)}
                className={`group flex w-full items-start justify-between gap-4 rounded-xl border p-5 text-left transition-colors ${
                  done
                    ? "border-[#2D6E52]/40 bg-[#2D6E52]/8"
                    : "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--hero-purple)]"
                }`}
              >
                <div className="min-w-0 flex-1">
                  <span className="font-mono text-xs font-bold text-[var(--muted)]">
                    Day {d.day}
                  </span>
                  <p
                    className={`mt-1.5 text-sm font-bold leading-snug ${
                      done
                        ? "text-[var(--muted)] line-through"
                        : "group-hover:text-[var(--hero-purple)]"
                    }`}
                  >
                    {d.title}
                  </p>
                  <p className="mt-2 text-xs text-[var(--muted)]">
                    {d.review ? "Weekly review" : `~${d.itemCount} items`}
                  </p>
                </div>
                {done ? (
                  <CheckSquare size={19} className="shrink-0 text-[#2D6E52]" />
                ) : (
                  <Square
                    size={19}
                    className="shrink-0 text-[var(--muted)]/50 group-hover:text-[var(--ink)]"
                  />
                )}
              </button>
            );
          })}
        </div>
      )}

      {showModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4 backdrop-blur-xs">
          <div className="w-full max-w-sm rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-6 shadow-2xl">
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-extrabold">Plan Settings</h2>
              <button
                type="button"
                onClick={() => setShowModal(false)}
                className="rounded-full p-1 text-[var(--muted)] hover:text-[var(--ink)]"
              >
                <X size={18} />
              </button>
            </div>
            <div className="mt-4 space-y-4">
              <div>
                <label className="text-xs font-bold text-[var(--muted)]">
                  Target days (7–90)
                </label>
                <input
                  type="number"
                  min={7}
                  max={90}
                  value={daysInput}
                  onChange={(e) => setDaysInput(e.target.value)}
                  className="mt-1 w-full rounded-2xl border border-[var(--border)] bg-[var(--canvas)] px-4 py-2.5 text-sm font-bold outline-none focus:border-[var(--hero-purple)]"
                />
              </div>
              <div>
                <label className="text-xs font-bold text-[var(--muted)]">
                  Daily new-card limit (5–100)
                </label>
                <input
                  type="number"
                  min={5}
                  max={100}
                  value={limitInput}
                  onChange={(e) => setLimitInput(e.target.value)}
                  className="mt-1 w-full rounded-2xl border border-[var(--border)] bg-[var(--canvas)] px-4 py-2.5 text-sm font-bold outline-none focus:border-[var(--hero-purple)]"
                />
              </div>
              <button
                type="button"
                onClick={() => {
                  const d = Math.max(7, Math.min(90, Number(daysInput) || 30));
                  const l = Math.max(5, Math.min(100, Number(limitInput) || 20));
                  setPlanSettings(d, l);
                  setShowModal(false);
                }}
                className="w-full rounded-full bg-[var(--ink)] py-3 text-sm font-extrabold text-[var(--canvas)]"
              >
                Save &amp; Regenerate
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
