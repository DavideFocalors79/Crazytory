import http from "node:http";
import crypto from "node:crypto";
import { WebSocketServer } from "ws";

const port = Number(process.env.PORT || 8787);
const rooms = new Map();
const server = http.createServer((req, res) => {
  res.writeHead(req.url === "/health" ? 200 : 404, { "content-type": "application/json" });
  res.end(JSON.stringify({ ok: req.url === "/health" }));
});
const wss = new WebSocketServer({ server, maxPayload: 64 * 1024 });

function send(ws, value) {
  if (ws.readyState === ws.OPEN) ws.send(JSON.stringify(value));
}

function code() {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let out = "";
  for (let i = 0; i < 6; i++) out += alphabet[crypto.randomInt(alphabet.length)];
  return out;
}

function leave(ws) {
  const room = rooms.get(ws.roomCode);
  if (!room) return;
  room.clients.delete(ws.id);
  for (const other of room.clients.values()) send(other, { type: "peer-left", peerId: ws.id });
  if (room.hostId === ws.id) {
    for (const other of room.clients.values()) {
      send(other, { type: "room-closed", reason: "Host disconnesso" });
      other.close(1000, "Host left");
    }
    rooms.delete(ws.roomCode);
  } else if (room.clients.size === 0) {
    rooms.delete(ws.roomCode);
  }
}

wss.on("connection", (ws) => {
  ws.id = crypto.randomUUID();
  send(ws, { type: "hello", playerId: ws.id });

  ws.on("message", (raw) => {
    let msg;
    try { msg = JSON.parse(raw.toString()); }
    catch { return send(ws, { type: "error", reason: "Messaggio non valido" }); }

    if (msg.type === "create") {
      if (ws.roomCode) leave(ws);
      let roomCode;
      do { roomCode = code(); } while (rooms.has(roomCode));
      const room = {
        code: roomCode,
        hostId: ws.id,
        mode: msg.mode === "coop" ? "coop" : "pvp",
        difficulty: Math.max(0, Math.min(5, Number(msg.difficulty || 0))),
        clients: new Map([[ws.id, ws]]),
        names: new Map([[ws.id, String(msg.name || "Host").slice(0, 24)]])
      };
      rooms.set(roomCode, room);
      ws.roomCode = roomCode;
      send(ws, { type: "room-created", code: roomCode, playerId: ws.id, mode: room.mode, difficulty: room.difficulty });
      return;
    }

    if (msg.type === "join") {
      const roomCode = String(msg.code || "").trim().toUpperCase();
      const room = rooms.get(roomCode);
      if (!room) return send(ws, { type: "error", reason: "Codice stanza non trovato" });
      const max = room.mode === "coop" ? 4 : 2;
      if (room.clients.size >= max) return send(ws, { type: "error", reason: "Stanza piena" });
      if (ws.roomCode) leave(ws);
      ws.roomCode = roomCode;
      room.clients.set(ws.id, ws);
      room.names.set(ws.id, String(msg.name || "Giocatore").slice(0, 24));
      send(ws, { type: "joined", code: roomCode, playerId: ws.id, hostId: room.hostId, mode: room.mode, difficulty: room.difficulty });
      const host = room.clients.get(room.hostId);
      if (host) send(host, { type: "peer-joined", peerId: ws.id, name: room.names.get(ws.id) });
      return;
    }

    if (msg.type === "signal") {
      const room = rooms.get(ws.roomCode);
      const target = room?.clients.get(String(msg.to));
      if (!room || !target) return;
      send(target, { type: "signal", from: ws.id, data: msg.data });
      return;
    }
  });

  ws.on("close", () => leave(ws));
});

server.listen(port, "0.0.0.0", () => {
  console.log(`Crazytory signaling listening on :${port}`);
});
