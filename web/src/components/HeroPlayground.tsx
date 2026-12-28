"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { Check, RefreshCw, X } from "lucide-react";
import { playQuizSfx, speakGerman } from "@/lib/audio";
import { formatFrontWithArticle, getLevelSpec } from "@/lib/data";
import { generateDynamicSentence } from "@/lib/sentenceGenerator";
import { useAppStore } from "@/lib/store";
import type { GeneratedSentence, VocabItem } from "@/lib/types";
import { AudioButton } from "./AudioButton";

type PlaygroundTab = "quiz" | "sentence" | "card";

export function HeroPlayground({ items }: { items: VocabItem[] }) {
  const { state, recordGameCompleted } = useAppStore();
  const spec = getLevelSpec(state.level);

  const [tab, setTab] = useState<PlaygroundTab>("quiz");
  const [sentence, setSentence] = useState<GeneratedSentence | null>(null);
  const [quizNoun, setQuizNoun] = useState<VocabItem | null>(null);
  const [pickedArt, setPickedArt] = useState<string | null>(null);
  const [streakCount, setStreakCount] = useState(0);
  const [cardItem, setCardItem] = useState<VocabItem | null>(null);
  const [flipped, setFlipped] = useState(false);

  const pickNextQuiz = () => {
    const nouns = items.filter((i) =>
      ["der", "die", "das"].includes((i.article ?? "").toLowerCase()),
    );
    if (nouns.length > 0) {
      setQuizNoun(nouns[Math.floor(Math.random() * nouns.length)]);
      setPickedArt(null);
    }
  };

  const pickNextCard = () => {
    if (items.length > 0) {
      setCardItem(items[Math.floor(Math.random() * items.length)]);
      setFlipped(false);
    }
  };

  useEffect(() => {
    setSentence(generateDynamicSentence(state.level));
  }, [state.level]);

  useEffect(() => {
    if (items.length > 0) {
      pickNextQuiz();
      pickNextCard();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [items.length, state.level]);

  return (
    <div className="overflow-hidden rounded-xl border border-[var(--border)] bg-[var(--card-surface)]">
      {/* Clean flat tab strip */}
      <div className="flex items-center justify-between border-b border-[var(--border)] px-5">
        <div className="flex items-center gap-5">
          {(
            [
              { id: "quiz", label: "Article Drill" },
              { id: "sentence", label: "Sentence" },
              { id: "card", label: "Flashcard" },
            ] as const
          ).map((t) => {
            const active = tab === t.id;
            return (
              <button
                key={t.id}
                type="button"
                onClick={() => setTab(t.id)}
                className={`relative py-3.5 text-xs font-bold transition-colors ${
                  active
                    ? "text-[var(--ink)]"
                    : "text-[var(--muted)] hover:text-[var(--ink)]"
                }`}
              >
                {t.label}
                {active && (
                  <span
                    className="absolute inset-x-0 bottom-0 h-0.5"
                    style={{ backgroundColor: spec.accent }}
                  />
                )}
              </button>
            );
          })}
        </div>

        <span className="font-mono text-[11px] font-bold text-[var(--muted)]">
          {spec.code}
        </span>
      </div>

      {/* TAB 1: Article Drill */}
      {tab === "quiz" && (
        <div className="space-y-5 p-6">
          {quizNoun ? (
            <>
              <div className="flex items-start justify-between gap-4">
                <div>
                  <p className="text-[11px] font-semibold tracking-wider text-[var(--muted)] uppercase">
                    Choose the article
                  </p>
                  <p className="mt-2 text-2xl font-extrabold tracking-tight">
                    <span className="mr-2 inline-block border-b-2 border-[var(--ink)]/30 px-1.5 text-[var(--hero-purple)]">
                      {pickedArt ? quizNoun.article : "___"}
                    </span>
                    {quizNoun.front}
                  </p>
                  <p className="mt-1 text-sm text-[var(--muted)]">
                    {quizNoun.back}
                  </p>
                </div>
                <AudioButton text={formatFrontWithArticle(quizNoun)} size="md" />
              </div>

              <div className="grid grid-cols-3 gap-2.5">
                {(
                  [
                    { art: "der", hint: "masc.", color: "#1565C0" },
                    { art: "die", hint: "fem.", color: "#D6453A" },
                    { art: "das", hint: "neut.", color: "#2D6E52" },
                  ] as const
                ).map((opt) => {
                  const correct = (quizNoun.article ?? "").toLowerCase();
                  const isRight = opt.art === correct;
                  const isPicked = pickedArt === opt.art;
                  let cls =
                    "border-[var(--border)] bg-[var(--canvas)]/60 hover:border-[var(--ink)]/40";
                  if (pickedArt) {
                    if (isRight) cls = "border-[#2D6E52] bg-[#2D6E52]/12";
                    else if (isPicked) cls = "border-[#EA4E3D] bg-[#EA4E3D]/12";
                  }
                  return (
                    <button
                      key={opt.art}
                      type="button"
                      onClick={() => {
                        if (pickedArt) return;
                        setPickedArt(opt.art);
                        playQuizSfx(isRight);
                        if (isRight) {
                          setStreakCount((c) => c + 1);
                          recordGameCompleted(10);
                        } else {
                          setStreakCount(0);
                        }
                        void speakGerman(formatFrontWithArticle(quizNoun), {
                          level: state.level,
                          rate: state.voiceSpeed,
                        });
                      }}
                      className={`flex items-baseline justify-center gap-1.5 rounded-lg border py-3 transition-colors ${cls}`}
                    >
                      <span
                        className="text-base font-extrabold"
                        style={{ color: opt.color }}
                      >
                        {opt.art}
                      </span>
                      <span className="text-[11px] text-[var(--muted)]">
                        {opt.hint}
                      </span>
                    </button>
                  );
                })}
              </div>

              <div className="flex items-center justify-between border-t border-[var(--border)] pt-4 text-xs">
                {pickedArt ? (
                  <span className="inline-flex items-center gap-1.5 font-semibold">
                    {pickedArt === (quizNoun.article ?? "").toLowerCase() ? (
                      <>
                        <Check size={14} className="text-[#2D6E52]" />
                        <span className="text-[#2D6E52]">
                          Correct{streakCount > 1 ? ` · ${streakCount} streak` : ""}
                        </span>
                      </>
                    ) : (
                      <>
                        <X size={14} className="text-[#EA4E3D]" />
                        <span className="text-[#EA4E3D]">
                          {quizNoun.article} {quizNoun.front}
                        </span>
                      </>
                    )}
                  </span>
                ) : (
                  <span className="text-[var(--muted)]">
                    Select der, die, or das
                  </span>
                )}

                <button
                  type="button"
                  onClick={pickNextQuiz}
                  className="inline-flex items-center gap-1.5 font-bold text-[var(--ink)] hover:text-[var(--hero-purple)]"
                >
                  <RefreshCw size={12} /> Next
                </button>
              </div>
            </>
          ) : (
            <div className="h-44 animate-pulse rounded-lg bg-[var(--canvas)]" />
          )}
        </div>
      )}

      {/* TAB 2: Sentence Practice */}
      {tab === "sentence" && sentence && (
        <div className="space-y-5 p-6">
          <div className="flex items-start justify-between gap-4">
            <div className="space-y-1.5">
              <p className="text-[11px] font-semibold tracking-wider text-[var(--muted)] uppercase">
                Example in context
              </p>
              <p className="text-xl font-extrabold leading-snug tracking-tight">
                {sentence.german}
              </p>
              <p className="text-sm text-[var(--muted)]">{sentence.english}</p>
            </div>
            <AudioButton text={sentence.german} size="md" />
          </div>

          <div className="flex items-center justify-between border-t border-[var(--border)] pt-4 text-xs text-[var(--muted)]">
            <span>{sentence.grammarHint}</span>
            <button
              type="button"
              onClick={() => setSentence(generateDynamicSentence(state.level))}
              className="inline-flex items-center gap-1.5 font-bold text-[var(--ink)] hover:text-[var(--hero-purple)]"
            >
              <RefreshCw size={12} /> Another
            </button>
          </div>
        </div>
      )}

      {/* TAB 3: Quick Flashcard */}
      {tab === "card" && cardItem && (
        <div className="space-y-4 p-6">
          <div
            onClick={() => setFlipped((f) => !f)}
            className="flex min-h-[156px] cursor-pointer flex-col items-center justify-center rounded-lg border border-[var(--border)] bg-[var(--canvas)]/60 p-6 text-center transition-colors hover:border-[var(--ink)]/35"
          >
            <div className="flex items-center gap-3">
              <p className="text-2xl font-extrabold tracking-tight">
                {formatFrontWithArticle(cardItem)}
              </p>
              <AudioButton text={formatFrontWithArticle(cardItem)} size="sm" />
            </div>
            {flipped ? (
              <p className="mt-3 text-base font-bold text-[var(--hero-purple)]">
                {cardItem.back}
              </p>
            ) : (
              <p className="mt-4 text-xs text-[var(--muted)]">
                Click to reveal translation
              </p>
            )}
          </div>

          <div className="flex items-center justify-between border-t border-[var(--border)] pt-4 text-xs text-[var(--muted)]">
            <Link
              href="/study"
              className="font-bold text-[var(--hero-purple)] hover:underline"
            >
              Open full flashcards →
            </Link>
            <button
              type="button"
              onClick={pickNextCard}
              className="inline-flex items-center gap-1.5 font-bold text-[var(--ink)] hover:text-[var(--hero-purple)]"
            >
              <RefreshCw size={12} /> Next card
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
