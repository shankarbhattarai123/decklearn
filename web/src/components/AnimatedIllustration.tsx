"use client";

import { useState, type MouseEvent } from "react";

interface AnimatedIllustrationProps {
  src: string;
  variant: "hero" | "culture";
  alt?: string;
  onTapAccent?: () => void;
}

export function AnimatedIllustration({
  src,
  variant,
  alt = "",
  onTapAccent,
}: AnimatedIllustrationProps) {
  const [tilt, setTilt] = useState({ rx: 0, ry: 0 });

  const handleMouseMove = (e: MouseEvent<HTMLDivElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const x = (e.clientX - rect.left) / rect.width - 0.5;
    const y = (e.clientY - rect.top) / rect.height - 0.5;
    setTilt({
      rx: Number((-y * 6).toFixed(2)),
      ry: Number((x * 6).toFixed(2)),
    });
  };

  const handleMouseLeave = () => {
    setTilt({ rx: 0, ry: 0 });
  };

  return (
    <div
      onMouseMove={handleMouseMove}
      onMouseLeave={handleMouseLeave}
      className="relative mx-auto w-full max-w-[660px] select-none"
      style={{ perspective: "1000px" }}
    >
      <div
        className="relative transition-transform duration-300 ease-out"
        style={{
          transform: `rotateX(${tilt.rx}deg) rotateY(${tilt.ry}deg)`,
        }}
      >
        {/* Main illustration with gentle continuous motion */}
        <img
          src={src}
          alt={alt}
          className={`mx-auto block w-full ${
            variant === "hero" ? "animate-illust-float" : "animate-illust-sway"
          }`}
        />

        {/* Hero ambient accents: live sound equalizer + floating greeting chip */}
        {variant === "hero" && (
          <>
            <button
              type="button"
              onClick={onTapAccent}
              aria-label="Play sample German audio"
              className="animate-badge-bob absolute top-[7%] right-[4%] flex items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)]/95 px-3 py-1.5 shadow-sm backdrop-blur-xs transition-colors hover:border-[var(--hero-purple)]"
              style={{ animationDelay: "0.4s" }}
            >
              <span className="flex h-3.5 items-end gap-[2.5px]">
                <span
                  className="animate-eq-bar h-full w-[2.5px] rounded-full bg-[var(--hero-purple)]"
                  style={{ animationDelay: "0s" }}
                />
                <span
                  className="animate-eq-bar h-full w-[2.5px] rounded-full bg-[var(--hero-purple)]"
                  style={{ animationDelay: "0.22s" }}
                />
                <span
                  className="animate-eq-bar h-full w-[2.5px] rounded-full bg-[var(--hero-purple)]"
                  style={{ animationDelay: "0.45s" }}
                />
                <span
                  className="animate-eq-bar h-full w-[2.5px] rounded-full bg-[var(--hero-purple)]"
                  style={{ animationDelay: "0.15s" }}
                />
              </span>
              <span className="text-[11px] font-bold text-[var(--ink)]">
                DE Audio
              </span>
            </button>

            <div
              className="animate-badge-bob pointer-events-none absolute bottom-[8%] left-[3%] hidden items-center gap-1.5 rounded-full border border-[var(--border)] bg-[var(--card-surface)]/95 px-3 py-1.5 text-[11px] font-bold shadow-sm backdrop-blur-xs sm:flex"
              style={{ animationDelay: "1.6s" }}
            >
              <span className="text-[#3A86FF]">der</span>
              <span className="text-[var(--muted)]">·</span>
              <span className="text-[#EA4E3D]">die</span>
              <span className="text-[var(--muted)]">·</span>
              <span className="text-[#2D6E52] dark:text-[#66BB6A]">das</span>
            </div>
          </>
        )}

        {/* Berlin café ambient accents: drifting autumn leaves + subtle audio pulse */}
        {variant === "culture" && (
          <>
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              className="animate-leaf-drift pointer-events-none absolute top-[18%] left-[12%] h-4 w-4 text-[#EA4E3D]"
              style={{ animationDelay: "0s", animationDuration: "6.8s" }}
              fill="currentColor"
            >
              <path d="M17 3C11 3 6 7.5 6 14c0 2 .6 3.8 1.6 5.2 1.4 1 3.2 1.6 5.2 1.6 6.5 0 11-5 11-11 0-2.5-.8-4.8-2.2-6.6C20.2 3.1 18.6 3 17 3Z" />
            </svg>
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              className="animate-leaf-drift pointer-events-none absolute top-[14%] right-[16%] h-3.5 w-3.5 text-[#F7B93E]"
              style={{ animationDelay: "2.3s", animationDuration: "7.8s" }}
              fill="currentColor"
            >
              <path d="M17 3C11 3 6 7.5 6 14c0 2 .6 3.8 1.6 5.2 1.4 1 3.2 1.6 5.2 1.6 6.5 0 11-5 11-11 0-2.5-.8-4.8-2.2-6.6C20.2 3.1 18.6 3 17 3Z" />
            </svg>
            <svg
              aria-hidden="true"
              viewBox="0 0 24 24"
              className="animate-leaf-drift pointer-events-none absolute top-[26%] right-[8%] h-3 w-3 text-[#2D6E52]"
              style={{ animationDelay: "4.4s", animationDuration: "6.2s" }}
              fill="currentColor"
            >
              <path d="M17 3C11 3 6 7.5 6 14c0 2 .6 3.8 1.6 5.2 1.4 1 3.2 1.6 5.2 1.6 6.5 0 11-5 11-11 0-2.5-.8-4.8-2.2-6.6C20.2 3.1 18.6 3 17 3Z" />
            </svg>
          </>
        )}
      </div>
    </div>
  );
}
