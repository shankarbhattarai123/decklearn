"use client";

import React, { useEffect, useState } from "react";
import { Pause, Volume2 } from "lucide-react";
import { getPlayingText, speakGerman, subscribeAudio } from "@/lib/audio";
import { useAppStore } from "@/lib/store";

export function AudioButton({
  text,
  size = "md",
  className = "",
}: {
  text: string;
  size?: "sm" | "md" | "lg";
  className?: string;
}) {
  const { state } = useAppStore();
  const [playing, setPlaying] = useState(false);

  useEffect(() => {
    const clean = text.trim().replace(/\s+/g, " ");
    const sync = () => setPlaying(getPlayingText() === clean);
    sync();
    return subscribeAudio(sync);
  }, [text]);

  const dim =
    size === "sm"
      ? "h-8 w-8"
      : size === "lg"
        ? "h-12 w-12"
        : "h-10 w-10";
  const iconSize = size === "sm" ? 16 : size === "lg" ? 22 : 18;

  return (
    <button
      type="button"
      aria-label={playing ? `Stop audio for ${text}` : `Listen to ${text}`}
      onClick={(e) => {
        e.stopPropagation();
        void speakGerman(text, {
          level: state.level,
          rate: state.voiceSpeed,
        });
      }}
      className={`inline-flex shrink-0 items-center justify-center rounded-full transition-all active:scale-95 ${dim} ${
        playing
          ? "bg-[var(--hero-purple)] text-white shadow-md shadow-[#7A63C9]/30"
          : "bg-[#7A63C9]/12 text-[var(--hero-purple)] hover:bg-[#7A63C9]/20"
      } ${className}`}
    >
      {playing ? <Pause size={iconSize} /> : <Volume2 size={iconSize} />}
    </button>
  );
}
