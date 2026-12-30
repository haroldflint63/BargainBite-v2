// Protects the AI services: a limit for each visitor, and a pause for a
// service that keeps failing.
//
// Both live in the memory of one running copy of the function. The host may
// run several copies, so the limits are approximate. Spending limits belong
// with each provider.

const MINUTE = 60_000;

/** High enough for a class behind one campus address, too low for a script. */
const REQUESTS_PER_MINUTE = 120;

/** Failures in a row before a service is left alone. */
const FAILURES = 3;
const PAUSE = 30_000;
const LONGEST_PAUSE = 10 * MINUTE;

/** Counts requests by address. The addresses are forgotten every minute. */
export class VisitorLimit {
  #counts = new Map();
  #started = 0;

  /** Milliseconds this visitor has to wait, or 0. */
  wait(address, now = Date.now()) {
    if (now - this.#started >= MINUTE) {
      this.#started = now;
      this.#counts.clear();
    }
    const count = (this.#counts.get(address) ?? 0) + 1;
    this.#counts.set(address, count);
    return count > REQUESTS_PER_MINUTE ? this.#started + MINUTE - now : 0;
  }
}

/** A circuit breaker for each service. */
export class Breaker {
  #services = new Map();

  /** Milliseconds until [service] may be called again, or 0. */
  wait(service, now = Date.now()) {
    return Math.max(0, (this.#services.get(service)?.until ?? 0) - now);
  }

  /**
   * Learns from an answer. A service that says when to come back is left alone
   * until then. After the pause one more failure starts the next one.
   */
  record(service, response, now = Date.now()) {
    if (response.status !== 429 && response.status < 500) {
      this.#services.delete(service);
      return;
    }
    const failures = (this.#services.get(service)?.failures ?? 0) + 1;
    const asked = Number(response.headers.get('retry-after')) * 1000;
    const pause = asked > 0 ? asked : failures >= FAILURES ? PAUSE : 0;
    this.#services.set(service, {
      failures,
      until: now + Math.min(pause, LONGEST_PAUSE),
    });
  }

  reset() {
    this.#services.clear();
  }
}

/**
 * Writes one line of JSON that a log search can filter. Never pass it anything
 * that a student typed, or an address.
 */
export const log = (fields) => console.log(JSON.stringify(fields));
