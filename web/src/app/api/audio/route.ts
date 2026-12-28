import { NextRequest, NextResponse } from "next/server";
import fs from "node:fs";
import path from "node:path";

const R2_BASE_URL =
  "https://pub-6a10b3f0eb1e4b6fbdc7f29e81e81893.r2.dev/decklearn";

const PACKS = [
  { id: "a1_a2", bin: "german_pack.bin", index: "german_pack_index.json" },
  { id: "b1", bin: "german_b1_pack.bin", index: "german_b1_pack_index.json" },
  { id: "b2", bin: "german_b2_pack.bin", index: "german_b2_pack_index.json" },
  { id: "c1", bin: "german_c1_pack.bin", index: "german_c1_pack_index.json" },
  { id: "c2", bin: "german_c2_pack.bin", index: "german_c2_pack_index.json" },
] as const;

type PackIndex = Record<string, [number, number]>;

const indexCache = new Map<string, PackIndex | null>();

function fnv1a32(bytes: Uint8Array, seed: number): number {
  let h = seed >>> 0;
  for (let i = 0; i < bytes.length; i++) {
    h ^= bytes[i];
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

/** Exact match for Flutter's GermanAudioKey.forText(text) */
function audioKeyForText(text: string): string {
  const bytes = new TextEncoder().encode(text.trim());
  const h1 = fnv1a32(bytes, 0x811c9dc5);
  const h2 = fnv1a32(bytes, 0x9e3779b9);
  return h1.toString(16).padStart(8, "0") + h2.toString(16).padStart(8, "0");
}

function localR2Path(filename: string): string {
  return path.resolve(process.cwd(), "..", "r2_upload", filename);
}

async function loadPackIndex(
  pack: (typeof PACKS)[number],
): Promise<PackIndex | null> {
  if (indexCache.has(pack.id)) return indexCache.get(pack.id) ?? null;

  // 1. Try local r2_upload folder first (instant during local dev)
  try {
    const localFile = localR2Path(pack.index);
    if (fs.existsSync(localFile)) {
      const parsed = JSON.parse(fs.readFileSync(localFile, "utf8")) as PackIndex;
      indexCache.set(pack.id, parsed);
      return parsed;
    }
  } catch {
    // Fall through to remote R2
  }

  // 2. Fetch from Cloudflare R2 server-side (zero browser CORS issues)
  try {
    const res = await fetch(`${R2_BASE_URL}/${pack.index}`, {
      cache: "force-cache",
    });
    if (!res.ok) throw new Error(`HTTP ${res.status}`);
    const parsed = (await res.json()) as PackIndex;
    indexCache.set(pack.id, parsed);
    return parsed;
  } catch {
    indexCache.set(pack.id, null);
    return null;
  }
}

async function readClipBytes(
  pack: (typeof PACKS)[number],
  offset: number,
  length: number,
): Promise<Uint8Array | null> {
  // 1. Local disk slice if r2_upload/*.bin exists
  try {
    const localBin = localR2Path(pack.bin);
    if (fs.existsSync(localBin)) {
      const fd = fs.openSync(localBin, "r");
      try {
        const buf = Buffer.alloc(length);
        fs.readSync(fd, buf, 0, length, offset);
        return new Uint8Array(buf);
      } finally {
        fs.closeSync(fd);
      }
    }
  } catch {
    // Fall through to remote R2 Range fetch
  }

  // 2. Remote Cloudflare R2 byte-range request
  try {
    const res = await fetch(`${R2_BASE_URL}/${pack.bin}`, {
      headers: { Range: `bytes=${offset}-${offset + length - 1}` },
    });
    if (!res.ok && res.status !== 206) return null;
    const arr = await res.arrayBuffer();
    return new Uint8Array(arr);
  } catch {
    return null;
  }
}

export async function GET(request: NextRequest) {
  const text = request.nextUrl.searchParams.get("text")?.trim();
  const level = (request.nextUrl.searchParams.get("level") ?? "A1").toUpperCase();

  if (!text) {
    return NextResponse.json({ error: "Missing text" }, { status: 400 });
  }

  const key = audioKeyForText(text);

  // Check the active level's pack first, then all remaining packs
  const preferredId =
    level === "A1" || level === "A2" ? "a1_a2" : level.toLowerCase();
  const ordered = [
    ...PACKS.filter((p) => p.id === preferredId),
    ...PACKS.filter((p) => p.id !== preferredId),
  ];

  for (const pack of ordered) {
    const idx = await loadPackIndex(pack);
    const entry = idx?.[key];
    if (entry && entry.length === 2 && entry[1] > 0) {
      const [offset, length] = entry;
      const bytes = await readClipBytes(pack, offset, length);
      if (bytes) {
        return new NextResponse(Buffer.from(bytes), {
          status: 200,
          headers: {
            "Content-Type": "audio/mp4",
            "Content-Length": String(bytes.byteLength),
            "Cache-Control": "public, max-age=31536000, immutable",
          },
        });
      }
    }
  }

  return NextResponse.json({ error: "Clip not found" }, { status: 404 });
}
