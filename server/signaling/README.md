# Crazytory signaling server

Questo server WebSocket serve solo per:

1. creare e trovare una stanza tramite codice;
2. scambiare SDP/ICE durante la connessione WebRTC.

Dopo la connessione i dati di gioco passano direttamente peer-to-peer.

```bash
npm install
npm start
```

Porta predefinita: `8787`.

Health check:

```text
http://localhost:8787/health
```

In produzione usa HTTPS/WSS e, se possibile, un reverse proxy. Metti l'URL in
**Multiplayer → Server signaling**, per esempio:

```text
wss://tuo-dominio.example
```

Per i client su Internet, WebRTC può richiedere anche un server TURN.
