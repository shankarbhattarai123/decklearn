"use client";

import React, { useEffect, useState } from "react";
import { Users } from "lucide-react";

const DEVICE_ID_KEY = "decklearn_device_id_v1";
const REGISTERED_KEY = "decklearn_device_registered_v1";

function getOrCreateDeviceId(): string {
  let id = window.localStorage.getItem(DEVICE_ID_KEY);
  if (!id) {
    id =
      typeof crypto !== "undefined" && "randomUUID" in crypto
        ? crypto.randomUUID()
        : `${Date.now()}-${Math.random().toString(36).slice(2, 11)}`;
    window.localStorage.setItem(DEVICE_ID_KEY, id);
  }
  return id;
}

export function VisitorCounter() {
  const [count, setCount] = useState<number | null>(null);

  useEffect(() => {
    let active = true;

    async function track() {
      try {
        const deviceId = getOrCreateDeviceId();
        const alreadyRegistered =
          window.localStorage.getItem(REGISTERED_KEY) === "1";

        const res = await fetch(
          "/api/visitors",
          alreadyRegistered
            ? { method: "GET" }
            : {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({ deviceId }),
              },
        );
        if (!res.ok) return;
        const data = (await res.json()) as { count: number };
        if (!alreadyRegistered) {
          window.localStorage.setItem(REGISTERED_KEY, "1");
        }
        if (active && typeof data.count === "number") {
          setCount(data.count);
        }
      } catch {
        // Ignore network errors silently
      }
    }

    void track();
    return () => {
      active = false;
    };
  }, []);

  if (count === null) return null;

  return (
    <span className="inline-flex items-center gap-1.5 text-sm font-medium text-[var(--muted)]">
      <Users size={15} className="text-[#2D6E52]" />
      <strong className="text-base font-bold text-[var(--ink)]">
        {count.toLocaleString()}
      </strong>
      <span>{count === 1 ? "learner" : "learners"}</span>
    </span>
  );
}
