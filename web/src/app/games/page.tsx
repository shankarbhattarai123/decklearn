"use client";

import React, { Suspense, useEffect, useState } from "react";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import {
  ArrowLeft,
  BookOpen,
  CheckCircle2,
  Ear,
  Layers,
  Puzzle,
  RefreshCw,
  Sparkles,
  Zap,
} from "lucide-react";
import { playQuizSfx, speakGerman } from "@/lib/audio";
import {
  flattenDeckItems,
  formatFrontWithArticle,
  getLevelSpec,
  loadDeck,
} from "@/lib/data";
import { generateDynamicSentence } from "@/lib/sentenceGenerator";
import { useAppStore } from "@/lib/store";
import type { GeneratedSentence, VocabItem } from "@/lib/types";
import { AudioButton } from "@/components/AudioButton";
import { CardListShimmer } from "@/components/Shimmer";

type GameId = "hub" | "sentence" | "match" | "article" | "listen";

function shuffle<T>(arr: T[]): T[] {
  const copy = [...arr];
  for (let i = copy.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [copy[i], copy[j]] = [copy[j], copy[i]];
  }
  return copy;
}

function GamesInner() {
  const searchParams = useSearchParams();
  const topicParam = searchParams.get("topic");
  const { state, recordGameCompleted } = useAppStore();
  const spec = getLevelSpec(state.level);

  const [items, setItems] = useState<VocabItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [activeGame, setActiveGame] = useState<GameId>("hub");

  // Sentence Builder state
  const [sentence, setSentence] = useState<GeneratedSentence | null>(null);
  const [wordBank, setWordBank] = useState<string[]>([]);
  const [builtWords, setBuiltWords] = useState<string[]>([]);
  const [sentenceStatus, setSentenceStatus] = useState<"idle" | "ok" | "err">("idle");

  // Match Pairs state
  const [pairs, setPairs] = useState<VocabItem[]>([]);
  const [leftList, setLeftList] = useState<VocabItem[]>([]);
  const [rightList, setRightList] = useState<VocabItem[]>([]);
  const [selLeft, setSelLeft] = useState<string | null>(null);
  const [matchedIds, setMatchedIds] = useState<string[]>([]);

  // Article Rush state
  const [articleNouns, setArticleNouns] = useState<VocabItem[]>([]);
  const [articleIdx, setArticleIdx] = useState(0);
  const [articleScore, setArticleScore] = useState(0);
  const [articleFeedback, setArticleFeedback] = useState<string | null>(null);

  // Listen & Pick state
  const [listenTarget, setListenTarget] = useState<VocabItem | null>(null);
  const [listenOptions, setListenOptions] = useState<VocabItem[]>([]);
  const [listenPicked, setListenPicked] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    setLoading(true);
    loadDeck(state.level)
      .then((d) => {
        if (!active) return;
        const flat = flattenDeckItems(state.level, d);
        setItems(
          topicParam !== null
            ? flat.filter((x) => x.topicIndex === Number(topicParam))
            : flat,
        );
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
    };
  }, [state.level, topicParam]);

  function startSentenceBuilder() {
    const s = generateDynamicSentence(state.level);
    const words = s.german.replace(/\.$/, "").split(" ");
    setSentence(s);
    setWordBank(shuffle(words));
    setBuiltWords([]);
    setSentenceStatus("idle");
    setActiveGame("sentence");
  }

  function startMatchPairs() {
    const chosen = shuffle(items).slice(0, 6);
    setPairs(chosen);
    setLeftList(shuffle(chosen));
    setRightList(shuffle(chosen));
    setSelLeft(null);
    setMatchedIds([]);
    setActiveGame("match");
  }

  function startArticleRush() {
    const nouns = shuffle(
      items.filter((i) =>
        ["der", "die", "das"].includes((i.article ?? "").toLowerCase()),
      ),
    ).slice(0, 12);
    setArticleNouns(nouns);
    setArticleIdx(0);
    setArticleScore(0);
    setArticleFeedback(null);
    setActiveGame("article");
  }

  function startListenPick() {
    if (items.length === 0) return;
    const target = items[Math.floor(Math.random() * items.length)];
    const targetArt = (target.article ?? "").trim().toLowerCase();
    const targetFrontLow = target.front.trim().toLowerCase();
    const targetWords = target.front.trim().split(/\s+/).length;

    const distractors = shuffle(items)
      .filter(
        (c) =>
          c.id !== target.id &&
          c.front.trim().toLowerCase() !== targetFrontLow &&
          c.back.trim().toLowerCase() !== target.back.trim().toLowerCase(),
      )
      .map((c) => {
        let score = 0;
        if (
          c.topicIndex === target.topicIndex &&
          c.sectionTitle === target.sectionTitle
        ) {
          score += 70;
        } else if (c.topicIndex === target.topicIndex) {
          score += 40;
        }
        const cArt = (c.article ?? "").trim().toLowerCase();
        if ((cArt.length > 0) === (targetArt.length > 0)) score += 20;
        if (targetArt && cArt === targetArt) score += 16;
        if (c.front.trim().split(/\s+/).length === targetWords) score += 14;
        const cf = c.front.trim().toLowerCase();
        if (cf[0] && cf[0] === targetFrontLow[0]) {
          score += 12;
          if (cf.slice(0, 2) === targetFrontLow.slice(0, 2)) score += 10;
        }
        score -= Math.abs(c.front.length - target.front.length);
        return { item: c, score };
      })
      .sort((a, b) => b.score - a.score)
      .slice(0, 5)
      .map((x) => x.item);

    setListenTarget(target);
    setListenOptions(shuffle([target, ...distractors]));
    setListenPicked(null);
    setActiveGame("listen");
    void speakGerman(formatFrontWithArticle(target), {
      level: state.level,
      rate: state.voiceSpeed,
    });
  }

  if (loading) return <CardListShimmer count={4} />;

  if (activeGame === "hub") {
    const cards = [
      {
        id: "sentence",
        title: "Sentence Builder",
        desc: "Unlimited live German sentences — tap words in order",
        color: "#7A63C9",
        icon: Sparkles,
        onClick: startSentenceBuilder,
      },
      {
        id: "match",
        title: "Match Pairs",
        desc: "Connect German words with their English meanings",
        color: "#2D6E52",
        icon: Layers,
        onClick: startMatchPairs,
      },
      {
        id: "article",
        title: "Article Rush (der/die/das)",
        desc: "Master noun genders quickly with instant audio",
        color: "#EA4E3D",
        icon: Zap,
        onClick: startArticleRush,
      },
      {
        id: "listen",
        title: "Listen & Pick",
        desc: "Hear a German phrase and choose the right card",
        color: "#F7B93E",
        icon: Ear,
        onClick: startListenPick,
      },
    ];

    return (
      <div className="w-full space-y-6">
        <header className="space-y-1.5 border-b border-[var(--border)] pb-5">
          <p className="text-xs font-medium text-[var(--muted)]">
            <span
              className="mr-2 inline-block h-2 w-2 rounded-full align-middle"
              style={{ backgroundColor: spec.accent }}
            />
            German {spec.code} · Practice Games
          </p>
          <h1 className="font-display text-3xl leading-tight sm:text-4xl">
            Learn by playing.
          </h1>
          <p className="max-w-xl text-sm text-[var(--muted)]">
            Short, focused rounds that build sentence order, gender intuition
            and listening recall.
          </p>
        </header>

        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {cards.map((c, idx) => {
            const Icon = c.icon;
            return (
              <button
                key={c.id}
                type="button"
                onClick={c.onClick}
                className="group flex flex-col items-start rounded-xl border border-[var(--border)] bg-[var(--card-surface)] p-6 text-left transition-colors hover:border-[var(--hero-purple)]"
              >
                <div className="flex w-full items-center justify-between">
                  <span
                    className="font-mono text-xs font-bold"
                    style={{ color: c.color }}
                  >
                    {String(idx + 1).padStart(2, "0")}
                  </span>
                  <Icon size={20} style={{ color: c.color }} />
                </div>
                <h2 className="mt-4 text-base font-bold group-hover:text-[var(--hero-purple)]">
                  {c.title}
                </h2>
                <p className="mt-2 text-sm leading-relaxed text-[var(--muted)]">
                  {c.desc}
                </p>
                <span className="mt-5 text-xs font-bold text-[var(--hero-purple)]">
                  Play round →
                </span>
              </button>
            );
          })}
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-5">
      <header className="flex items-center justify-between">
        <button
          type="button"
          onClick={() => setActiveGame("hub")}
          className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-3 py-1.5 text-xs font-bold"
        >
          <ArrowLeft size={14} /> Games Hub
        </button>
        <span className="inline-flex items-center gap-1 text-xs font-extrabold text-[var(--muted)]">
          <Puzzle size={14} /> {spec.code}
        </span>
      </header>

      {/* 1. Sentence Builder */}
      {activeGame === "sentence" && sentence && (
        <div className="space-y-4">
          <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-6">
            <span className="text-xs font-extrabold text-[var(--hero-purple)] uppercase">
              Translate into German
            </span>
            <h2 className="mt-2 text-lg font-extrabold">{sentence.english}</h2>
            <p className="mt-1 text-xs text-[var(--muted)]">
              {sentence.grammarHint}
            </p>
          </div>

          <div className="min-h-20 rounded-3xl border-2 border-dashed border-[var(--border)] bg-[var(--card-surface)] p-4 flex flex-wrap gap-2">
            {builtWords.length === 0 ? (
              <span className="text-xs text-[var(--muted)]">
                Tap words below to build the German sentence...
              </span>
            ) : (
              builtWords.map((w, i) => (
                <button
                  key={`${w}-${i}`}
                  type="button"
                  onClick={() => {
                    setBuiltWords((b) => b.filter((_, idx) => idx !== i));
                    setWordBank((bank) => [...bank, w]);
                    setSentenceStatus("idle");
                  }}
                  className="rounded-xl bg-[var(--hero-purple)] px-3.5 py-2 text-sm font-bold text-white"
                >
                  {w}
                </button>
              ))
            )}
          </div>

          <div className="flex flex-wrap gap-2">
            {wordBank.map((w, i) => (
              <button
                key={`${w}-${i}`}
                type="button"
                onClick={() => {
                  setWordBank((b) => b.filter((_, idx) => idx !== i));
                  setBuiltWords((built) => [...built, w]);
                }}
                className="rounded-xl border border-[var(--border)] bg-[var(--card-surface)] px-3.5 py-2 text-sm font-bold hover:border-[var(--hero-purple)]"
              >
                {w}
              </button>
            ))}
          </div>

          {sentenceStatus === "ok" && (
            <div className="flex items-center justify-between rounded-2xl bg-emerald-500/15 p-4 text-sm font-bold text-emerald-700 dark:text-emerald-300">
              <span className="flex items-center gap-2">
                <CheckCircle2 size={18} /> {sentence.german}
              </span>
              <AudioButton text={sentence.german} size="sm" />
            </div>
          )}
          {sentenceStatus === "err" && (
            <div className="flex items-center justify-between rounded-2xl bg-rose-500/15 p-4 text-xs font-bold text-rose-700 dark:text-rose-300">
              <span>Not quite! Correct: {sentence.german}</span>
              <AudioButton text={sentence.german} size="sm" />
            </div>
          )}
          {sentenceStatus !== "idle" && (
            <div className="space-y-2.5 rounded-2xl border border-[var(--border)] bg-[var(--card-surface)] p-4">
              <div className="flex items-center gap-2 text-xs font-extrabold text-[var(--hero-purple)]">
                <BookOpen size={15} />
                <span>{sentence.ruleTitle}</span>
              </div>
              <div className="rounded-lg bg-[var(--canvas)] px-3 py-1.5 text-xs font-bold text-[var(--ink)]">
                {sentence.structure}
              </div>
              <p className="text-xs leading-relaxed text-[var(--muted)]">
                {sentence.explanation}
              </p>
            </div>
          )}

          <div className="flex gap-2">
            <button
              type="button"
              disabled={wordBank.length > 0}
              onClick={() => {
                const attempt = `${builtWords.join(" ")}.`;
                const ok =
                  attempt.toLowerCase() === sentence.german.toLowerCase();
                playQuizSfx(ok);
                setSentenceStatus(ok ? "ok" : "err");
                if (ok) recordGameCompleted(15);
              }}
              className="flex-1 rounded-full bg-[var(--hero-purple)] py-3.5 text-sm font-extrabold text-white disabled:opacity-40"
            >
              Check Answer
            </button>
            <button
              type="button"
              onClick={startSentenceBuilder}
              className="inline-flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)] px-5 py-3.5 text-sm font-bold"
            >
              <RefreshCw size={15} /> Next
            </button>
          </div>
        </div>
      )}

      {/* 2. Match Pairs */}
      {activeGame === "match" && (
        <div className="space-y-4">
          <div className="flex items-center justify-between">
            <h2 className="text-lg font-extrabold">Match Pairs</h2>
            <span className="text-xs font-bold text-[var(--muted)]">
              {matchedIds.length} / {pairs.length} matched
            </span>
          </div>

          {matchedIds.length === pairs.length ? (
            <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
              <CheckCircle2 size={40} className="mx-auto text-emerald-600" />
              <h3 className="mt-2 text-xl font-extrabold">All Pairs Matched!</h3>
              <button
                type="button"
                onClick={startMatchPairs}
                className="mt-4 rounded-full bg-[#2D6E52] px-6 py-3 text-sm font-extrabold text-white"
              >
                Play Another Round
              </button>
            </div>
          ) : (
            <div className="grid grid-cols-2 gap-3">
              <div className="space-y-2">
                {leftList.map((it) => {
                  const done = matchedIds.includes(it.id);
                  const active = selLeft === it.id;
                  return (
                    <button
                      key={it.id}
                      type="button"
                      disabled={done}
                      onClick={() => setSelLeft(it.id)}
                      className={`w-full rounded-2xl border p-3.5 text-left text-xs font-extrabold transition-all ${
                        done
                          ? "border-emerald-500/30 bg-emerald-500/10 opacity-45"
                          : active
                            ? "border-[var(--hero-purple)] bg-[var(--hero-purple)] text-white"
                            : "border-[var(--border)] bg-[var(--card-surface)]"
                      }`}
                    >
                      {formatFrontWithArticle(it)}
                    </button>
                  );
                })}
              </div>
              <div className="space-y-2">
                {rightList.map((it) => {
                  const done = matchedIds.includes(it.id);
                  return (
                    <button
                      key={it.id}
                      type="button"
                      disabled={done || !selLeft}
                      onClick={() => {
                        if (!selLeft) return;
                        const ok = selLeft === it.id;
                        playQuizSfx(ok);
                        if (ok) {
                          const next = [...matchedIds, it.id];
                          setMatchedIds(next);
                          if (next.length === pairs.length) {
                            recordGameCompleted(25);
                          }
                        }
                        setSelLeft(null);
                      }}
                      className={`w-full rounded-2xl border p-3.5 text-left text-xs font-bold transition-all ${
                        done
                          ? "border-emerald-500/30 bg-emerald-500/10 opacity-45"
                          : "border-[var(--border)] bg-[var(--card-surface)] hover:border-[#2D6E52]"
                      }`}
                    >
                      {it.back}
                    </button>
                  );
                })}
              </div>
            </div>
          )}
        </div>
      )}

      {/* 3. Article Rush */}
      {activeGame === "article" && (
        <div className="space-y-4">
          {articleIdx >= articleNouns.length ? (
            <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
              <h2 className="text-2xl font-extrabold">
                {articleScore} / {articleNouns.length} Correct!
              </h2>
              <button
                type="button"
                onClick={startArticleRush}
                className="mt-4 rounded-full bg-[#EA4E3D] px-6 py-3 text-sm font-extrabold text-white"
              >
                Play Again
              </button>
            </div>
          ) : (
            (() => {
              const noun = articleNouns[articleIdx];
              const correct = (noun.article ?? "").toLowerCase();
              return (
                <>
                  <div className="rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
                    <p className="text-xs font-bold text-[var(--muted)]">
                      Noun {articleIdx + 1} / {articleNouns.length}
                    </p>
                    <h2 className="mt-3 text-3xl font-extrabold">{noun.front}</h2>
                    <p className="mt-1 text-sm text-[var(--muted)]">
                      {noun.back}
                    </p>
                  </div>

                  {articleFeedback && (
                    <p className="text-center text-sm font-extrabold text-[var(--hero-purple)]">
                      {articleFeedback}
                    </p>
                  )}

                  <div className="grid grid-cols-3 gap-3">
                    {(
                      [
                        { a: "der", color: "#1565C0" },
                        { a: "die", color: "#D6453A" },
                        { a: "das", color: "#2D6E52" },
                      ] as const
                    ).map((btn) => (
                      <button
                        key={btn.a}
                        type="button"
                        onClick={() => {
                          const ok = btn.a === correct;
                          playQuizSfx(ok);
                          if (ok) setArticleScore((s) => s + 1);
                          setArticleFeedback(
                            ok
                              ? `Correct! ${correct} ${noun.front}`
                              : `It's "${correct} ${noun.front}"`,
                          );
                          setTimeout(() => {
                            if (articleIdx + 1 >= articleNouns.length) {
                              recordGameCompleted(20);
                            }
                            setArticleIdx((i) => i + 1);
                            setArticleFeedback(null);
                          }, 700);
                        }}
                        className="rounded-2xl py-4 text-lg font-extrabold text-white shadow-md active:scale-95"
                        style={{ backgroundColor: btn.color }}
                      >
                        {btn.a}
                      </button>
                    ))}
                  </div>
                </>
              );
            })()
          )}
        </div>
      )}

      {/* 4. Listen & Pick */}
      {activeGame === "listen" && listenTarget && (
        <div className="space-y-4">
          <div className="flex flex-col items-center rounded-3xl border border-[var(--border)] bg-[var(--card-surface)] p-8 text-center">
            <p className="text-xs font-extrabold text-[#9B6B08] dark:text-[#E5A932] uppercase">
              Tap to listen, then pick the matching card
            </p>
            <div className="mt-4">
              <AudioButton
                text={formatFrontWithArticle(listenTarget)}
                size="lg"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 gap-2.5 sm:grid-cols-2">
            {listenOptions.map((opt) => {
              const isCorrect = opt.id === listenTarget.id;
              const isPicked = listenPicked === opt.id;
              let cls =
                "border-[var(--border)] bg-[var(--card-surface)] hover:border-[#F7B93E]";
              if (listenPicked) {
                if (isCorrect)
                  cls = "border-emerald-500 bg-emerald-500/15";
                else if (isPicked) cls = "border-rose-500 bg-rose-500/15";
              }
              return (
                <button
                  key={opt.id}
                  type="button"
                  onClick={() => {
                    if (listenPicked) return;
                    setListenPicked(opt.id);
                    playQuizSfx(isCorrect);
                    if (isCorrect) recordGameCompleted(15);
                  }}
                  className={`rounded-2xl border p-4 text-left transition-all ${cls}`}
                >
                  <p className="text-sm font-extrabold">
                    {formatFrontWithArticle(opt)}
                  </p>
                  <p className="text-xs text-[var(--muted)]">{opt.back}</p>
                </button>
              );
            })}
          </div>

          {listenPicked && (
            <button
              type="button"
              onClick={startListenPick}
              className="w-full rounded-full bg-[#F7B93E] py-3.5 text-sm font-extrabold text-[#0E0E10]"
            >
              Next Audio Round
            </button>
          )}
        </div>
      )}
    </div>
  );
}

export default function GamesPage() {
  return (
    <Suspense fallback={<CardListShimmer count={4} />}>
      <GamesInner />
    </Suspense>
  );
}
