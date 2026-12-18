# Spotpriser

En webbapp som visar day-ahead-spotpriser för SE1, SE2, SE3 och SE4 från Nord Pool.

- **Valuta:** SEK, EUR, NOK eller DKK (det är de valutor Nord Pools API ger ut). Visas per kWh (öre/cent) eller per MWh.
- **Diagram:** linje (trappsteg, eftersom varje pris gäller ett helt intervall) eller staplar.
- **Period:** dag, vecka (mån–sön), månad, eller ett intervall mellan två datum (högst ett år).
- **Upplösning:** automatisk, 15 minuter, timmedel eller dygnsmedel.
- **Sammanfattning:** pris just nu, medel, lägsta och högsta per elområde. Priserna finns också som tabell.
- **Bästa starttid:** med **Lägg till…** lägger du till maskiner, till exempel tvättmaskin, diskmaskin och torktumlare. Du anger hur lång tid ett program tar och, om du vill, förbrukningen i kWh. Appen räknar ut när snittpriset under hela körningen blir lägst bland kommande priser (idag och, efter kl. 13, imorgon). Varje maskin får en egen färg. Starttiden visas i ett kort och som en lodrät linje i maskinens färg i grafen, med namn och klockslag ovanför. Kort och linje visar alltid samma tid. Ligger starttiden utanför den dag eller period du tittar på, visar en pil i grafens kant åt vilket håll den ligger, till exempel "Tvättmaskin imorgon 02:15 ▶". Sidan kollar efter nya priser var femte minut, så starttiden flyttas av sig själv när morgondagens priser kommer. Om du bläddrar till en tidigare period visar linjen den billigaste starttiden under den perioden. Maskinerna sparas i webbläsaren, så en telefon och en dator har var sin lista.
- Anpassad för telefon. Fungerar även i webbläsaren på datorn. Klicka på eller dra över diagrammet för att se exakta värden.

## Köra appen från GitHub (github.io)

Nord Pool tillåter inte att en webbsida hämtar priser direkt. Därför finns en GitHub Action,
[.github/workflows/spotpriser.yml](.github/workflows/spotpriser.yml), som gör hämtningen åt appen:

- **Hämtar:** var 15:e minut kl. 11–14 svensk tid, då morgondagens priser publiceras, och dessutom ett par gånger per dygn. Den hämtar priserna för SE1–SE4 i SEK, EUR, NOK och DKK med [scripts/Hamta-Priser.ps1](scripts/Hamta-Priser.ps1).
- **Sparar:** priserna läggs som filer i mappen `data/` i repot, en fil per dag och valuta. Arkivet växer med tiden, så historiken blir längre än de cirka två månader som Nord Pool lämnar ut.
- **Publicerar:** appen läggs ut på GitHub Pages. Det sker bara när det har kommit nya priser, eller när du själv laddar upp en ny version.

Appen läser i första hand från `data/`. Kör du den lokala servern används samma filer, och servern hämtar det som saknas.

### Engångsinställning

1. Skapa ett konto på github.com om du inte har ett.
2. Skapa ett nytt repo som heter `spotpriser`. Det måste vara **Public** för att GitHub Pages ska ingå gratis.
3. Ladda upp innehållet i den här mappen, alltså `index.html`, `data/`, `scripts/`, `.github/` och övriga filer. Det enklaste sättet är GitHub Desktop. Ett annat är att dra mapparna till sidan "Add file → Upload files" i repot. Mappen `cache` behövs inte.
4. Gå till **Settings → Pages** och välj **Source: GitHub Actions**.
5. Gå till fliken **Actions**, välj **Spotpriser** och klicka **Run workflow**. Efter någon minut ligger appen på:

   `https://<ditt-användarnamn>.github.io/spotpriser/`

Om steget "Spara nya priser i repot" misslyckas med ett behörighetsfel: gå till
**Settings → Actions → General → Workflow permissions** och välj **Read and write permissions**.

Bra att veta:

- GitHub kan fördröja schemalagda körningar med 5–30 minuter.
- I ett publikt repo kan vem som helst se koden och prisfilerna. Det som sparas i webbläsaren, till exempel maskiner och inställningar, laddas aldrig upp.
- Läs Nord Pools villkor för hur deras data får återpubliceras innan du gör repot publikt.
- GitHub stänger av schemalagda körningar i repon som inte har haft någon aktivitet på 60 dagar. Prisfilerna som sparas varje dag räknas som aktivitet. Om körningarna ändå stannar kan du starta dem igen under fliken Actions.

## Starta lokalt

Dubbelklicka på `Starta-Spotpriser.cmd`. Webbläsaren öppnas på http://localhost:8080.
Stäng fönstret, eller tryck Ctrl+C, för att stoppa.

Eller från PowerShell i den här mappen:

```powershell
.\Spotpriser-server.ps1
```

## Varför en lokal server?

Nord Pools API tillåter inte anrop direkt från en webbsida (det saknar CORS-stöd).
`Spotpriser-server.ps1` är därför en liten server i Windows PowerShell som visar sidan
och hämtar priserna åt den. Den kräver ingen installation. Avslutade dagar sparas
i mappen `cache` så att de inte behöver hämtas igen.

## Använda appen på telefonen

Telefonen måste vara på samma nätverk som datorn. Kör en gång i PowerShell
**som administratör** (byt 8080 om du använder en annan port):

```powershell
netsh http add urlacl url=http://+:8080/ user=$env:USERDOMAIN\$env:USERNAME
```

```powershell
New-NetFirewallRule -DisplayName "Spotpriser 8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow -Profile Private
```

Starta sedan med `Starta-Spotpriser.cmd -Lan`, eller kör `.\Spotpriser-server.ps1 -Lan`.
Servern skriver ut adressen som du öppnar på telefonen, till exempel `http://192.168.1.23:8080/`.
På en jobbdator kan IT:s policy blockera detta. Fråga IT innan du öppnar porten.

## Begränsningar i Nord Pools öppna data

- Utan inloggning lämnar Nord Pool bara ut ungefär de senaste två månaderna. Äldre dagar markeras som saknade.
- Morgondagens priser publiceras normalt runt kl. 13.
- Priserna är exklusive moms, energiskatt, elhandlarens påslag och nätavgift.
