CRAZYTORY - AUDIO

MUSICA
Metti la tua musica in:
  audio/music/background.ogg

Puoi usare anche:
  audio/music/background.mp3
  audio/music/background.wav

PUOI AGGIUNGERE PIU' BRANI
Tutti i file .ogg, .mp3 e .wav messi in audio/music compaiono automaticamente in:
  Impostazioni > Musica > Brano

IMPORTANTE SU GITHUB PAGES / SAFARI iOS
Nel Web Godot non può elencare in modo affidabile i file del PCK.
Dopo aver aggiunto un brano, aggiungi il suo nome esatto anche in:
  audio/music/playlist.txt

Esempio:
  bonus_theme.ogg

Poi riesporta il gioco. Sul PC l'elenco funziona anche senza il manifest,
ma su GitHub Pages il manifest serve perché il browser veda il brano.

Il nome mostrato viene preso dal nome del file; "_" e "-" diventano spazi.
Esempio:
  audio/music/coin_roll.ogg  -> "Coin Roll"

Il brano scelto resta salvato. Se lo rimuovi, il gioco seleziona il primo disponibile.

Formato consigliato: OGG Vorbis, stereo, 44.1 kHz o 48 kHz, almeno 32 secondi.
La musica va caricata da Godot una volta, poi viene ripetuta in loop.
Nel browser il primo play parte solo dopo il primo tocco/click (limite del browser).

EFFETTI INCLUSI
Gli effetti sono WAV mono 16-bit e sono già inclusi:
  audio/sfx/click.wav
  audio/sfx/wheel_spin.wav
  audio/sfx/wheel_land.wav
  audio/sfx/coin.wav
  audio/sfx/bonus.wav
  audio/sfx/pick.wav
  audio/sfx/buy.wav
  audio/sfx/win.wav
  audio/sfx/lose.wav
  audio/sfx/double.wav

Per sostituirli mantieni lo stesso nome e usa WAV (consigliato) oppure OGG.
Godot deve importare i file di nuovo dopo che li sostituisci.

Nota: usa solo musica ed effetti che puoi distribuire legalmente.
