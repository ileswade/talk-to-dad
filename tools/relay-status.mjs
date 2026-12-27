// Read-only: is Dad's Mac connected to the relay, and its last presence. Prints no chat content.
import { readFileSync } from "fs";
const key = readFileSync(process.env.HOME + "/Library/Application Support/com.ris.ttdfamily/relayKey", "utf8").trim();
const ws = new WebSocket("wss://ttd-relay.ileswade-bb2.workers.dev/ws?role=family&name=status", { headers: { Authorization: `Bearer ${key}` } });
ws.onmessage = (e) => { const m = JSON.parse(e.data); if (m.type === "welcome") { const p = m.presence;
  console.log("dadOnline:", m.dadOnline, "| version:", p?.version ?? "?", "| paused:", p?.audioPaused ?? "not supported", "| speaking:", p?.speaking ?? "?", "| listening:", p?.listening ?? "?", "| idle s:", p?.idleSeconds ?? "?", "| presence at:", p ? new Date(p.at).toLocaleString("en-CA",{timeZone:"America/Edmonton"}) : "none", "| history lines:", m.history.length);
  process.exit(0); } };
setTimeout(() => { console.log("no answer from relay"); process.exit(0); }, 8000);
