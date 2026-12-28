"use client";

import React from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import {
  BookOpen,
  CalendarDays,
  Home,
  Library,
  Moon,
  SlidersHorizontal,
  Sun,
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

const MOBILE_NAV = [
  { href: "/", label: "Home", icon: Home, color: "#7A63C9" },
  { href: "/course", label: "Course", icon: BookOpen, color: "#2D6E52" },
  { href: "/grammar", label: "Grammar", icon: Library, color: "#F7B93E" },
  { href: "/plan", label: "Plan", icon: CalendarDays, color: "#EA4E3D" },
  {
    href: "/settings",
    label: "Settings",
    icon: SlidersHorizontal,
    color: "#3A86FF",
  },
];

export function AppShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const { state, setTheme } = useAppStore();
  const spec = getLevelSpec(state.level);
  const isHome = pathname === "/";

  const isSelected = (href: string) =>
    href === "/" ? pathname === "/" : pathname.startsWith(href);

  const activeMobileTab =
    MOBILE_NAV.find((item) => isSelected(item.href)) ?? MOBILE_NAV[0];

  const hideMobileBottomNav =
    pathname.startsWith("/study") ||
    pathname.startsWith("/quiz") ||
    pathname.startsWith("/games");

  return (
    <div className="flex min-h-screen flex-col bg-[var(--canvas)] text-[var(--ink)]">
      {/* Desktop Top Website Navbar (hidden on mobile phones so it feels 100% like the mobile app) */}
      <header className="sticky top-0 z-40 hidden border-b border-[var(--border)] bg-[var(--card-surface)]/95 backdrop-blur-md lg:block">
        <div className="flex h-[70px] w-full items-center justify-between gap-4 px-8 lg:px-12 xl:px-16">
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

          <nav aria-label="Main navigation" className="flex items-center gap-1">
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
              className="inline-flex items-center gap-1.5 rounded-lg border border-[var(--border)] bg-[var(--card-surface)] px-3 py-2 text-xs font-bold hover:border-[var(--hero-purple)]"
            >
              <SlidersHorizontal size={13} />
              {spec.code}
            </Link>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main
        className={
          isHome
            ? "w-full flex-1 pb-24 lg:pb-0"
            : "w-full flex-1 px-4 pt-5 pb-28 sm:px-8 lg:px-12 lg:py-7 xl:px-16"
        }
      >
        {children}
      </main>

      {/* Desktop Website Footer (Home page + Desktop only) */}
      {isHome && (
        <footer className="hidden border-t border-[var(--border)] bg-[var(--card-surface)] lg:block">
          <div className="grid w-full grid-cols-1 gap-8 px-5 py-9 sm:px-8 md:grid-cols-12 lg:px-12 xl:px-16">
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
                        backgroundColor: active ? lvl.accent : "var(--canvas)",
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
                  <Link
                    href="/course"
                    className="hover:text-[var(--hero-purple)]"
                  >
                    Courses
                  </Link>
                </li>
                <li>
                  <Link
                    href="/grammar"
                    className="hover:text-[var(--hero-purple)]"
                  >
                    Grammar
                  </Link>
                </li>
                <li>
                  <Link
                    href="/plan"
                    className="hover:text-[var(--hero-purple)]"
                  >
                    Study Plan
                  </Link>
                </li>
              </ul>
            </div>

            <div className="space-y-3 md:col-span-2">
              <p className="text-xs font-bold tracking-wider text-[var(--muted)] uppercase">
                Practice
              </p>
              <ul className="space-y-2.5 text-sm font-medium text-[var(--ink)]/80">
                <li>
                  <Link
                    href="/study"
                    className="hover:text-[var(--hero-purple)]"
                  >
                    Flashcards
                  </Link>
                </li>
                <li>
                  <Link
                    href="/quiz"
                    className="hover:text-[var(--hero-purple)]"
                  >
                    6-Option Quiz
                  </Link>
                </li>
                <li>
                  <Link
                    href="/games"
                    className="hover:text-[var(--hero-purple)]"
                  >
                    Mini-Games
                  </Link>
                </li>
              </ul>
            </div>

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
              <span>
                © {new Date().getFullYear()} DeckLearn. All rights reserved.
              </span>
              <span>German A1 – C2</span>
            </div>
          </div>
        </footer>
      )}

      {/* Mobile Floating Colorful Bottom Navigation Bar (Matches Flutter _AppShell 1:1) */}
      {!hideMobileBottomNav && (
        <nav
          aria-label="Mobile navigation"
          className="fixed inset-x-0 bottom-3 z-50 mx-auto w-full max-w-md px-3 lg:hidden"
        >
          <div
            className="flex items-center justify-between rounded-[30px] border bg-[var(--card-surface)]/95 p-1.5 backdrop-blur-md transition-all duration-300"
            style={{
              borderColor: `${activeMobileTab.color}66`,
              boxShadow: `0 8px 22px ${activeMobileTab.color}33, 0 4px 12px rgba(0,0,0,0.08)`,
            }}
          >
            {MOBILE_NAV.map((item) => {
              const Icon = item.icon;
              const selected = isSelected(item.href);
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  className="flex flex-1 flex-col items-center gap-1 rounded-2xl py-1"
                >
                  <span
                    className="flex items-center justify-center rounded-[18px] px-3.5 py-1.5 transition-all duration-200"
                    style={{
                      background: selected
                        ? `linear-gradient(135deg, ${item.color}, ${item.color}CC)`
                        : `${item.color}1A`,
                      color: selected
                        ? item.color === "#F7B93E"
                          ? "#0E0E10"
                          : "#FFFFFF"
                        : item.color,
                      boxShadow: selected
                        ? `0 3px 10px ${item.color}55`
                        : "none",
                      transform: selected ? "scale(1.06)" : "scale(1)",
                    }}
                  >
                    <Icon size={19} strokeWidth={selected ? 2.4 : 2} />
                  </span>
                  <span
                    className="text-[10.5px] tracking-tight"
                    style={{
                      color: selected ? item.color : "var(--muted)",
                      fontWeight: selected ? 800 : 600,
                    }}
                  >
                    {item.label}
                  </span>
                </Link>
              );
            })}
          </div>
        </nav>
      )}
    </div>
  );
}
