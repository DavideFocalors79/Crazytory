(() => {
  const state = {
    ws: null, ownId: "", hostId: "", host: false, room: "", name: "",
    peers: new Map(), inbox: [], opened: new Set()
  };
  const iceServers = [{ urls: "stun:stun.l.google.com:19302" }];
  const emit = (value) => state.inbox.push(JSON.stringify(value));

  function sendSignal(to, data) {
    if (state.ws?.readyState === WebSocket.OPEN) {
      state.ws.send(JSON.stringify({ type: "signal", to, data }));
    }
  }

  function peer(id) {
    if (state.peers.has(id)) return state.peers.get(id);
    const pc = new RTCPeerConnection({ iceServers });
    const entry = { pc, dc: null };
    state.peers.set(id, entry);
    pc.onicecandidate = (e) => e.candidate && sendSignal(id, { kind: "ice", candidate: e.candidate });
    pc.onconnectionstatechange = () => emit({ type: "peer-state", peerId: id, state: pc.connectionState });
    pc.ondatachannel = (e) => attachChannel(id, e.channel, entry);
    return entry;
  }

  function attachChannel(id, dc, entry) {
    entry.dc = dc;
    dc.onopen = () => { state.opened.add(id); emit({ type: "peer-open", peerId: id }); };
    dc.onclose = () => { state.opened.delete(id); emit({ type: "peer-left", peerId: id }); };
    dc.onmessage = (e) => emit({ type: "p2p-message", from: id, data: e.data });
  }

  async function offer(id) {
    const entry = peer(id);
    attachChannel(id, entry.pc.createDataChannel("crazytory"), entry);
    await entry.pc.setLocalDescription(await entry.pc.createOffer());
    sendSignal(id, { kind: "offer", sdp: entry.pc.localDescription });
  }

  async function onSignal(msg) {
    const entry = peer(msg.from);
    const data = msg.data;
    if (data.kind === "offer") {
      await entry.pc.setRemoteDescription(data.sdp);
      await entry.pc.setLocalDescription(await entry.pc.createAnswer());
      sendSignal(msg.from, { kind: "answer", sdp: entry.pc.localDescription });
    } else if (data.kind === "answer") {
      await entry.pc.setRemoteDescription(data.sdp);
    } else if (data.kind === "ice") {
      try { await entry.pc.addIceCandidate(data.candidate); } catch (_) {}
    }
  }

  function connect(url, payload) {
    if (state.ws) state.ws.close();
    state.name = payload.name;
    state.ws = new WebSocket(url);
    state.ws.onopen = () => state.ws.send(JSON.stringify(payload));
    state.ws.onmessage = async (e) => {
      const msg = JSON.parse(e.data);
      if (msg.type === "hello") { state.ownId = msg.playerId; return; }
      if (msg.type === "room-created") {
        state.ownId = msg.playerId; state.hostId = msg.playerId; state.host = true; state.room = msg.code;
        emit(msg); return;
      }
      if (msg.type === "joined") {
        state.ownId = msg.playerId; state.hostId = msg.hostId; state.host = false; state.room = msg.code;
        emit(msg); return;
      }
      if (msg.type === "peer-joined") {
        emit(msg);
        if (state.host) await offer(msg.peerId);
        return;
      }
      if (msg.type === "signal") { await onSignal(msg); return; }
      emit(msg);
    };
    state.ws.onerror = () => emit({ type: "error", reason: "Impossibile raggiungere il signaling server" });
    state.ws.onclose = () => emit({ type: "transport-closed" });
  }

  window.crazyP2P = {
    create(url, name, mode, difficulty) {
      connect(url, { type: "create", name, mode, difficulty: Number(difficulty) });
    },
    join(url, code, name) {
      connect(url, { type: "join", code, name });
    },
    poll() {
      return JSON.stringify(state.inbox.splice(0));
    },
    sendTo(id, text) {
      const dc = state.peers.get(id)?.dc;
      if (dc?.readyState === "open") dc.send(text);
    },
    broadcast(text) {
      for (const id of state.opened) {
        const dc = state.peers.get(id)?.dc;
        if (dc?.readyState === "open") dc.send(text);
      }
    },
    close() {
      for (const p of state.peers.values()) p.pc.close();
      state.peers.clear(); state.opened.clear();
      state.ws?.close(); state.ws = null; state.inbox = [];
    },
    info() {
      return JSON.stringify({ ownId: state.ownId, hostId: state.hostId, host: state.host, room: state.room, peers: [...state.opened] });
    }
  };
})();
