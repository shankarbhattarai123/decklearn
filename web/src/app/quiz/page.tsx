"use client";

import React, { Suspense, useEffect, useState } from "react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import {
  ArrowLeft,
  BookOpen,
  CheckCircle2,
  Play,
  RotateCcw,
  Sparkles,
  XCircle,
} from "lucide-react";
import { playQuizSfx } from "@/lib/audio";
import {
  flattenDeckItems,
  formatFrontWithArticle,
  getLevelSpec,
  loadDeck,
} from "@/lib/data";
import { generateUniqueSentences } from "@/lib/sentenceGenerator";
import { useAppStore } from "@/lib/store";
import type { DeckData, VocabItem } from "@/lib/types";
import { AudioButton } from "@/components/AudioButton";
import { CardListShimmer } from "@/components/Shimmer";

type QuizMode = "de_en" | "en_de" | "article" | "live_sentences";
type QuizLength = 10 | 20 | "all";

interface QuizQuestion {
  prompt: string;
  speakText?: string;
  options: string[];
  correctIndex: number;
  hint?: string;
  ruleTitle?: string;
  structure?: string;
  explanation?: string;
}

function shuffle<T>(arr: T[]): T[] {
  const copy = [...arr];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

/**
 * Picks up to 5 highly relatable, confusable distractors for a vocab item:
 * prioritizes same subcategory -> same topic -> same grammatical shape/gender ->
 * shared prefix/lookalikes -> closest length, so learners must truly know the answer.
 */
function pickConfusableVocabDistractors(
  target: VocabItem,
  allItems: VocabItem[],
  isDeEn: boolean,
): string[] {
  const valueOf = (it: VocabItem) =>
    (isDeEn ? it.back : formatFrontWithArticle(it)).trim();
  const targetVal = valueOf(target);
  const targetValLow = targetVal.toLowerCase();
  const targetBackLow = target.back.trim().toLowerCase();
  const targetArt = (target.article ?? "").trim().toLowerCase();
  const targetHasArt = targetArt.length > 0;
  const targetFrontLow = target.front.trim().toLowerCase();
  const targetWords = target.front.trim().split(/\s+/).length;
  const targetBackWords = target.back.trim().split(/\s+/).length;

  const scored = shuffle(allItems)
    .filter(
      (cand) =>
        cand.id !== target.id &&
        cand.back.trim().toLowerCase() !== targetBackLow &&
        valueOf(cand).toLowerCase() !== targetValLow,
    )
    .map((cand) => {
      let score = 0;
      if (
        cand.topicIndex === target.topicIndex &&
        cand.sectionTitle === target.sectionTitle
      ) {
        score += 70;
      } else if (cand.topicIndex === target.topicIndex) {
        score += 40;
      }
      const candArt = (cand.article ?? "").trim().toLowerCase();
      const candHasArt = candArt.length > 0;
      if (candHasArt === targetHasArt) score += 22;
      if (targetHasArt && candArt === targetArt) score += 16;

      const candWords = cand.front.trim().split(/\s+/).length;
      const candBackWords = cand.back.trim().split(/\s+/).length;
      if (candWords === targetWords) score += 14;
      else if (Math.abs(candWords - targetWords) === 1) score += 7;
      if (candBackWords === targetBackWords) score += 10;

      const cf = cand.front.trim().toLowerCase();
      const cb = cand.back.trim().toLowerCase();
      if (cf[0] && targetFrontLow[0] && cf[0] === targetFrontLow[0]) {
        score += 10;
        if (cf.slice(0, 2) === targetFrontLow.slice(0, 2)) score += 8;
      }
      if (cb[0] && targetBackLow[0] && cb[0] === targetBackLow[0]) {
        score += 6;
      }

      score -=
        Math.abs(cand.front.length - target.front.length) +
        Math.abs(cand.back.length - target.back.length);

      return { val: valueOf(cand), score };
    })
    .sort((a, b) => b.score - a.score);

  const seen = new Set<string>([targetValLow]);
  const picked: string[] = [];
  for (const entry of scored) {
    if (picked.length >= 5) break;
    const key = entry.val.toLowerCase();
    if (!entry.val || seen.has(key)) continue;
    seen.add(key);
    picked.push(entry.val);
  }
  return picked;
}

function QuizInner() {
  const searchParams = useSearchParams();
  const initialTopic = searchParams.get("topic");
  const { state, recordQuizCompleted } = useAppStore();
  const spec = getLevelSpec(state.level);

  const [deck, setDeck] = useState<DeckData | null>(null);
  const [allItems, setAllItems] = useState<VocabItem[]>([]);
  const [loading, setLoading] = useState(true);

  const [mode, setMode] = useState<QuizMode>("de_en");
  const [length, setLength] = useState<QuizLength>(10);
  const [topicFilter, setTopicFilter] = useState<number | "all">(
    initialTopic !== null ? Number(initialTopic) : "all",
  );

  const [questions, setQuestions] = useState<QuizQuestion[]>([]);
  const [active, setActive] = useState(false);
  const [qIdx, setQIdx] = useState(0);
  const [picked, setPicked] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [finished, setFinished] = useState(false);

  useEffect(() => {
    let mounted = true;
    setLoading(true);
    loadDeck(state.level)
      .then((d) => {
        if (!mounted) return;
        setDeck(d);
        setAllItems(flattenDeckItems(state.level, d));
      })
      .finally(() => {
        if (mounted) setLoading(false);
      });
    return () => {
      mounted = false;
    };
  }, [state.level]);

  function startQuiz() {
    const pool =
      topicFilter === "all"
        ? allItems
        : allItems.filter((i) => i.topicIndex === topicFilter);

    if (mode === "live_sentences") {
      const count = length === "all" ? 20 : length;
      const sentences = generateUniqueSentences(state.level, count + 6);
      const qs: QuizQuestion[] = sentences.slice(0, count).map((s, idx) => {
        const seen = new Set<string>([s.english.toLowerCase()]);
        const distractors: string[] = [];
        for (const d of shuffle(s.distractors)) {
          if (distractors.length >= 5) break;
          if (!seen.has(d.toLowerCase())) {
            seen.add(d.toLowerCase());
            distractors.push(d);
          }
        }
        if (distractors.length < 5) {
          for (const fallback of shuffle(
            sentences.filter((_, i) => i !== idx).map((x) => x.english),
          )) {
            if (distractors.length >= 5) break;
            if (!seen.has(fallback.toLowerCase())) {
              seen.add(fallback.toLowerCase());
              distractors.push(fallback);
            }
          }
        }
        const options = shuffle([s.english, ...distractors]);
        return {
          prompt: s.german,
          speakText: s.german,
          options,
          correctIndex: options.indexOf(s.english),
          hint: s.grammarHint,
          ruleTitle: s.ruleTitle,
          structure: s.structure,
          explanation: s.explanation,
        };
      });
      setQuestions(qs);
    } else if (mode === "article") {
      const nouns = shuffle(
        pool.filter((i) =>
          ["der", "die", "das"].includes((i.article ?? "").toLowerCase()),
        ),
      );
      const chosen = length === "all" ? nouns : nouns.slice(0, length);
      const qs: QuizQuestion[] = chosen.map((it) => {
        const opts = ["der", "die", "das"];
        return {
          prompt: `${it.front} (${it.back})`,
          speakText: formatFrontWithArticle(it),
          options: opts,
          correctIndex: opts.indexOf((it.article ?? "").toLowerCase()),
          hint: it.plural ? `Plural: ${it.plural}` : undefined,
        };
      });
      setQuestions(qs);
    } else {
      const shuffled = shuffle(pool);
      const chosen = length === "all" ? shuffled : shuffled.slice(0, length);
      const qs: QuizQuestion[] = chosen.map((it) => {
        const isDeEn = mode === "de_en";
        const correct = isDeEn ? it.back : formatFrontWithArticle(it);
        const uniqueDistractors = pickConfusableVocabDistractors(
          it,
          allItems,
          isDeEn,
        );
        const options = shuffle([correct, ...uniqueDistractors]);
        return {
          prompt: isDeEn ? formatFrontWithArticle(it) : it.back,
          speakText: isDeEn ? formatFrontWithArticle(it) : undefined,
          options,
          correctIndex: options.indexOf(correct),
          hint: it.pronunciation ?? undefined,
        };
      });
      setQuestions(qs);
    }

    setQIdx(0);
    setPicked(null);
    setScore(0);
    setFinished(false);
    setActive(true);
  }

  if (loading || !deck) return <CardListShimmer count={4} />;

  if (!active) {
    return (
      <div className="w-full space-y-10">
        <header className="space-y-3 border-b border-[var(--border)] pb-8">
          <p className="text-sm font-medium text-[var(--muted)]">
            <span
              className="mr-2 inline-block h-2 w-2 rounded-full align-middle"
              style={{ backgroundColor: spec.accent }}
            />
            German {spec.code} · Quiz
          </p>
          <h1 className="font-display text-4xl leading-tight sm:text-5xl">
            Test what you know.
          </h1>
          <p className="max-w-xl text-base text-[var(--muted)]">
            Six-option questions randomized every round, with instant audio
            feedback.
          </p>
        </header>

        <div className="max-w-3xl space-y-8">
          <div>
            <label className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
              Quiz Mode
            </label>
            <div className="mt-3 grid grid-cols-2 gap-3 sm:grid-cols-4">
              {(
                [
                  { id: "de_en", label: "German → English" },
                  { id: "en_de", label: "English → German" },
                  { id: "article", label: "Article (der/die/das)" },
                  { id: "live_sentences", label: "Live Sentences" },
                ] as const
              ).map((m) => (
                <button
                  key={m.id}
                  type="button"
                  onClick={() => setMode(m.id)}
                  className={`rounded-full border px-4 py-2.5 text-xs font-bold transition-colors ${
                    mode === m.id
                      ? "border-[var(--ink)] bg-[var(--ink)] text-[var(--canvas)]"
                      : "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--ink)]"
                  }`}
                >
                  {m.id === "live_sentences" && (
                    <Sparkles size={12} className="mr-1 inline" />
                  )}
                  {m.label}
                </button>
              ))}
            </div>
          </div>

          {mode !== "live_sentences" && (
            <div>
              <label className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
                Topic
              </label>
              <select
                value={String(topicFilter)}
                onChange={(e) =>
                  setTopicFilter(
                    e.target.value === "all" ? "all" : Number(e.target.value),
                  )
                }
                className="mt-3 w-full rounded-xl border border-[var(--border)] bg-[var(--card-surface)] px-4 py-3 text-sm font-semibold outline-none focus:border-[var(--ink)]"
              >
                <option value="all">All {spec.code} Topics</option>
                {deck.topics.map((t, i) => (
                  <option key={i} value={i}>
                    {i + 1}. {t.title}
                  </option>
                ))}
              </select>
            </div>
          )}

          <div>
            <label className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
              Length
            </label>
            <div className="mt-3 flex flex-wrap gap-3">
              {([10, 20, "all"] as const).map((len) => (
                <button
                  key={String(len)}
                  type="button"
                  onClick={() => setLength(len)}
                  className={`min-w-24 rounded-full border px-5 py-2.5 text-xs font-bold transition-colors ${
                    length === len
                      ? "border-[var(--ink)] bg-[var(--ink)] text-[var(--canvas)]"
                      : "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--ink)]"
                  }`}
                >
                  {len === "all" ? "All questions" : `${len} questions`}
                </button>
              ))}
            </div>
          </div>

          <button
            type="button"
            onClick={startQuiz}
            className="inline-flex items-center gap-2 rounded-full bg-[var(--ink)] px-8 py-3.5 text-sm font-bold text-[var(--canvas)] transition-transform hover:-translate-y-0.5"
          >
            <Play size={15} /> Start Quiz
          </button>
        </div>
      </div>
    );
  }

  const current = questions[qIdx];

  return (
    <div className="w-full space-y-5">
      <header className="flex items-center justify-between">
        <button
          type="button"
          onClick={() => setActive(false)}
          className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-3 py-1.5 text-xs font-bold"
        >
          <ArrowLeft size={14} /> Setup
        </button>
        <span className="text-xs font-extrabold text-[var(--muted)]">
          {finished ? "Results" : `Question ${qIdx + 1} / ${questions.length}`}
        </span>
      </header>

      {finished || !current ? (
        <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
          <h2 className="text-2xl font-extrabold">
            {score} / {questions.length} Correct!
          </h2>
          <p className="mt-1 text-sm text-[var(--muted)]">
            Accuracy:{" "}
            {questions.length > 0
              ? Math.round((score / questions.length) * 100)
              : 0}
            %
          </p>
          <div className="mt-6 flex justify-center gap-3">
            <button
              type="button"
              onClick={startQuiz}
              className="inline-flex items-center gap-2 rounded-full bg-[var(--hero-purple)] px-5 py-3 text-sm font-extrabold text-white"
            >
              <RotateCcw size={16} /> New Random Quiz
            </button>
            <Link
              href="/"
              className="inline-flex items-center rounded-full border border-[var(--border)] px-5 py-3 text-sm font-bold"
            >
              Home
            </Link>
          </div>
        </div>
      ) : (
        <div className="space-y-4">
          <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-6">
            <div className="flex items-start justify-between gap-3">
              <div>
                <p className="text-xs font-extrabold text-[var(--hero-purple)] uppercase">
                  {mode === "live_sentences"
                    ? "Live Generated Sentence"
                    : mode === "article"
                      ? "Choose the right article"
                      : "Choose the matching meaning"}
                </p>
                <h2 className="font-display mt-3 text-3xl leading-snug sm:text-4xl">
                  {current.prompt}
                </h2>
              </div>
              {current.speakText && (
                <AudioButton text={current.speakText} size="md" />
              )}
            </div>
          </div>

          <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
            {current.options.map((opt, idx) => {
              const isPicked = picked === idx;
              const isCorrect = idx === current.correctIndex;
              let style =
                "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--hero-purple)]";
              if (picked !== null) {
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
                  onClick={() => {
                    if (picked !== null) return;
                    setPicked(idx);
                    const ok = idx === current.correctIndex;
                    playQuizSfx(ok);
                    if (ok) setScore((s) => s + 1);
                  }}
                  className={`flex items-center justify-between gap-2 rounded-2xl border p-4 text-left text-sm font-bold transition-all ${style}`}
                >
                  <span>{opt}</span>
                  {picked !== null && isCorrect && (
                    <CheckCircle2 size={18} className="shrink-0 text-emerald-600" />
                  )}
                  {picked !== null && isPicked && !isCorrect && (
                    <XCircle size={18} className="shrink-0 text-rose-600" />
                  )}
                </button>
              );
            })}
          </div>

          {picked !== null && (
            <div className="space-y-3 rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4">
              {current.explanation ? (
                <div className="space-y-2">
                  <div className="flex items-center gap-2 text-xs font-extrabold text-[var(--hero-purple)]">
                    <BookOpen size={15} />
                    <span>{current.ruleTitle ?? "Sentence Grammar Rule"}</span>
                  </div>
                  {current.structure && (
                    <div className="rounded-lg bg-[var(--canvas)] px-3 py-1.5 text-xs font-bold text-[var(--ink)]">
                      {current.structure}
                    </div>
                  )}
                  <p className="text-xs leading-relaxed text-[var(--muted)]">
                    {current.explanation}
                  </p>
                </div>
              ) : (
                current.hint && (
                  <p className="text-xs font-medium text-[var(--muted)]">
                    {current.hint}
                  </p>
                )
              )}
              <button
                type="button"
                onClick={() => {
                  if (qIdx + 1 >= questions.length) {
                    setFinished(true);
                    recordQuizCompleted(score * 10 + 15);
                  } else {
                    setQIdx((i) => i + 1);
                    setPicked(null);
                  }
                }}
                className="w-full rounded-full bg-[var(--hero-purple)] py-3 text-sm font-extrabold text-white"
              >
                {qIdx + 1 >= questions.length
                  ? "Finish & View Score"
                  : "Next Question"}
              </button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

export default function QuizPage() {
  return (
    <Suspense fallback={<CardListShimmer count={4} />}>
      <QuizInner />
    </Suspense>
  );
}
