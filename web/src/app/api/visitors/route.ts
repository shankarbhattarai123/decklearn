import { NextRequest, NextResponse } from "next/server";
import fs from "node:fs";
import path from "node:path";

const SET_KEY = "decklearn:unique_devices";
const LOCAL_FILE = path.resolve(process.cwd(), ".visitors.json");

const UPSTASH_URL = process.env.UPSTASH_REDIS_REST_URL;
const UPSTASH_TOKEN = process.env.UPSTASH_REDIS_REST_TOKEN;

async function readUpstashCount(): Promise<number | null> {
  if (!UPSTASH_URL || !UPSTASH_TOKEN) return null;
  try {
    const res = await fetch(`${UPSTASH_URL}/scard/${SET_KEY}`, {
      headers: { Authorization: `Bearer ${UPSTASH_TOKEN}` },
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
  if (!UPSTASH_URL || !UPSTASH_TOKEN) return null;
  try {
    await fetch(
      `${UPSTASH_URL}/sadd/${SET_KEY}/${encodeURIComponent(deviceId)}`,
      {
        method: "POST",
        headers: { Authorization: `Bearer ${UPSTASH_TOKEN}` },
        cache: "no-store",
      },
    );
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

function writeLocalDevices(devices: string[]) {
  try {
    fs.writeFileSync(
      LOCAL_FILE,
      JSON.stringify({ count: devices.length, devices }),
      "utf8",
    );
  } catch {
    // Ignore read-only filesystem errors in serverless environments
  }
}

export async function GET() {
  const remote = await readUpstashCount();
  const count = remote ?? readLocalDevices().length;
  return NextResponse.json(
    { count },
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

  const remote = await addUpstashDevice(deviceId);
  if (remote !== null) {
    return NextResponse.json(
      { count: remote },
      { headers: { "Cache-Control": "no-store" } },
    );
  }

  const devices = readLocalDevices();
  if (!devices.includes(deviceId)) {
    devices.push(deviceId);
    writeLocalDevices(devices);
  }
  return NextResponse.json(
    { count: devices.length },
    { headers: { "Cache-Control": "no-store" } },
  );
}
