"use client";

import React from "react";
import { Volume2 } from "lucide-react";
import { CEFR_LEVELS } from "@/lib/data";
import { speakGerman } from "@/lib/audio";
import { useAppStore } from "@/lib/store";
import type { ThemeSetting } from "@/lib/types";

export default function SettingsPage() {
  const {
    state,
    setLevel,
    setTheme,
    setVoiceSpeed,
    setAutoPlayAudio,
  } = useAppStore();

  const themes: { value: ThemeSetting; label: string }[] = [
    { value: "system", label: "System" },
    { value: "light", label: "Light" },
    { value: "dark", label: "Dark" },
  ];

  const speeds = [
    { label: "0.75x Slow", value: 0.75 },
    { label: "0.90x Learner", value: 0.9 },
    { label: "1.0x Normal", value: 1.0 },
  ];

  return (
    <div className="w-full space-y-7">
      <header className="space-y-1.5 border-b border-[var(--border)] pb-5">
        <p className="text-xs font-medium text-[var(--muted)]">Preferences</p>
        <h1 className="font-display text-3xl leading-tight sm:text-4xl">
          Level &amp; Settings
        </h1>
        <p className="text-sm text-[var(--muted)]">
          Choose your German level, appearance and audio speed.
        </p>
      </header>

      {/* Single Level Selector for the entire site */}
      <section className="grid grid-cols-1 gap-5 border-b border-[var(--border)] pb-7 lg:grid-cols-12">
        <div className="lg:col-span-4">
          <h2 className="font-display text-2xl">German Level</h2>
          <p className="mt-1.5 text-sm leading-relaxed text-[var(--muted)]">
            Updates Home, Courses, Grammar, Flashcards, Quizzes, Games and your
            Study Plan everywhere.
          </p>
        </div>
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:col-span-8 lg:grid-cols-6">
          {CEFR_LEVELS.map((spec) => {
            const selected = state.level === spec.code;
            return (
              <button
                key={spec.code}
                type="button"
                onClick={() => setLevel(spec.code)}
                className="flex flex-col items-start rounded-xl border p-4 text-left transition-all"
                style={{
                  borderColor: selected ? spec.accent : "var(--border)",
                  backgroundColor: selected
                    ? spec.accent
                    : "var(--card-surface)",
                  color: selected
                    ? spec.accent === "#F7B93E"
                      ? "#0E0E10"
                      : "#FFFFFF"
                    : "var(--ink)",
                }}
              >
                <span className="font-display text-2xl">{spec.code}</span>
                <span className="mt-1 text-xs font-medium opacity-80">
                  {spec.subtitle}
                </span>
              </button>
            );
          })}
        </div>
      </section>

      {/* Appearance */}
      <section className="grid grid-cols-1 gap-5 border-b border-[var(--border)] pb-7 lg:grid-cols-12">
        <div className="lg:col-span-4">
          <h2 className="font-display text-2xl">Appearance</h2>
          <p className="mt-1.5 text-sm text-[var(--muted)]">
            Match your system or pick warm paper light or dark mode.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-3 lg:col-span-8">
          {themes.map((t) => {
            const active = state.theme === t.value;
            return (
              <button
                key={t.value}
                type="button"
                onClick={() => setTheme(t.value)}
                className={`min-w-28 rounded-full border px-6 py-2.5 text-xs font-bold transition-colors ${
                  active
                    ? "border-[var(--ink)] bg-[var(--ink)] text-[var(--canvas)]"
                    : "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--ink)]"
                }`}
              >
                {t.label}
              </button>
            );
          })}
        </div>
      </section>

      {/* Audio */}
      <section className="grid grid-cols-1 gap-5 border-b border-[var(--border)] pb-7 lg:grid-cols-12">
        <div className="lg:col-span-4">
          <h2 className="font-display text-2xl">Audio &amp; Speed</h2>
          <p className="mt-1.5 text-sm text-[var(--muted)]">
            Adjust German pronunciation speed and auto-play during flashcards.
          </p>
        </div>
        <div className="space-y-6 lg:col-span-8">
          <div className="flex items-center justify-between gap-4 border-b border-[var(--border)] pb-5">
            <div>
              <p className="text-sm font-bold">Auto-play on flashcards</p>
              <p className="text-xs text-[var(--muted)]">
                Speak the German word automatically when a new card appears
              </p>
            </div>
            <button
              type="button"
              role="switch"
              aria-checked={state.autoPlayAudio}
              onClick={() => setAutoPlayAudio(!state.autoPlayAudio)}
              className={`relative h-7 w-12 rounded-full transition-colors ${
                state.autoPlayAudio
                  ? "bg-[var(--hero-purple)]"
                  : "bg-[var(--border)]"
              }`}
            >
              <span
                className={`absolute top-1 h-5 w-5 rounded-full bg-white shadow transition-transform ${
                  state.autoPlayAudio ? "translate-x-6" : "translate-x-1"
                }`}
              />
            </button>
          </div>

          <div className="space-y-3">
            <div className="flex items-center justify-between">
              <span className="text-sm font-bold">
                Voice speed · {state.voiceSpeed.toFixed(2)}x
              </span>
              <button
                type="button"
                onClick={() =>
                  void speakGerman("Guten Tag! Wie geht es Ihnen heute?", {
                    level: state.level,
                    rate: state.voiceSpeed,
                  })
                }
                className="inline-flex items-center gap-1.5 rounded-full border border-[var(--ink)]/20 px-4 py-1.5 text-xs font-bold hover:border-[var(--ink)]"
              >
                <Volume2 size={14} /> Test voice
              </button>
            </div>
            <div className="flex flex-wrap gap-2.5">
              {speeds.map((s) => {
                const active = Math.abs(state.voiceSpeed - s.value) < 0.02;
                return (
                  <button
                    key={s.value}
                    type="button"
                    onClick={() => setVoiceSpeed(s.value)}
                    className={`rounded-full border px-5 py-2 text-xs font-bold transition-colors ${
                      active
                        ? "border-[var(--ink)] bg-[var(--ink)] text-[var(--canvas)]"
                        : "border-[var(--border)] bg-[var(--card-surface)] hover:border-[var(--ink)]"
                    }`}
                  >
                    {s.label}
                  </button>
                );
              })}
            </div>
          </div>
        </div>
      </section>

      {/* Open Licenses */}
      <section className="grid grid-cols-1 gap-6 lg:grid-cols-12">
        <div className="lg:col-span-4">
          <h2 className="font-display text-2xl">Open Licenses</h2>
        </div>
        <p className="text-sm leading-relaxed text-[var(--muted)] lg:col-span-8">
          German voice audio: Thorsten-Voice (CC0 1.0) · Frequency reference:
          FrequencyWords (CC BY-SA 4.0) · Typography: Lexend (OFL 1.1).
        </p>
      </section>
    </div>
  );
}
