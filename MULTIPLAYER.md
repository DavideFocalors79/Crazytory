# Multiplayer P2P

Il multiplayer usa **PeerJS Cloud** solo per trovare l'host tramite un codice a
6 cifre. Dopo la connessione, stato e azioni passano direttamente sui WebRTC
DataChannel. Non serve avviare né pubblicare un server personale.

Il client carica la libreria pubblica PeerJS in automatico. Il primo avvio può
impiegare qualche secondo mentre la libreria e il peer cloud vengono inizializzati.

## Come si gioca

1. Un giocatore apre **Multiplayer** e preme **Crea stanza**.
2. Il gioco mostra un codice a 6 cifre.
3. Gli altri inseriscono il codice e premono **Entra**.
4. Ogni giocatore sceglie una ruota già sbloccata.
5. L'host sceglie modalità/difficoltà e avvia quando tutti sono pronti.

## Modalità

- **PvP**: 2 giocatori, boss finale con tutti i 500 chip e 3 vite.
- **Co-op**: 2–4 giocatori; tutti devono arrivare al boss e sommano il danno
  verso un obiettivo 10×.

## Limite di rete

PeerJS fornisce signaling e server STUN pubblici. Alcune reti mobile/NAT molto
restrittive possono comunque impedire la connessione diretta; in quel caso
servirebbe un TURN, ma non un signaling personale.

Il client carica la stessa libreria usata dall'altro progetto:

```text
https://unpkg.com/peerjs@1.5.2/dist/peerjs.min.js
```
