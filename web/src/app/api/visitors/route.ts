import { NextRequest, NextResponse } from "next/server";
import fs from "node:fs";
import path from "node:path";

const SET_KEY = "decklearn:unique_devices";
const KV_COUNT_KEY = "total_count";
const LOCAL_FILE = path.resolve(process.cwd(), ".visitors.json");

// In-memory fallback so warm serverless isolates never drop back to 0
const memoryDevices = new Set<string>();

type KVNamespaceLike = {
  get(key: string): Promise<string | null>;
  put(key: string, value: string): Promise<void>;
};

async function getVisitorsKV(): Promise<KVNamespaceLike | null> {
  try {
    const { getCloudflareContext } = await import("@opennextjs/cloudflare");
    const ctx = await getCloudflareContext({ async: true });
    const env = ctx?.env as Record<string, unknown> | undefined;
    const kv = env?.VISITORS_KV as KVNamespaceLike | undefined;
    if (kv && typeof kv.get === "function" && typeof kv.put === "function") {
      return kv;
    }
  } catch {
    // Running outside Cloudflare Workers (e.g. local next dev)
  }
  return null;
}

async function readUpstashCount(): Promise<number | null> {
  const url = process.env.UPSTASH_REDIS_REST_URL;
  const token = process.env.UPSTASH_REDIS_REST_TOKEN;
  if (!url || !token) return null;
  try {
    const res = await fetch(`${url}/scard/${SET_KEY}`, {
      headers: { Authorization: `Bearer ${token}` },
      cache: "no-store",
    });
    if (!res.ok) return null;
    const data = (await res.json()) as { result: number };
    return Number(data.result) || 0;
  } catch {
    return null;
  }
}

async function addUpstashDevice(deviceId: string): Promise<number | null> {
  const url = process.env.UPSTASH_REDIS_REST_URL;
  const token = process.env.UPSTASH_REDIS_REST_TOKEN;
  if (!url || !token) return null;
  try {
    await fetch(`${url}/sadd/${SET_KEY}/${encodeURIComponent(deviceId)}`, {
      method: "POST",
      headers: { Authorization: `Bearer ${token}` },
      cache: "no-store",
    });
    return await readUpstashCount();
  } catch {
    return null;
  }
}

function readLocalDevices(): string[] {
  try {
    if (!fs.existsSync(LOCAL_FILE)) return [];
    const data = JSON.parse(fs.readFileSync(LOCAL_FILE, "utf8")) as {
      devices?: string[];
    };
    return Array.isArray(data.devices) ? data.devices : [];
  } catch {
    return [];
  }
}

function writeLocalDevices(devices: string[]): boolean {
  try {
    fs.writeFileSync(
      LOCAL_FILE,
      JSON.stringify({ count: devices.length, devices }),
      "utf8",
    );
    return true;
  } catch {
    return false;
  }
}

export async function GET() {
  // 1. Cloudflare KV (production)
  const kv = await getVisitorsKV();
  if (kv) {
    const raw = await kv.get(KV_COUNT_KEY);
    return NextResponse.json(
      { count: Number(raw) || 0, persisted: true },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  // 2. Upstash Redis (optional)
  const remote = await readUpstashCount();
  if (remote !== null) {
    return NextResponse.json(
      { count: remote, persisted: true },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  // 3. Local file + in-memory fallback
  const local = readLocalDevices();
  for (const id of local) memoryDevices.add(id);
  return NextResponse.json(
    { count: memoryDevices.size, persisted: local.length > 0 },
    { headers: { "Cache-Control": "no-store" } },
  );
}

export async function POST(request: NextRequest) {
  let deviceId = "";
  try {
    const body = (await request.json()) as { deviceId?: string };
    deviceId = (body.deviceId ?? "").trim().slice(0, 80);
  } catch {
    // ignore invalid JSON
  }

  if (!deviceId) {
    return GET();
  }

  // 1. Cloudflare KV (production)
  const kv = await getVisitorsKV();
  if (kv) {
    const deviceKey = `device:${deviceId}`;
    const existing = await kv.get(deviceKey);
    const current = Number(await kv.get(KV_COUNT_KEY)) || 0;
    if (existing) {
      return NextResponse.json(
        { count: Math.max(current, 1), persisted: true },
        { headers: { "Cache-Control": "no-store" } },
      );
    }
    const next = current + 1;
    await Promise.all([
      kv.put(deviceKey, "1"),
      kv.put(KV_COUNT_KEY, String(next)),
    ]);
    return NextResponse.json(
      { count: next, persisted: true },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  // 2. Upstash Redis (optional)
  const remote = await addUpstashDevice(deviceId);
  if (remote !== null) {
    return NextResponse.json(
      { count: remote, persisted: true },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  // 3. Local file + in-memory fallback
  const devices = readLocalDevices();
  for (const id of devices) memoryDevices.add(id);
  memoryDevices.add(deviceId);
  const all = Array.from(memoryDevices);
  const saved = writeLocalDevices(all);

  return NextResponse.json(
    { count: all.length, persisted: saved },
    { headers: { "Cache-Control": "no-store" } },
  );
}
