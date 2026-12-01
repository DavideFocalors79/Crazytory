(() => {
  // PeerJS Cloud gestisce solo signaling/peer ID. Dopo connect(), i messaggi
  // viaggiano direttamente sui WebRTC DataChannel tra i dispositivi.
  const state = {
    peer: null, ownId: "", hostId: "", host: false, room: "",
    connections: new Map(), inbox: [], pending: null, ready: false,
    attempts: 0
  };
  const emit = (value) => state.inbox.push(JSON.stringify(value));

  function code() {
    return String(Math.floor(100000 + Math.random() * 900000));
  }

  function ensureLibrary() {
    return new Promise((resolve, reject) => {
      if (window.Peer) return resolve();
      const found = document.querySelector("script[data-crazytory-peerjs]");
      if (found) {
        found.addEventListener("load", resolve, { once: true });
        found.addEventListener("error", reject, { once: true });
        return;
      }
      const s = document.createElement("script");
      s.src = "https://unpkg.com/peerjs@1.5.2/dist/peerjs.min.js";
      s.async = true;
      s.dataset.crazytoryPeerjs = "1";
      s.onload = resolve;
      s.onerror = () => reject(new Error("PeerJS non caricato"));
      document.head.appendChild(s);
    });
  }

  function attach(conn) {
    state.connections.set(conn.peer, conn);
    conn.on("open", () => {
      emit({ type: "peer-open", peerId: conn.peer });
      if (!state.host) emit({ type: "joined-ready", peerId: conn.peer });
    });
    conn.on("data", (data) => emit({ type: "p2p-message", from: conn.peer, data: typeof data === "string" ? data : JSON.stringify(data) }));
    conn.on("close", () => {
      state.connections.delete(conn.peer);
      emit({ type: "peer-left", peerId: conn.peer });
    });
    conn.on("error", (err) => emit({ type: "error", reason: `Peer ${conn.peer}: ${err.message || err}` }));
  }

  function createPeer(id) {
    const p = new Peer(id, { debug: 1 });
    p.on("open", (peerId) => {
      state.ready = true;
      state.ownId = peerId;
      state.hostId = state.host ? peerId : state.hostId;
      emit(state.host
        ? { type: "room-created", code: state.room, playerId: peerId, mode: state.pending.mode, difficulty: state.pending.difficulty }
        : { type: "joined", code: state.room, playerId: peerId, hostId: state.hostId, mode: state.pending.mode || "pvp", difficulty: state.pending.difficulty || 0 });
    });
    p.on("connection", (conn) => {
      attach(conn);
      emit({ type: "peer-joined", peerId: conn.peer, name: state.pending?.guestName || "Giocatore" });
    });
    p.on("disconnected", () => emit({ type: "error", reason: "PeerJS disconnesso; riprova." }));
    p.on("error", (err) => {
      if (state.host && (err.type === "unavailable-id" || err.type === "peer-unavailable") && state.attempts < 5) {
        state.attempts += 1;
        const next = code();
        state.room = next;
        try { p.destroy(); } catch (_) {}
        createPeer(`ct-${next}`);
        return;
      }
      emit({ type: "error", reason: err.message || err.type || "Errore PeerJS" });
    });
    state.peer = p;
  }

  async function beginHost(name, mode, difficulty) {
    await ensureLibrary();
    state.host = true;
    state.room = code();
    state.pending = { name, mode, difficulty: Number(difficulty), guestName: "" };
    state.attempts = 0;
    createPeer(`ct-${state.room}`);
  }

  async function beginJoin(room, name) {
    await ensureLibrary();
    state.host = false;
    state.room = String(room).replace(/\D/g, "").slice(-6);
    state.hostId = `ct-${state.room}`;
    state.pending = { name, mode: "pvp", difficulty: 0, guestName: "" };
    const p = new Peer(undefined, { debug: 1 });
    state.peer = p;
    p.on("open", (id) => {
      state.ready = true;
      state.ownId = id;
      const conn = p.connect(state.hostId, { reliable: true, metadata: { name } });
      attach(conn);
      conn.on("open", () => emit({ type: "joined", code: state.room, playerId: id, hostId: state.hostId, mode: "pvp", difficulty: 0 }));
    });
    p.on("connection", (conn) => attach(conn));
    p.on("error", (err) => emit({
      type: "error",
      reason: err.type === "peer-unavailable" ? "Codice stanza non trovato. Controlla l'host e il codice." : (err.message || err.type || "Errore PeerJS")
    }));
  }

  window.crazyP2P = {
    create(_unused, name, mode, difficulty) {
      beginHost(name, mode, difficulty).catch((e) => emit({ type: "error", reason: e.message || "PeerJS non disponibile" }));
    },
    join(_unused, room, name) {
      beginJoin(room, name).catch((e) => emit({ type: "error", reason: e.message || "PeerJS non disponibile" }));
    },
    poll() { return JSON.stringify(state.inbox.splice(0)); },
    sendTo(id, text) { state.connections.get(id)?.open && state.connections.get(id).send(text); },
    broadcast(text) {
      for (const conn of state.connections.values()) if (conn.open) conn.send(text);
    },
    close() {
      for (const c of state.connections.values()) c.close();
      try { state.peer?.destroy(); } catch (_) {}
      state.connections.clear();
      state.peer = null; state.ready = false; state.host = false; state.room = ""; state.hostId = ""; state.inbox = [];
    },
    info() {
      return JSON.stringify({ ownId: state.ownId, hostId: state.hostId, host: state.host, room: state.room, peers: [...state.connections.keys()] });
    }
  };
})();
