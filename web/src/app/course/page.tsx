"use client";

import React, { Suspense, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { ArrowRight, Search } from "lucide-react";
import { getLevelSpec, loadDeck } from "@/lib/data";
import { useAppStore } from "@/lib/store";
import type { DeckData } from "@/lib/types";
import { CardListShimmer } from "@/components/Shimmer";

function CourseInner() {
  const searchParams = useSearchParams();
  const initialQuery = searchParams.get("q") ?? "";
  const { state } = useAppStore();
  const [deck, setDeck] = useState<DeckData | null>(null);
  const [query, setQuery] = useState(initialQuery);
  const [loading, setLoading] = useState(true);
  const spec = getLevelSpec(state.level);

  useEffect(() => {
    setQuery(initialQuery);
  }, [initialQuery]);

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

  const totalItems = useMemo(
    () =>
      deck?.topics.reduce(
        (sum, t) => sum + t.sections.reduce((s, sec) => s + sec.items.length, 0),
        0,
      ) ?? 0,
    [deck],
  );

  const filteredTopics = useMemo(() => {
    if (!deck) return [];
    const q = query.trim().toLowerCase();
    return deck.topics
      .map((topic, idx) => ({ topic, idx }))
      .filter(({ topic }) => {
        if (!q) return true;
        return (
          topic.title.toLowerCase().includes(q) ||
          topic.sections.some((s) => s.title.toLowerCase().includes(q))
        );
      });
  }, [deck, query]);

  return (
    <div className="w-full space-y-6">
      {/* Clean Editorial Masthead */}
      <header className="flex flex-col justify-between gap-4 border-b border-[var(--border)] pb-5 lg:flex-row lg:items-end">
        <div className="space-y-1.5">
          <p className="text-xs font-medium text-[var(--muted)]">
            <span
              className="mr-2 inline-block h-2 w-2 rounded-full align-middle"
              style={{ backgroundColor: spec.accent }}
            />
            German {spec.code} · {spec.subtitle}
          </p>
          <h1 className="font-display text-3xl leading-tight sm:text-4xl">
            {spec.deckName}
          </h1>
          <p className="text-sm text-[var(--muted)]">
            {deck
              ? `${deck.topics.length} topics and ${totalItems.toLocaleString()} words and sentences, each with audio.`
              : "Loading course…"}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          <div className="relative w-full sm:w-72">
            <Search
              size={15}
              className="pointer-events-none absolute top-1/2 left-3.5 -translate-y-1/2 text-[var(--muted)]"
            />
            <input
              type="text"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Filter topics…"
              className="w-full rounded-full border border-[var(--border)] bg-[var(--card-surface)] py-2.5 pr-4 pl-10 text-sm outline-none transition-colors focus:border-[var(--ink)]"
            />
          </div>
          <Link
            href="/settings"
            className="text-xs font-bold text-[var(--ink)] underline decoration-[var(--border)] decoration-2 underline-offset-[6px] hover:decoration-[var(--ink)]"
          >
            Switch level
          </Link>
        </div>
      </header>

      {/* Open Editorial 2-Column Book Index */}
      {loading || !deck ? (
        <CardListShimmer count={6} />
      ) : filteredTopics.length === 0 ? (
        <p className="py-12 text-center text-sm text-[var(--muted)]">
          No matching topics found.
        </p>
      ) : (
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-4">
          {filteredTopics.map(({ topic, idx }) => {
            const count = topic.sections.reduce(
              (sum, s) => sum + s.items.length,
              0,
            );
            return (
              <Link
                key={idx}
                href={`/course/${idx}`}
                className="group flex flex-col justify-between rounded-xl border border-[var(--border)] bg-[var(--card-surface)] p-5 transition-colors hover:border-[var(--hero-purple)]"
              >
                <div className="flex items-center justify-between text-xs text-[var(--muted)]">
                  <span className="font-mono font-bold">
                    {String(idx + 1).padStart(2, "0")}
                  </span>
                  <ArrowRight
                    size={15}
                    className="transition-transform group-hover:translate-x-0.5 group-hover:text-[var(--hero-purple)]"
                  />
                </div>
                <h2 className="mt-3 text-base font-bold leading-snug group-hover:text-[var(--hero-purple)]">
                  {topic.title}
                </h2>
                <p className="mt-3 text-xs text-[var(--muted)]">
                  {topic.sections.length} sections · {count} items
                </p>
              </Link>
            );
          })}
        </div>
      )}
    </div>
  );
}

export default function CoursePage() {
  return (
    <Suspense fallback={<CardListShimmer count={6} />}>
      <CourseInner />
    </Suspense>
  );
}
