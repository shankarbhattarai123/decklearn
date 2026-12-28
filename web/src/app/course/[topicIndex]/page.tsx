"use client";

import React, { use, useEffect, useState } from "react";
import Link from "next/link";
import { ArrowLeft, Gamepad2, HelpCircle, Search } from "lucide-react";
import {
  articleColorClass,
  formatFrontWithArticle,
  loadDeck,
} from "@/lib/data";
import { useAppStore } from "@/lib/store";
import type { TopicData, VocabItem } from "@/lib/types";
import { AudioButton } from "@/components/AudioButton";
import { CardListShimmer } from "@/components/Shimmer";

export default function TopicDetailPage({
  params,
}: {
  params: Promise<{ topicIndex: string }>;
}) {
  const { topicIndex } = use(params);
  const idx = Number(topicIndex);
  const { state } = useAppStore();
  const [topic, setTopic] = useState<TopicData | null>(null);
  const [query, setQuery] = useState("");
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    let active = true;
    setLoading(true);
    loadDeck(state.level)
      .then((d) => {
        if (active) setTopic(d.topics[idx] ?? null);
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [state.level, idx]);

  if (loading) return <CardListShimmer count={6} />;
  if (!topic) {
    return (
      <div className="space-y-4 py-12 text-center">
        <p className="text-sm text-[var(--muted)]">Topic not found.</p>
        <Link
          href="/course"
          className="inline-flex items-center gap-1 text-sm font-bold text-[var(--hero-purple)]"
        >
          <ArrowLeft size={16} /> Back to Courses
        </Link>
      </div>
    );
  }

  const q = query.trim().toLowerCase();

  return (
    <div className="w-full space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-4 border-b border-[var(--border)] pb-5">
        <div className="space-y-1.5">
          <Link
            href="/course"
            className="inline-flex items-center gap-1.5 text-xs font-semibold text-[var(--muted)] hover:text-[var(--ink)]"
          >
            <ArrowLeft size={14} /> Back to {state.level} Course
          </Link>
          <h1 className="font-display text-3xl leading-tight sm:text-4xl">
            {topic.title}
          </h1>
        </div>

        <div className="flex flex-wrap items-center gap-2.5">
          <div className="relative w-64 sm:w-72">
            <Search
              size={15}
              className="pointer-events-none absolute top-1/2 left-3.5 -translate-y-1/2 text-[var(--muted)]"
            />
            <input
              type="text"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Filter German or English..."
              className="w-full rounded-full border border-[var(--border)] bg-[var(--card-surface)] py-2 pr-4 pl-10 text-sm outline-none focus:border-[var(--hero-purple)]"
            />
          </div>
          <Link
            href={`/quiz?topic=${idx}`}
            className="inline-flex items-center gap-1.5 rounded-full bg-[var(--hero-purple)] px-4 py-2 text-xs font-bold text-white"
          >
            <HelpCircle size={14} /> Topic Quiz
          </Link>
          <Link
            href={`/games?topic=${idx}`}
            className="inline-flex items-center gap-1.5 rounded-full bg-[#EA4E3D] px-4 py-2 text-xs font-bold text-white"
          >
            <Gamepad2 size={14} /> Games
          </Link>
        </div>
      </header>

      <div className="space-y-7">
        {topic.sections.map((section, sIdx) => {
          const items = section.items.filter((it) => {
            if (!q) return true;
            return (
              it.front.toLowerCase().includes(q) ||
              it.back.toLowerCase().includes(q) ||
              (it.article ?? "").toLowerCase().includes(q)
            );
          });
          if (items.length === 0) return null;

          return (
            <section key={sIdx} className="space-y-3">
              <div className="flex items-baseline justify-between">
                <h2 className="text-sm font-extrabold tracking-wider text-[var(--muted)] uppercase">
                  {section.title}
                </h2>
                <span className="text-xs text-[var(--muted)]">
                  {items.length} items
                </span>
              </div>

              <div className="grid grid-cols-1 gap-3 lg:grid-cols-2 2xl:grid-cols-3">
                {items.map((raw, iIdx) => {
                  const item: VocabItem = {
                    id: `${state.level}_${idx}_${sIdx}_${iIdx}`,
                    topicIndex: idx,
                    topicTitle: topic.title,
                    sectionTitle: section.title,
                    orderIndex: raw.orderIndex ?? iIdx,
                    front: raw.front,
                    article: raw.article,
                    plural: raw.plural,
                    pronunciation: raw.pronunciation,
                    back: raw.back,
                    notes: raw.notes,
                  };
                  const spoken = formatFrontWithArticle(item);
                  const isLong = spoken.length > 26 || item.back.length > 28;
                  const art = item.article?.trim().toLowerCase();
                  const articlePill =
                    art === "der"
                      ? "bg-blue-500/12 text-blue-700 dark:text-blue-300"
                      : art === "die"
                        ? "bg-rose-500/12 text-rose-700 dark:text-rose-300"
                        : art === "das"
                          ? "bg-emerald-500/12 text-emerald-700 dark:text-emerald-300"
                          : "";

                  return (
                    <div
                      key={item.id}
                      className="rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4 transition-colors hover:border-[var(--hero-purple)]"
                    >
                      <div className="flex items-start justify-between gap-3">
                        <div className="min-w-0 flex-1">
                          {isLong ? (
                            <div className="space-y-1.5">
                              <p className="text-base font-bold leading-snug">
                                {item.article && (
                                  <span
                                    className={`mr-1.5 inline-block rounded px-1.5 py-0.5 text-xs font-extrabold ${articlePill || articleColorClass(item.article)}`}
                                  >
                                    {item.article}
                                  </span>
                                )}
                                {item.front}
                              </p>
                              <p className="text-sm font-medium leading-snug text-[var(--muted)]">
                                {item.back}
                              </p>
                            </div>
                          ) : (
                            <div className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
                              <p className="text-base font-bold">
                                {item.article && (
                                  <span
                                    className={`mr-1.5 inline-block rounded px-1.5 py-0.5 text-xs font-extrabold ${articlePill || articleColorClass(item.article)}`}
                                  >
                                    {item.article}
                                  </span>
                                )}
                                {item.front}
                              </p>
                              <p className="text-sm font-medium text-[var(--muted)]">
                                {item.back}
                              </p>
                            </div>
                          )}

                          {(item.plural || item.pronunciation) && (
                            <div className="mt-2 flex flex-wrap gap-2 text-xs text-[var(--muted)]">
                              {item.plural && (
                                <span className="rounded-md bg-[var(--canvas)] px-2 py-0.5 font-semibold">
                                  Pl: {item.plural}
                                </span>
                              )}
                              {item.pronunciation && (
                                <span className="italic">
                                  {item.pronunciation}
                                </span>
                              )}
                            </div>
                          )}
                        </div>
                        <AudioButton text={spoken} size="md" />
                      </div>
                    </div>
                  );
                })}
              </div>
            </section>
          );
        })}
      </div>
    </div>
  );
}
