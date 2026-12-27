import { pushSync } from './fcm.js';

/**
 * Instant delivery without Firebase. Each locker app keeps one long-poll request open
 * (POST /agent/v1/wait); when the shop locks, unlocks, asks for the location or sends a notice,
 * wakeDevice() answers that request at once and the phone syncs within a second or two.
 * In memory, so it assumes one server instance (Railway / one VPS). With several instances the
 * phone still catches up on its next wait or heartbeat, just not instantly.
 */
type Waiter = (changed: boolean) => void;
const waiters = new Map<string, Set<Waiter>>();

export function waitForWake(deviceId: string, ms: number, signal?: AbortSignal): Promise<boolean> {
  return new Promise((resolve) => {
    let set = waiters.get(deviceId);
    if (!set) { set = new Set(); waiters.set(deviceId, set); }
    const done: Waiter = (changed) => {
      clearTimeout(timer);
      const s = waiters.get(deviceId);
      s?.delete(done);
      if (s && s.size === 0) waiters.delete(deviceId);
      resolve(changed);
    };
    const timer = setTimeout(() => done(false), ms);
    signal?.addEventListener('abort', () => done(false), { once: true });
    set.add(done);
  });
}

/** Wakes the phone: answers its open wait request and sends a Firebase push if configured. */
export function wakeDevice(deviceId: string, fcmToken: string | null | undefined, log?: { warn: (o: unknown, m: string) => void }) {
  const set = waiters.get(deviceId);
  if (set) for (const w of [...set]) w(true);
  void pushSync(fcmToken, log);
}

export function openWaits(): number {
  let n = 0;
  for (const s of waiters.values()) n += s.size;
  return n;
}
