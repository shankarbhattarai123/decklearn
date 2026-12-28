import type { CefrLevel } from "./types";

let currentAudio: HTMLAudioElement | null = null;
let currentText: string | null = null;
const clipUrlCache = new Map<string, string | null>();

const listeners = new Set<() => void>();

export function subscribeAudio(cb: () => void): () => void {
  listeners.add(cb);
  return () => listeners.delete(cb);
}

function notify() {
  listeners.forEach((cb) => cb());
}

export function getPlayingText(): string | null {
  return currentText;
}

function normalizeKey(text: string): string {
  return text.trim().replace(/\s+/g, " ");
}

export function stopSpeaking() {
  if (currentAudio) {
    currentAudio.pause();
    currentAudio.src = "";
    currentAudio = null;
  }
  if (typeof window !== "undefined" && "speechSynthesis" in window) {
    window.speechSynthesis.cancel();
  }
  currentText = null;
  notify();
}

export async function speakGerman(
  text: string,
  options: { level?: CefrLevel; rate?: number } = {},
): Promise<void> {
  if (typeof window === "undefined") return;
  const clean = normalizeKey(text);
  if (!clean) return;

  // Toggle off if already speaking this exact text
  if (currentText === clean) {
    stopSpeaking();
    return;
  }

  stopSpeaking();
  currentText = clean;
  notify();

  const rate = Math.min(1.25, Math.max(0.5, options.rate ?? 1.0));
  const level = options.level ?? "A1";
  const cacheKey = `${level}::${clean}`;

  // 1. Play exact CC0 Thorsten Neural German audio via our Next.js /api/audio route
  try {
    let blobUrl = clipUrlCache.get(cacheKey);
    if (blobUrl === undefined) {
      const res = await fetch(
        `/api/audio?text=${encodeURIComponent(clean)}&level=${encodeURIComponent(level)}`,
      );
      if (res.ok) {
        const blob = await res.blob();
        blobUrl = URL.createObjectURL(blob);
        clipUrlCache.set(cacheKey, blobUrl);
      } else {
        clipUrlCache.set(cacheKey, null);
        blobUrl = null;
      }
    }

    if (blobUrl) {
      // Make sure user didn't cancel/switch while fetching
      if (currentText !== clean) return;
      const audio = new Audio(blobUrl);
      audio.playbackRate = rate;
      currentAudio = audio;
      audio.onended = () => {
        if (currentText === clean) {
          currentText = null;
          currentAudio = null;
          notify();
        }
      };
      audio.onerror = () => {
        speakViaWebSpeech(clean, rate);
      };
      await audio.play();
      return;
    }
  } catch {
    // Fall through to Web Speech API
  }

  // 2. Fallback: native browser Web Speech API (for dynamic generated sentences)
  speakViaWebSpeech(clean, rate);
}

function speakViaWebSpeech(clean: string, rate: number) {
  if (typeof window === "undefined" || !("speechSynthesis" in window)) {
    currentText = null;
    notify();
    return;
  }
  const utter = new SpeechSynthesisUtterance(clean);
  utter.lang = "de-DE";
  utter.rate = Math.min(1.0, rate * 0.9);
  const voices = window.speechSynthesis.getVoices();
  const germanVoice =
    voices.find((v) => v.lang.toLowerCase().startsWith("de-de")) ??
    voices.find((v) => v.lang.toLowerCase().startsWith("de"));
  if (germanVoice) utter.voice = germanVoice;

  utter.onend = () => {
    if (currentText === clean) {
      currentText = null;
      notify();
    }
  };
  utter.onerror = () => {
    if (currentText === clean) {
      currentText = null;
      notify();
    }
  };
  window.speechSynthesis.speak(utter);
}

let correctSfx: HTMLAudioElement | null = null;
let wrongSfx: HTMLAudioElement | null = null;

export function playQuizSfx(isCorrect: boolean) {
  if (typeof window === "undefined") return;
  try {
    if (isCorrect) {
      correctSfx ??= new Audio("/audio/correct.wav");
      correctSfx.currentTime = 0;
      void correctSfx.play();
    } else {
      wrongSfx ??= new Audio("/audio/wrong.wav");
      wrongSfx.currentTime = 0;
      void wrongSfx.play();
    }
  } catch {
    // Ignore autoplay restriction errors
  }
}
