# Multiplayer P2P

Il gioco usa WebRTC per i dati della partita:

- lo stato passa direttamente tra dispositivi;
- l'host mantiene la lobby, i round PvP e il boss Co-op;
- il server WebSocket serve solo allo scambio SDP/ICE e al codice stanza.

GitHub Pages non può ospitare il signaling. Il server incluso in
`server/signaling/` può essere pubblicato su Render, Railway, Fly.io o su un VPS.

## Deploy rapido su Render

1. Carica il repository su GitHub.
2. Su Render scegli **New > Blueprint** e collega il repository.
3. Render legge `server/signaling/render.yaml`.
4. Al termine copia l'URL HTTPS del servizio e trasformalo in WSS, ad esempio
   `wss://crazytory-signaling.onrender.com`.
5. Incolla l'URL nel menu **Multiplayer > Signaling server**.

Il server gratuito può addormentarsi quando inattivo. La prima connessione può
impiegare alcuni secondi.

## Gioco locale

```bash
cd server/signaling
npm install
npm start
```

Per un client aperto sullo stesso PC usa:

```text
ws://localhost:8787
```

Per telefoni sulla stessa rete usa l'IP LAN del PC, per esempio
`ws://192.168.1.20:8787`.

## Modalità

### PvP

- Esattamente 2 giocatori.
- Ognuno sceglie una ruota sbloccata.
- I round normali si giocano normalmente.
- Nel boss, i 500 chip sostituiscono l'obiettivo: si gioca finché non terminano i
  chip e si confrontano i punti.
- Il perdente perde una vita. Tre vite perse terminano la partita.

### Co-op

- Da 2 a 4 giocatori.
- I round normali sono indipendenti.
- Prima del boss, tutti devono arrivare: solo allora il boss si apre.
- Il danno di tutti si somma e l'obiettivo boss è 10× l'obiettivo normale.

## Rete

Il progetto usa un server STUN pubblico. Alcune reti mobili/aziendali richiedono
un server TURN per attraversare NAT stretti. Se due telefoni restano su
“Connessione” è quello il caso: aggiungere un TURN è un'operazione infrastrutturale
separata dal codice del gioco.
