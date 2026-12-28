"use client";

import React, { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { ArrowRight, HelpCircle, Search } from "lucide-react";
import { getLevelSpec, loadGrammarGuide } from "@/lib/data";
import { useAppStore } from "@/lib/store";
import type { GrammarChapter } from "@/lib/types";
import { CardListShimmer } from "@/components/Shimmer";

export default function GrammarHubPage() {
  const { state } = useAppStore();
  const [chapters, setChapters] = useState<GrammarChapter[]>([]);
  const [query, setQuery] = useState("");
  const [loading, setLoading] = useState(true);
  const spec = getLevelSpec(state.level);

  useEffect(() => {
    let active = true;
    loadGrammarGuide()
      .then((g) => {
        if (active) setChapters(g.chapters);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, []);

  const filtered = useMemo(() => {
    const byLevel = chapters.filter((c) => c.level === state.level);
    const q = query.trim().toLowerCase();
    if (!q) return byLevel;
    return byLevel.filter(
      (c) =>
        c.title.toLowerCase().includes(q) ||
        c.subtitle.toLowerCase().includes(q) ||
        c.summary.toLowerCase().includes(q),
    );
  }, [chapters, state.level, query]);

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
            German {spec.code} · {filtered.length} Chapters
          </p>
          <h1 className="font-display text-3xl leading-tight sm:text-4xl">
            German {spec.code} Grammar
          </h1>
          <p className="text-sm text-[var(--muted)]">
            Clear rules, conjugation tables, audio examples and chapter quizzes.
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
              placeholder="Search grammar…"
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

      {/* Open Editorial Chapter List */}
      {loading ? (
        <CardListShimmer count={5} />
      ) : filtered.length === 0 ? (
        <p className="py-12 text-center text-sm text-[var(--muted)]">
          No matching grammar chapters for {spec.code}.
        </p>
      ) : (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3">
          {filtered.map((ch) => (
            <div
              key={ch.id}
              className="group flex flex-col justify-between rounded-xl border border-[var(--border)] bg-[var(--card-surface)] p-5 transition-colors hover:border-[var(--hero-purple)]"
            >
              <Link href={`/grammar/${ch.id}`} className="block space-y-2">
                <div className="flex items-center justify-between text-xs text-[var(--muted)]">
                  <span className="font-mono font-bold">
                    Chapter {String(ch.number).padStart(2, "0")}
                  </span>
                  <ArrowRight
                    size={15}
                    className="transition-transform group-hover:translate-x-0.5 group-hover:text-[var(--hero-purple)]"
                  />
                </div>
                <h2 className="text-base font-bold leading-snug group-hover:text-[var(--hero-purple)]">
                  {ch.title}
                </h2>
                <p className="text-xs font-medium text-[var(--muted)]">
                  {ch.subtitle}
                </p>
                <p className="line-clamp-2 text-xs leading-relaxed text-[var(--muted)]">
                  {ch.summary}
                </p>
              </Link>

              <div className="mt-4 flex items-center justify-between border-t border-[var(--border)] pt-3 text-xs font-bold">
                <Link
                  href={`/grammar/${ch.id}`}
                  className="text-[var(--ink)] hover:text-[var(--hero-purple)]"
                >
                  Read chapter
                </Link>
                {ch.quiz?.length > 0 && (
                  <Link
                    href={`/grammar/${ch.id}?quiz=1`}
                    className="inline-flex items-center gap-1 text-[var(--hero-purple)] hover:underline"
                  >
                    <HelpCircle size={13} /> Quiz ({ch.quiz.length})
                  </Link>
                )}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
