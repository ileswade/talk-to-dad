import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
const source = await readFile(new URL('./src/index.js', import.meta.url), 'utf8');
const { Room } = await import('data:text/javascript;base64,' + Buffer.from(source).toString('base64'));
const stored = new Map();
const received = [];
const replies = [];
const dad = { send: raw => received.push(JSON.parse(raw)) };
const family = { send: raw => replies.push(JSON.parse(raw)) };
let dadOnline = true;
const state = {
  storage: { get: async k => stored.get(k), put: async (k, v) => stored.set(k, v) },
  getTags: ws => ws === dad ? ['dad'] : ['family', 'name:Iles'],
  getWebSockets: role => role === 'dad' ? (dadOnline ? [dad] : []) : [family],
};
const room = new Room(state);
await room.webSocketMessage(family, JSON.stringify({ type: 'audio-pause', paused: true, id: 'pause' }));
assert.equal(received.length, 1);
assert.equal(received[0].paused, true);
assert.equal(received[0].from, 'Iles');
assert.ok(Math.abs(Date.now() - received[0].at) < 1000);
await room.webSocketMessage(family, JSON.stringify({ type: 'audio-pause', paused: 'false' }));
assert.equal(received.length, 1, 'invalid boolean must not reach Dad');
await room.webSocketMessage(dad, JSON.stringify({ type: 'presence', audioPaused: true }));
assert.equal(replies.at(-1).audioPaused, true);
assert.equal(stored.get('presence').audioPaused, true);
dadOnline = false;
await room.webSocketMessage(family, JSON.stringify({ type: 'audio-pause', paused: false, id: 'resume' }));
assert.equal(stored.get('pending'), undefined, 'offline resume must never queue and surprise Dad later');
assert.equal(replies.at(-1).type, 'error');
console.log('PASS pause routing, validation, authoritative presence, and no offline resume queue');
