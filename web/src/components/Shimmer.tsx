"use client";

import React from "react";

export function CardListShimmer({ count = 5 }: { count?: number }) {
  return (
    <div className="space-y-3 animate-pulse">
      {Array.from({ length: count }).map((_, i) => (
        <div
          key={i}
          className="h-24 rounded-3xl bg-[var(--card-surface)] border border-[var(--border)] p-4 flex items-center gap-4"
        >
          <div className="h-12 w-12 rounded-2xl bg-[var(--border)]/70 shrink-0" />
          <div className="flex-1 space-y-2.5">
            <div className="h-4 w-2/3 rounded-full bg-[var(--border)]/80" />
            <div className="h-3 w-1/3 rounded-full bg-[var(--border)]/60" />
          </div>
        </div>
      ))}
    </div>
  );
}
