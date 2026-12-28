"use client";

import React, { use, useEffect, useState } from "react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import {
  ArrowLeft,
  CheckCircle2,
  HelpCircle,
  Lightbulb,
  RotateCcw,
  XCircle,
} from "lucide-react";
import { playQuizSfx } from "@/lib/audio";
import { loadGrammarGuide } from "@/lib/data";
import { useAppStore } from "@/lib/store";
import type { GrammarChapter } from "@/lib/types";
import { AudioButton } from "@/components/AudioButton";
import { CardListShimmer } from "@/components/Shimmer";

export default function GrammarChapterPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = use(params);
  const searchParams = useSearchParams();
  const { recordQuizCompleted } = useAppStore();
  const [chapter, setChapter] = useState<GrammarChapter | null>(null);
  const [loading, setLoading] = useState(true);
  const [quizMode, setQuizMode] = useState(searchParams.get("quiz") === "1");
  const [qIdx, setQIdx] = useState(0);
  const [selectedOpt, setSelectedOpt] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [finished, setFinished] = useState(false);

  useEffect(() => {
    let active = true;
    loadGrammarGuide()
      .then((g) => {
        if (active) {
          setChapter(g.chapters.find((c) => c.id === id) ?? null);
        }
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [id]);

  if (loading) return <CardListShimmer count={5} />;
  if (!chapter) {
    return (
      <div className="space-y-4 py-12 text-center">
        <p className="text-sm text-[var(--muted)]">Chapter not found.</p>
        <Link
          href="/grammar"
          className="inline-flex items-center gap-1 text-sm font-bold text-[var(--hero-purple)]"
        >
          <ArrowLeft size={16} /> Back to Grammar
        </Link>
      </div>
    );
  }

  if (quizMode && chapter.quiz?.length > 0) {
    const q = chapter.quiz[qIdx];
    const handleSelect = (optIdx: number) => {
      if (selectedOpt !== null) return;
      setSelectedOpt(optIdx);
      const correct = optIdx === q.correctIndex;
      playQuizSfx(correct);
      if (correct) setScore((s) => s + 1);
    };

    const next = () => {
      if (qIdx + 1 >= chapter.quiz.length) {
        setFinished(true);
        recordQuizCompleted(score * 10 + 15);
      } else {
        setQIdx((i) => i + 1);
        setSelectedOpt(null);
      }
    };

    return (
      <div className="space-y-5">
        <div className="flex items-center justify-between">
          <button
            type="button"
            onClick={() => setQuizMode(false)}
            className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-3 py-1.5 text-xs font-bold"
          >
            <ArrowLeft size={14} /> Lesson
          </button>
          <span className="text-xs font-extrabold text-[var(--muted)]">
            {finished
              ? "Quiz Complete"
              : `Question ${qIdx + 1} / ${chapter.quiz.length}`}
          </span>
        </div>

        {finished ? (
          <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
            <h2 className="text-2xl font-extrabold">
              {score} / {chapter.quiz.length} Correct!
            </h2>
            <p className="mt-2 text-sm text-[var(--muted)]">
              {chapter.title} · +{score * 10 + 15} XP earned
            </p>
            <div className="mt-6 flex justify-center gap-3">
              <button
                type="button"
                onClick={() => {
                  setQIdx(0);
                  setSelectedOpt(null);
                  setScore(0);
                  setFinished(false);
                }}
                className="inline-flex items-center gap-2 rounded-full bg-[var(--hero-purple)] px-5 py-2.5 text-sm font-extrabold text-white"
              >
                <RotateCcw size={16} /> Retry Quiz
              </button>
              <Link
                href="/grammar"
                className="inline-flex items-center rounded-full border border-[var(--border)] px-5 py-2.5 text-sm font-bold"
              >
                All Chapters
              </Link>
            </div>
          </div>
        ) : (
          <div className="space-y-4">
            <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-6">
              <p className="text-xs font-extrabold text-[var(--hero-purple)] uppercase">
                {chapter.level} Grammar Quiz
              </p>
              <h2 className="mt-2 text-lg font-extrabold leading-snug">
                {q.prompt}
              </h2>
            </div>

            <div className="space-y-2.5">
              {q.options.map((opt, idx) => {
                const isPicked = selectedOpt === idx;
                const isCorrect = idx === q.correctIndex;
                let style =
                  "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--hero-purple)]";
                if (selectedOpt !== null) {
                  if (isCorrect)
                    style =
                      "border-emerald-500 bg-emerald-500/15 text-emerald-700 dark:text-emerald-300";
                  else if (isPicked)
                    style =
                      "border-rose-500 bg-rose-500/15 text-rose-700 dark:text-rose-300";
                }
                return (
                  <button
                    key={idx}
                    type="button"
                    onClick={() => handleSelect(idx)}
                    className={`flex w-full items-center justify-between rounded-2xl border p-4 text-left text-sm font-bold transition-all ${style}`}
                  >
                    <span>{opt}</span>
                    {selectedOpt !== null && isCorrect && (
                      <CheckCircle2 size={18} className="text-emerald-600" />
                    )}
                    {selectedOpt !== null && isPicked && !isCorrect && (
                      <XCircle size={18} className="text-rose-600" />
                    )}
                  </button>
                );
              })}
            </div>

            {selectedOpt !== null && (
              <div className="space-y-3 rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4">
                <p className="text-xs leading-relaxed text-[var(--muted)]">
                  {q.explanation}
                </p>
                <button
                  type="button"
                  onClick={next}
                  className="w-full rounded-full bg-[var(--hero-purple)] py-3 text-sm font-extrabold text-white"
                >
                  {qIdx + 1 >= chapter.quiz.length
                    ? "See Results"
                    : "Next Question"}
                </button>
              </div>
            )}
          </div>
        )}
      </div>
    );
  }

  return (
    <div className="w-full space-y-8">
      <header className="flex flex-wrap items-end justify-between gap-6 border-b border-[var(--border)] pb-8">
        <div className="space-y-3">
          <Link
            href="/grammar"
            className="inline-flex items-center gap-1.5 text-xs font-semibold text-[var(--muted)] hover:text-[var(--ink)]"
          >
            <ArrowLeft size={14} /> Back to {chapter.level} Grammar
          </Link>
          <p className="text-sm font-medium text-[var(--muted)]">
            {chapter.level} · Chapter {chapter.number} ·{" "}
            <em className="font-display">{chapter.subtitle}</em>
          </p>
          <h1 className="font-display text-4xl leading-tight sm:text-5xl">
            {chapter.title}
          </h1>
          <p className="max-w-3xl text-base leading-[1.75] text-[var(--muted)]">
            {chapter.summary}
          </p>
        </div>

        {chapter.quiz?.length > 0 && (
          <button
            type="button"
            onClick={() => {
              setQuizMode(true);
              setQIdx(0);
              setSelectedOpt(null);
              setScore(0);
              setFinished(false);
            }}
            className="inline-flex items-center gap-2 rounded-full bg-[var(--ink)] px-6 py-3 text-sm font-bold text-[var(--canvas)] transition-transform hover:-translate-y-0.5"
          >
            <HelpCircle size={16} />
            Chapter Quiz ({chapter.quiz.length} Qs)
          </button>
        )}
      </header>

      {/* Full-Width Grammar Lesson Content */}
      <div className="space-y-8">
        {chapter.sections.map((sec, sIdx) => (
          <section
            id={`sec-${sIdx}`}
            key={sIdx}
            className="scroll-mt-24 space-y-5 rounded-xl border border-[var(--border)] bg-[var(--card-surface)] p-6 sm:p-8"
          >
            <h2 className="font-display text-2xl sm:text-3xl">
              {sec.heading}
            </h2>
            {sec.explanation && (
              <p className="text-[15.5px] leading-[1.8] text-[var(--muted)]">
                {sec.explanation}
              </p>
            )}

            {sec.tables?.map((tbl, tIdx) => (
              <div key={tIdx} className="space-y-2">
                {tbl.caption && (
                  <p className="text-xs font-bold text-[var(--muted)] uppercase tracking-wider">
                    {tbl.caption}
                  </p>
                )}
                <div className="overflow-x-auto rounded-lg border border-[var(--border)]">
                  <table className="w-full text-left text-sm">
                    <thead className="bg-[var(--canvas-subtle)] font-bold">
                      <tr>
                        {tbl.headers.map((h, hi) => (
                          <th key={hi} className="px-4 py-3">
                            {h}
                          </th>
                        ))}
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-[var(--border)]">
                      {tbl.rows.map((row, ri) => (
                        <tr
                          key={ri}
                          className={
                            ri % 2 === 1 ? "bg-[var(--canvas)]/60" : ""
                          }
                        >
                          {row.map((cell, ci) => (
                            <td
                              key={ci}
                              className={`px-4 py-3 leading-relaxed ${ci === 0 ? "font-bold" : ""}`}
                            >
                              {cell}
                            </td>
                          ))}
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </div>
            ))}

            {sec.examples && sec.examples.length > 0 && (
              <div className="grid grid-cols-1 gap-3 md:grid-cols-2">
                {sec.examples.map((ex, eIdx) => (
                  <div
                    key={eIdx}
                    className="flex items-start justify-between gap-3 rounded-lg border border-[var(--border)] bg-[var(--canvas)]/60 p-4"
                  >
                    <div className="min-w-0 flex-1 space-y-1">
                      <p className="text-[15px] font-bold leading-relaxed">
                        {ex.german}
                      </p>
                      <p className="text-sm text-[var(--muted)] leading-relaxed">
                        {ex.english}
                      </p>
                      {ex.note && (
                        <p className="text-xs font-semibold text-[var(--hero-purple)]">
                          {ex.note}
                        </p>
                      )}
                    </div>
                    <AudioButton text={ex.german} size="sm" />
                  </div>
                ))}
              </div>
            )}

            {sec.tips && sec.tips.length > 0 && (
              <div className="space-y-2 rounded-lg border-l-4 border-[#F7B93E] bg-[#F7B93E]/12 p-4 text-sm leading-relaxed">
                {sec.tips.map((tip, tipIdx) => (
                  <p
                    key={tipIdx}
                    className="flex items-start gap-2.5 font-medium"
                  >
                    <Lightbulb
                      size={16}
                      className="mt-1 shrink-0 text-[#9B6B08] dark:text-[#E5A932]"
                    />
                    <span>{tip}</span>
                  </p>
                ))}
              </div>
            )}
          </section>
        ))}
      </div>

      {chapter.quiz?.length > 0 && (
        <button
          type="button"
          onClick={() => {
            setQuizMode(true);
            setQIdx(0);
            setSelectedOpt(null);
            setScore(0);
            setFinished(false);
          }}
          className="flex w-full items-center justify-center gap-2 rounded-full bg-[var(--hero-purple)] py-4 text-sm font-extrabold text-white shadow-lg"
        >
          <HelpCircle size={18} />
          Practice Chapter Quiz ({chapter.quiz.length} Qs)
        </button>
      )}
    </div>
  );
}
