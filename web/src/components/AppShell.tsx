"use client";

import React, { useState } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  Menu,
  Moon,
  SlidersHorizontal,
  Sun,
  X,
} from "lucide-react";
import { CEFR_LEVELS, getLevelSpec } from "@/lib/data";
import { useAppStore } from "@/lib/store";

const TOP_NAV = [
  { href: "/", label: "Home" },
  { href: "/course", label: "Courses" },
  { href: "/grammar", label: "Grammar" },
  { href: "/quiz", label: "Quiz" },
  { href: "/games", label: "Games" },
  { href: "/plan", label: "Study Plan" },
];

export function AppShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const { state, setTheme } = useAppStore();
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const spec = getLevelSpec(state.level);
  const isHome = pathname === "/";

  const isSelected = (href: string) =>
    href === "/" ? pathname === "/" : pathname.startsWith(href);

  return (
    <div className="flex min-h-screen flex-col bg-[var(--canvas)] text-[var(--ink)]">
      {/* Airy Modern Top Navbar matching reference */}
      <header className="sticky top-0 z-40 border-b border-[var(--border)] bg-[var(--card-surface)]/95 backdrop-blur-md">
        <div className="flex h-[72px] w-full items-center justify-between gap-4 px-5 sm:px-8 lg:px-12 xl:px-16">
          {/* Left: Logo + Brand */}
          <Link href="/" className="flex shrink-0 items-center gap-2.5">
            <img
              src="/icon/app_icon.png"
              alt="DeckLearn"
              className="h-9 w-9 rounded-xl shadow-xs"
            />
            <span className="text-lg font-extrabold tracking-tight">
              DeckLearn
            </span>
          </Link>

          {/* Center: Clean Horizontal Nav Links */}
          <nav
            aria-label="Main navigation"
            className="hidden items-center gap-1 lg:flex"
          >
            {TOP_NAV.map((item) => {
              const selected = isSelected(item.href);
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  className={`rounded-lg px-3.5 py-2 text-sm transition-colors ${
                    selected
                      ? "font-bold text-[var(--hero-purple)]"
                      : "font-medium text-[var(--muted)] hover:text-[var(--ink)]"
                  }`}
                >
                  {item.label}
                </Link>
              );
            })}
          </nav>

          {/* Right: Theme + Settings */}
          <div className="flex items-center gap-2.5">
            <button
              type="button"
              aria-label="Toggle theme"
              onClick={() =>
                setTheme(state.theme === "dark" ? "light" : "dark")
              }
              className="inline-flex h-9 w-9 items-center justify-center rounded-lg border border-[var(--border)] bg-[var(--canvas)] text-[var(--muted)] hover:border-[var(--hero-purple)] hover:text-[var(--ink)] transition-colors"
            >
              {state.theme === "dark" ? <Sun size={16} /> : <Moon size={16} />}
            </button>

            <Link
              href="/settings"
              className="hidden items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--card-surface)] px-3 py-2 text-xs font-bold hover:border-[var(--hero-purple)] sm:inline-flex"
            >
              <SlidersHorizontal size={13} />
              {spec.code}
            </Link>

            <button
              type="button"
              aria-label="Open menu"
              onClick={() => setMobileMenuOpen((o) => !o)}
              className="inline-flex h-9 w-9 items-center justify-center rounded-lg border border-[var(--border)] bg-[var(--canvas)] lg:hidden"
            >
              {mobileMenuOpen ? <X size={17} /> : <Menu size={17} />}
            </button>
          </div>
        </div>

        {/* Mobile Menu */}
        {mobileMenuOpen && (
          <div className="border-t border-[var(--border)] bg-[var(--card-surface)] px-5 py-3 lg:hidden">
            <div className="grid grid-cols-2 gap-1.5">
              {[
                ...TOP_NAV,
                { href: "/study", label: "Flashcards" },
                { href: "/settings", label: `Level (${spec.code}) & Settings` },
              ].map((item) => (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={() => setMobileMenuOpen(false)}
                  className={`rounded-lg px-3 py-2 text-sm font-semibold ${
                    isSelected(item.href)
                      ? "bg-[var(--hero-purple)] text-white"
                      : "bg-[var(--canvas)] text-[var(--ink)]"
                  }`}
                >
                  {item.label}
                </Link>
              ))}
            </div>
          </div>
        )}
      </header>

      {/* Main Content */}
      <main
        className={
          isHome
            ? "w-full flex-1"
            : "w-full flex-1 px-5 py-6 sm:px-8 lg:px-12 lg:py-7 xl:px-16"
        }
      >
        {children}
      </main>

      {/* Refined Balanced Website Footer (Home page only) */}
      {isHome && (
      <footer className="border-t border-[var(--border)] bg-[var(--card-surface)]">
        <div className="grid w-full grid-cols-1 gap-8 px-5 py-9 sm:px-8 md:grid-cols-12 lg:px-12 xl:px-16">
          {/* Brand & CEFR Levels */}
          <div className="space-y-4 md:col-span-5">
            <Link href="/" className="inline-flex items-center gap-2.5">
              <img
                src="/icon/app_icon.png"
                alt="DeckLearn"
                className="h-9 w-9 rounded-xl shadow-2xs"
              />
              <span className="text-lg font-extrabold tracking-tight">
                DeckLearn
              </span>
            </Link>
            <p className="max-w-sm text-sm leading-relaxed text-[var(--muted)]">
              A calm, structured place to learn German — curated vocabulary,
              clear grammar, native audio and daily practice from A1 to C2.
            </p>
            <div className="flex flex-wrap items-center gap-1.5 pt-1">
              {CEFR_LEVELS.map((lvl) => {
                const active = lvl.code === state.level;
                return (
                  <Link
                    key={lvl.code}
                    href="/settings"
                    className="rounded-md border px-2.5 py-1 text-xs font-bold transition-colors"
                    style={{
                      borderColor: active ? lvl.accent : "var(--border)",
                      backgroundColor: active
                        ? lvl.accent
                        : "var(--canvas)",
                      color: active
                        ? lvl.accent === "#F7B93E"
                          ? "#0E0E10"
                          : "#FFFFFF"
                        : "var(--muted)",
                    }}
                  >
                    {lvl.code}
                  </Link>
                );
              })}
            </div>
          </div>

          {/* Learn */}
          <div className="space-y-3 md:col-span-2">
            <p className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
              Learn
            </p>
            <ul className="space-y-2.5 text-sm font-medium text-[var(--ink)]/80">
              <li>
                <Link href="/" className="hover:text-[var(--hero-purple)]">
                  Home
                </Link>
              </li>
              <li>
                <Link href="/course" className="hover:text-[var(--hero-purple)]">
                  Courses
                </Link>
              </li>
              <li>
                <Link href="/grammar" className="hover:text-[var(--hero-purple)]">
                  Grammar
                </Link>
              </li>
              <li>
                <Link href="/plan" className="hover:text-[var(--hero-purple)]">
                  Study Plan
                </Link>
              </li>
            </ul>
          </div>

          {/* Practice */}
          <div className="space-y-3 md:col-span-2">
            <p className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
              Practice
            </p>
            <ul className="space-y-2.5 text-sm font-medium text-[var(--ink)]/80">
              <li>
                <Link href="/study" className="hover:text-[var(--hero-purple)]">
                  Flashcards
                </Link>
              </li>
              <li>
                <Link href="/quiz" className="hover:text-[var(--hero-purple)]">
                  6-Option Quiz
                </Link>
              </li>
              <li>
                <Link href="/games" className="hover:text-[var(--hero-purple)]">
                  Mini-Games
                </Link>
              </li>
            </ul>
          </div>

          {/* Settings & Info */}
          <div className="space-y-3 md:col-span-3">
            <p className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
              Preferences
            </p>
            <ul className="space-y-2.5 text-sm font-medium text-[var(--ink)]/80">
              <li>
                <Link
                  href="/settings"
                  className="hover:text-[var(--hero-purple)]"
                >
                  Active level: German {spec.code}
                </Link>
              </li>
              <li>
                <button
                  type="button"
                  onClick={() =>
                    setTheme(state.theme === "dark" ? "light" : "dark")
                  }
                  className="hover:text-[var(--hero-purple)]"
                >
                  Theme: {state.theme === "dark" ? "Dark" : "Light"} mode
                </button>
              </li>
              <li>
                <Link
                  href="/settings"
                  className="hover:text-[var(--hero-purple)]"
                >
                  Open Licenses
                </Link>
              </li>
            </ul>
          </div>
        </div>

        <div className="border-t border-[var(--border)]">
          <div className="flex w-full flex-wrap items-center justify-between gap-2 px-5 py-3.5 text-xs text-[var(--muted)] sm:px-8 lg:px-12 xl:px-16">
            <span>© {new Date().getFullYear()} DeckLearn. All rights reserved.</span>
            <span>German A1 – C2</span>
          </div>
        </div>
      </footer>
      )}
    </div>
  );
}
