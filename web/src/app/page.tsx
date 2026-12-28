"use client";

import React, { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import {
  ArrowRight,
  BookOpen,
  Check,
  CheckCircle2,
  Flame,
  Gamepad2,
  HelpCircle,
  Library,
  RefreshCw,
  Volume2,
  X,
  Zap,
} from "lucide-react";
import { playQuizSfx, speakGerman } from "@/lib/audio";
import {
  CEFR_LEVELS,
  flattenDeckItems,
  formatFrontWithArticle,
  getLevelSpec,
  loadDeck,
} from "@/lib/data";
import { buildTodayQueue } from "@/lib/sm2";
import { useAppStore } from "@/lib/store";
import type { DeckData, VocabItem } from "@/lib/types";
import { AudioButton } from "@/components/AudioButton";
import { CardListShimmer } from "@/components/Shimmer";
import { VisitorCounter } from "@/components/VisitorCounter";
import { AnimatedIllustration } from "@/components/AnimatedIllustration";

const PAD = "px-5 sm:px-8 lg:px-12 xl:px-16";

function articleClass(article?: string | null) {
  switch ((article ?? "").trim().toLowerCase()) {
    case "der":
      return "text-[#1565C0] dark:text-[#64B5F6]";
    case "die":
      return "text-[#D6453A] dark:text-[#EF9A9A]";
    case "das":
      return "text-[#2D6E52] dark:text-[#81C784]";
    default:
      return "text-[var(--muted)]";
  }
}

const MILESTONES: Record<string, string> = {
  A1: "Introduce yourself, order food, ask the way.",
  A2: "Talk about your past, plans and daily routine.",
  B1: "Hold real conversations at work and while travelling.",
  B2: "Argue a point, follow the news, write with nuance.",
  C1: "Speak fluently in academic and professional settings.",
  C2: "Understand virtually everything, with native-like precision.",
};

const STEPS = [
  {
    n: "01",
    title: "Read",
    body: "Each topic is a clean vocabulary table — article, plural and pronunciation side by side.",
    href: "/course",
    link: "Open the course",
  },
  {
    n: "02",
    title: "Listen",
    body: "Tap any word or sentence to hear clear German, slowed down whenever you need it.",
    href: "/settings",
    link: "Adjust voice speed",
  },
  {
    n: "03",
    title: "Practise",
    body: "Six-option quizzes, a sentence builder and article drills that never play out the same way twice.",
    href: "/quiz",
    link: "Take a quiz",
  },
  {
    n: "04",
    title: "Remember",
    body: "Flashcards bring each word back right before you would forget it.",
    href: "/study",
    link: "Review flashcards",
  },
];

export default function HomePage() {
  const { state, recordGameCompleted } = useAppStore();
  const [deck, setDeck] = useState<DeckData | null>(null);
  const [loading, setLoading] = useState(true);
  const [drillNoun, setDrillNoun] = useState<VocabItem | null>(null);
  const [picked, setPicked] = useState<string | null>(null);
  const [streak, setStreak] = useState(0);
  const spec = getLevelSpec(state.level);
  const levelIndex = CEFR_LEVELS.findIndex((l) => l.code === state.level);

  useEffect(() => {
    let active = true;
    setLoading(true);
    loadDeck(state.level)
      .then((d) => active && setDeck(d))
      .finally(() => active && setLoading(false));
    return () => {
      active = false;
    };
  }, [state.level]);

  const items = useMemo(
    () => (deck ? flattenDeckItems(state.level, deck) : []),
    [deck, state.level],
  );

  const nouns = useMemo(
    () =>
      items.filter((i) =>
        ["der", "die", "das"].includes((i.article ?? "").toLowerCase()),
      ),
    [items],
  );

  // A calm ribbon of real nouns, spread across the whole level
  const ribbon = useMemo(() => {
    if (nouns.length === 0) return [];
    const step = Math.max(1, Math.floor(nouns.length / 28));
    return nouns.filter((_, i) => i % step === 0).slice(0, 28);
  }, [nouns]);

  const queue = useMemo(
    () => buildTodayQueue(items, state.cardStates, state.dailyNewLimit),
    [items, state.cardStates, state.dailyNewLimit],
  );

  const nextNoun = () => {
    if (nouns.length === 0) return;
    setDrillNoun(nouns[Math.floor(Math.random() * nouns.length)]);
    setPicked(null);
  };

  useEffect(() => {
    nextNoun();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [nouns.length, state.level]);

  const say = (text: string) =>
    void speakGerman(text, { level: state.level, rate: state.voiceSpeed });

  const returning = state.xp > 0 || state.today.reviews > 0;

  const mobileQuests = [
    {
      label: "Review 10 flashcards",
      current: Math.min(state.today.reviews, 10),
      target: 10,
    },
    {
      label: "Complete 1 quiz",
      current: Math.min(state.today.quizzes, 1),
      target: 1,
    },
    {
      label: "Play 1 mini-game",
      current: Math.min(state.today.games, 1),
      target: 1,
    },
  ];

  const mobileTileColors = ["#2D6E52", "#F7B93E", "#EA4E3D", "#7A63C9"];

  return (
    <div className="w-full">
      {/* ═════════════ MOBILE APP VIEW (< lg) — Matches Flutter HomeScreen 1:1 ═════════════ */}
      <div className="space-y-5 px-4 pt-5 pb-4 lg:hidden">
        {/* Mobile Header */}
        <header className="flex items-center justify-between gap-2">
          <div className="flex items-center gap-2.5">
            <img
              src="/icon/app_icon.png"
              alt="DeckStep"
              className="h-10 w-10 rounded-xl shadow-xs"
            />
            <div>
              <div className="flex items-center gap-2">
                <h1 className="text-xl font-extrabold tracking-tight">
                  DeckStep
                </h1>
                <span
                  className="rounded-full px-2 py-0.5 text-[10px] font-extrabold text-white"
                  style={{
                    backgroundColor: spec.accent,
                    color: spec.accent === "#F7B93E" ? "#0E0E10" : "#FFFFFF",
                  }}
                >
                  {spec.code}
                </span>
              </div>
              <p className="text-[11px] font-medium text-[var(--muted)]">
                {spec.deckName}
              </p>
            </div>
          </div>

          <div className="flex items-center gap-1.5">
            <span className="inline-flex items-center gap-1 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-2.5 py-1 text-xs font-extrabold">
              <Flame size={13} className="text-[#EA4E3D]" />
              {state.streakDays}d
            </span>
            <span className="inline-flex items-center gap-1 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-2.5 py-1 text-xs font-extrabold">
              <Zap size={13} className="text-[#7A63C9]" />
              {state.xp}
            </span>
          </div>
        </header>

        {/* Mobile Purple Hero Study Card */}
        <section className="rounded-[26px] bg-[#7A63C9] p-5 text-white shadow-lg shadow-[#7A63C9]/25">
          <p className="text-xs font-bold text-white/80">
            Today · {spec.deckName}
          </p>
          <h2 className="mt-1.5 text-2xl font-extrabold">
            {loading ? "Loading queue..." : `${queue.queue.length} cards ready`}
          </h2>
          <p className="mt-0.5 text-xs text-white/85">
            {queue.due.length} due for review · {queue.fresh.length} new today
          </p>
          <div className="mt-4 flex flex-wrap gap-2">
            <Link
              href="/study"
              className="inline-flex items-center gap-1.5 rounded-full bg-white px-4 py-2.5 text-xs font-extrabold text-[#0E0E10] shadow-sm"
            >
              Start Flashcards <ArrowRight size={14} />
            </Link>
            <Link
              href="/quiz"
              className="inline-flex items-center gap-1.5 rounded-full bg-white/18 px-3.5 py-2.5 text-xs font-bold text-white"
            >
              <HelpCircle size={14} /> Quiz
            </Link>
          </div>
        </section>

        {/* Mobile Categories Horizontal Carousel */}
        <section className="space-y-2.5">
          <div className="flex items-center justify-between">
            <h2 className="text-base font-extrabold">Categories</h2>
            <Link
              href="/course"
              className="text-xs font-bold text-[#7A63C9]"
            >
              See all →
            </Link>
          </div>

          {loading || !deck ? (
            <CardListShimmer count={2} />
          ) : (
            <div className="no-scrollbar -mx-4 flex gap-3 overflow-x-auto px-4 pb-1">
              {deck.topics.slice(0, 8).map((topic, idx) => {
                const count = topic.sections.reduce(
                  (acc, s) => acc + s.items.length,
                  0,
                );
                const bg = mobileTileColors[idx % mobileTileColors.length];
                const isYellow = bg === "#F7B93E";
                return (
                  <Link
                    key={idx}
                    href={`/course/${idx}`}
                    className="flex w-40 shrink-0 flex-col justify-between rounded-[22px] p-4 shadow-sm"
                    style={{
                      backgroundColor: bg,
                      color: isYellow ? "#0E0E10" : "#FFFFFF",
                    }}
                  >
                    <span
                      className="inline-flex h-7 w-7 items-center justify-center rounded-lg text-xs font-extrabold"
                      style={{
                        backgroundColor: isYellow
                          ? "rgba(14,14,16,0.12)"
                          : "rgba(255,255,255,0.22)",
                      }}
                    >
                      {idx + 1}
                    </span>
                    <div className="mt-4">
                      <h3 className="line-clamp-2 text-sm font-extrabold leading-snug">
                        {topic.title}
                      </h3>
                      <p className="mt-1 text-[11px] opacity-80">
                        {count} items
                      </p>
                    </div>
                  </Link>
                );
              })}
            </div>
          )}
        </section>

        {/* Mobile Quick Practice Grid */}
        <section className="grid grid-cols-2 gap-3">
          <Link
            href="/games"
            className="rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4"
          >
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#EA4E3D]/15 text-[#EA4E3D]">
              <Gamepad2 size={19} />
            </div>
            <p className="mt-2.5 text-sm font-extrabold">Mini-Games</p>
            <p className="text-[11px] text-[var(--muted)]">
              Play &amp; build fluency
            </p>
          </Link>

          <Link
            href="/grammar"
            className="rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4"
          >
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#F7B93E]/20 text-[#9B6B08] dark:text-[#E5A932]">
              <Library size={19} />
            </div>
            <p className="mt-2.5 text-sm font-extrabold">
              {spec.code} Grammar
            </p>
            <p className="text-[11px] text-[var(--muted)]">
              Rules &amp; quizzes
            </p>
          </Link>

          <Link
            href="/course"
            className="rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4"
          >
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#2D6E52]/15 text-[#2D6E52]">
              <BookOpen size={19} />
            </div>
            <p className="mt-2.5 text-sm font-extrabold">All Topics</p>
            <p className="text-[11px] text-[var(--muted)]">
              {items.length.toLocaleString()} items
            </p>
          </Link>

          <Link
            href="/quiz"
            className="rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4"
          >
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-[#7A63C9]/15 text-[#7A63C9]">
              <HelpCircle size={19} />
            </div>
            <p className="mt-2.5 text-sm font-extrabold">6-Option Quiz</p>
            <p className="text-[11px] text-[var(--muted)]">
              Words &amp; sentences
            </p>
          </Link>
        </section>

        {/* Mobile Daily Quests */}
        <section className="rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4 space-y-3">
          <div className="flex items-center justify-between">
            <h2 className="text-sm font-extrabold">Daily Quests</h2>
            <VisitorCounter />
          </div>
          {mobileQuests.map((q) => {
            const done = q.current >= q.target;
            const pct = Math.round((q.current / q.target) * 100);
            return (
              <div key={q.label} className="space-y-1">
                <div className="flex items-center justify-between text-xs font-semibold">
                  <span className="flex items-center gap-1.5">
                    <CheckCircle2
                      size={14}
                      className={
                        done ? "text-[#2D6E52]" : "text-[var(--muted)]/45"
                      }
                    />
                    {q.label}
                  </span>
                  <span className="text-[var(--muted)]">
                    {q.current}/{q.target}
                  </span>
                </div>
                <div className="h-1.5 w-full overflow-hidden rounded-full bg-[var(--border)]">
                  <div
                    className="h-full rounded-full transition-all"
                    style={{
                      width: `${pct}%`,
                      backgroundColor: done ? "#2D6E52" : "#7A63C9",
                    }}
                  />
                </div>
              </div>
            );
          })}
        </section>
      </div>

      {/* ═════════════ DESKTOP WEBSITE VIEW (lg+) ═════════════ */}
      <div className="hidden lg:block">
      {/* ───────────── HERO ───────────── */}
      <section className={`${PAD} pt-8 pb-6 lg:pt-10 lg:pb-8`}>
        <div className="grid grid-cols-1 items-center gap-8 lg:grid-cols-12">
          <div className="lg:col-span-6">
            <p className="text-sm font-medium text-[var(--muted)]">
              German {spec.code} · {spec.subtitle}
            </p>

            <h1 className="font-display mt-3 text-3xl leading-[1.12] text-[var(--ink)] sm:text-5xl xl:text-[52px]">
              From{" "}
              <button
                type="button"
                onClick={() => say("Hallo")}
                className="group inline-flex items-baseline gap-2 text-[var(--hero-purple)] underline decoration-[var(--hero-purple)]/35 decoration-2 underline-offset-[8px] transition-colors hover:decoration-[var(--hero-purple)]"
                aria-label="Hear 'Hallo' in German"
              >
                Hallo
                <Volume2
                  size={20}
                  className="translate-y-[-2px] opacity-50 transition-opacity group-hover:opacity-100"
                />
              </button>
              <br />
              to fluent German.
            </h1>

            <p className="mt-4 max-w-lg text-base leading-relaxed text-[var(--muted)]">
              A calm, structured way to learn German — clear vocabulary,
              honest grammar and native pronunciation, one level at a time.
            </p>

            <div className="mt-6 flex flex-wrap items-center gap-5">
              <Link
                href="/study"
                className="inline-flex items-center gap-2.5 rounded-full bg-[var(--ink)] px-6 py-3 text-sm font-bold text-[var(--canvas)] transition-transform hover:-translate-y-0.5"
              >
                {returning ? "Continue learning" : "Start with flashcards"}
                <ArrowRight size={16} />
              </Link>
              <Link
                href="/course"
                className="text-sm font-bold text-[var(--ink)] underline decoration-[var(--border)] decoration-2 underline-offset-[6px] hover:decoration-[var(--ink)]"
              >
                Browse the {spec.code} course
              </Link>
            </div>

            <div className="mt-5 flex flex-wrap items-center gap-3 text-xs text-[var(--muted)]">
              <span>
                {returning ? (
                  <>
                    <strong className="text-[var(--ink)]">
                      {queue.queue.length} cards
                    </strong>{" "}
                    waiting today · {state.streakDays}-day streak
                  </>
                ) : (
                  <>
                    6,715 words &amp; sentences · 69 grammar chapters · A1 to C2
                  </>
                )}
              </span>
              <VisitorCounter />
            </div>
          </div>

          <div className="lg:col-span-6">
            <AnimatedIllustration
              src="/images/hero-study.png"
              variant="hero"
              onTapAccent={() => say("Hallo")}
            />
          </div>
        </div>
      </section>

      {/* ───────────── WORD RIBBON ───────────── */}
      <section className="border-y border-[var(--border)] py-4">
        {ribbon.length === 0 ? (
          <div className="h-9" />
        ) : (
          <div className="marquee-wrap overflow-hidden">
            <div className="animate-marquee flex w-max items-center">
              {[...ribbon, ...ribbon].map((n, i) => (
                <button
                  key={`${n.id}-${i}`}
                  type="button"
                  onClick={() => say(formatFrontWithArticle(n))}
                  title={n.back}
                  className="group flex shrink-0 items-baseline gap-2 px-7"
                >
                  <span
                    className={`font-semibold text-lg ${articleClass(n.article)}`}
                  >
                    {n.article}
                  </span>
                  <span className="text-lg font-semibold text-[var(--ink)] transition-colors group-hover:text-[var(--hero-purple)]">
                    {n.front}
                  </span>
                  <span className="ml-5 text-[var(--border)]">•</span>
                </button>
              ))}
            </div>
          </div>
        )}
        <p className={`${PAD} mt-3 text-center text-xs text-[var(--muted)]`}>
          Blue for <em>der</em>, red for <em>die</em>, green for <em>das</em> —
          tap any word to hear it.
        </p>
      </section>

      {/* ───────────── HOW IT WORKS ───────────── */}
      <section className={`${PAD} py-10`}>
        <h2 className="font-display max-w-2xl text-2xl leading-tight sm:text-3xl">
          Four habits. One language.
        </h2>

        <div className="mt-6 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {STEPS.map((s) => (
            <div
              key={s.n}
              className="rounded-xl border border-[var(--border)] bg-[var(--card-surface)] p-6 transition-colors hover:border-[var(--hero-purple)]"
            >
              <span className="font-mono text-xs font-bold text-[var(--hero-purple)]">
                {s.n}
              </span>
              <h3 className="mt-3 text-lg font-bold">{s.title}</h3>
              <p className="mt-2 text-sm leading-relaxed text-[var(--muted)]">
                {s.body}
              </p>
              <Link
                href={s.href}
                className="mt-4 inline-flex items-center gap-1.5 text-sm font-bold text-[var(--ink)] hover:text-[var(--hero-purple)]"
              >
                {s.link} <ArrowRight size={14} />
              </Link>
            </div>
          ))}
        </div>
      </section>

      {/* ───────────── TRY IT ───────────── */}
      <section
        className={`${PAD} border-y border-[var(--border)] bg-[var(--canvas)] py-8`}
      >
        <div className="grid grid-cols-1 items-center gap-8 lg:grid-cols-12">
          <div className="lg:col-span-6">
            <h2 className="font-display text-2xl leading-tight sm:text-3xl">
              <span className="text-[#1565C0] dark:text-[#64B5F6]">der</span>,{" "}
              <span className="text-[#D6453A] dark:text-[#EF9A9A]">die</span> or{" "}
              <span className="text-[#2D6E52] dark:text-[#81C784]">das</span>?
            </h2>
            <p className="mt-5 max-w-md text-lg leading-relaxed text-[var(--muted)]">
              The question every learner asks. Try a few — you&apos;ll hear the
              answer either way.
            </p>

            {drillNoun ? (
              <div className="mt-10">
                <div className="flex items-center gap-4">
                  <p className="font-display text-3xl sm:text-4xl">
                    <span
                      className={
                        picked
                          ? articleClass(drillNoun.article)
                          : "text-[var(--border)]"
                      }
                    >
                      {picked ? drillNoun.article : "___"}
                    </span>{" "}
                    {drillNoun.front}
                  </p>
                  <AudioButton
                    text={formatFrontWithArticle(drillNoun)}
                    size="md"
                  />
                </div>
                <p className="mt-2 text-base text-[var(--muted)]">
                  {drillNoun.back}
                </p>

                <div className="mt-7 flex flex-wrap gap-3">
                  {(["der", "die", "das"] as const).map((a) => {
                    const correct = (drillNoun.article ?? "").toLowerCase();
                    const isRight = a === correct;
                    const isPicked = picked === a;
                    const state_ = !picked
                      ? "border-[var(--ink)]/15 hover:border-[var(--ink)]"
                      : isRight
                        ? "border-[#2D6E52] bg-[#2D6E52] text-white"
                        : isPicked
                          ? "border-[#EA4E3D] bg-[#EA4E3D] text-white"
                          : "border-[var(--ink)]/10 opacity-40";
                    return (
                      <button
                        key={a}
                        type="button"
                        disabled={!!picked}
                        onClick={() => {
                          setPicked(a);
                          playQuizSfx(isRight);
                          setStreak((s) => (isRight ? s + 1 : 0));
                          if (isRight) recordGameCompleted(10);
                          say(formatFrontWithArticle(drillNoun));
                        }}
                        className={`min-w-24 rounded-full border-2 px-6 py-2.5 text-base font-bold transition-all ${state_}`}
                      >
                        {a}
                      </button>
                    );
                  })}
                </div>

                <div className="mt-6 flex h-6 items-center gap-5 text-sm">
                  {picked &&
                    (picked === (drillNoun.article ?? "").toLowerCase() ? (
                      <span className="inline-flex items-center gap-1.5 font-semibold text-[#2D6E52] dark:text-[#81C784]">
                        <Check size={16} />
                        {streak > 1 ? `${streak} in a row` : "Richtig!"}
                      </span>
                    ) : (
                      <span className="inline-flex items-center gap-1.5 font-semibold text-[#D6453A] dark:text-[#EF9A9A]">
                        <X size={16} /> It&apos;s {drillNoun.article}{" "}
                        {drillNoun.front}
                      </span>
                    ))}
                  <button
                    type="button"
                    onClick={nextNoun}
                    className="inline-flex items-center gap-1.5 font-bold text-[var(--ink)] hover:text-[var(--hero-purple)]"
                  >
                    <RefreshCw size={14} /> Another word
                  </button>
                </div>
              </div>
            ) : (
              <div className="mt-10 h-40 animate-pulse rounded-2xl bg-[var(--canvas)]" />
            )}
          </div>

          <div className="lg:col-span-6">
            <AnimatedIllustration
              src="/images/german-culture.png"
              variant="culture"
            />
          </div>
        </div>
      </section>

      {/* ───────────── LEVEL PATH ───────────── */}
      <section className={`${PAD} py-10`}>
        <div className="flex flex-wrap items-end justify-between gap-4">
          <h2 className="font-display max-w-xl text-2xl leading-tight sm:text-3xl">
            Six levels, one clear path.
          </h2>
          <Link
            href="/settings"
            className="text-sm font-bold text-[var(--ink)] underline decoration-[var(--border)] decoration-2 underline-offset-[6px] hover:decoration-[var(--ink)]"
          >
            Change your level
          </Link>
        </div>

        <ol className="mt-6 grid grid-cols-1 gap-3.5 sm:grid-cols-2 lg:grid-cols-6">
          {CEFR_LEVELS.map((lvl, i) => {
            const current = i === levelIndex;
            return (
              <li
                key={lvl.code}
                className="rounded-xl border bg-[var(--card-surface)] p-5 transition-colors"
                style={{
                  borderColor: current ? lvl.accent : "var(--border)",
                }}
              >
                <div className="flex items-center justify-between">
                  <span
                    className="text-xl font-bold"
                    style={{ color: lvl.accent }}
                  >
                    {lvl.code}
                  </span>
                  {current && (
                    <span
                      className="rounded px-2 py-0.5 text-[10px] font-bold text-white"
                      style={{ backgroundColor: lvl.accent }}
                    >
                      Active
                    </span>
                  )}
                </div>
                <p className="mt-1 text-sm font-semibold">{lvl.subtitle}</p>
                <p className="mt-2 text-xs leading-relaxed text-[var(--muted)]">
                  {MILESTONES[lvl.code]}
                </p>
              </li>
            );
          })}
        </ol>
      </section>

      {/* ───────────── COURSE CONTENTS ───────────── */}
      <section
        className={`${PAD} border-t border-[var(--border)] bg-[var(--card-surface)] py-10`}
      >
        <div className="grid grid-cols-1 gap-8 lg:grid-cols-12">
          <div className="lg:col-span-4">
            <h2 className="font-display text-2xl leading-tight sm:text-3xl">
              Inside {spec.code}.
            </h2>
            <p className="mt-3 max-w-sm text-sm leading-relaxed text-[var(--muted)]">
              {deck
                ? `${deck.topics.length} topics and ${items.length.toLocaleString()} words and sentences, each with audio.`
                : "Loading the course…"}
            </p>
            <Link
              href="/course"
              className="mt-5 inline-flex items-center gap-2 text-sm font-bold text-[var(--ink)] hover:text-[var(--hero-purple)]"
            >
              See every topic <ArrowRight size={15} />
            </Link>
          </div>

          <div className="lg:col-span-8">
            {loading || !deck ? (
              <CardListShimmer count={5} />
            ) : (
              <ol className="grid grid-cols-1 gap-3.5 md:grid-cols-2">
                {deck.topics.slice(0, 10).map((topic, idx) => {
                  const count = topic.sections.reduce(
                    (n, s) => n + s.items.length,
                    0,
                  );
                  return (
                    <li key={idx}>
                      <Link
                        href={`/course/${idx}`}
                        className="group flex items-center justify-between gap-4 rounded-xl border border-[var(--border)] bg-[var(--canvas)]/60 p-4 transition-colors hover:border-[var(--hero-purple)] hover:bg-[var(--card-surface)]"
                      >
                        <div className="flex min-w-0 items-baseline gap-3">
                          <span className="font-mono text-xs font-bold text-[var(--muted)]">
                            {String(idx + 1).padStart(2, "0")}
                          </span>
                          <span className="truncate text-sm font-bold group-hover:text-[var(--hero-purple)]">
                            {topic.title}
                          </span>
                        </div>
                        <span className="shrink-0 text-xs text-[var(--muted)]">
                          {count}
                        </span>
                      </Link>
                    </li>
                  );
                })}
              </ol>
            )}
          </div>
        </div>
      </section>

      {/* ───────────── CLOSING ───────────── */}
      <section className={`${PAD} bg-[var(--ink)] py-10 text-[var(--canvas)]`}>
        <div className="flex flex-col items-start justify-between gap-6 lg:flex-row lg:items-center">
          <div>
            <h2 className="font-display max-w-2xl text-2xl leading-tight sm:text-3xl">
              Five minutes a day is enough.
            </h2>
            <p className="mt-2 max-w-lg text-sm leading-relaxed opacity-75">
              Small, steady sessions beat long weekend cramming. Start with
              today&apos;s cards.
            </p>
          </div>
          <Link
            href="/study"
            className="inline-flex shrink-0 items-center gap-2.5 rounded-full bg-[var(--canvas)] px-7 py-3.5 text-sm font-bold text-[var(--ink)] transition-transform hover:-translate-y-0.5"
          >
            Review today&apos;s cards <ArrowRight size={16} />
          </Link>
        </div>
      </section>
      </div>
    </div>
  );
}
