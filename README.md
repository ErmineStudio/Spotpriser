# Spotpriser

En webbapp som visar dagens och morgondagens elpriser (day-ahead-spotpriser) för SE1, SE2, SE3 och SE4 från Nord Pool. Den visar också när det är billigast att starta tvättmaskinen, diskmaskinen eller elbilsladdningen.

**Öppna appen:** https://erminestudio.github.io/Spotpriser/

Appen är anpassad för telefon men fungerar lika bra i webbläsaren på datorn. Den behöver ingen inloggning, och dina inställningar sparas bara i din egen webbläsare.

## Funktioner

### Priser och graf

- **Elområden:** visa SE1 (Luleå), SE2 (Sundsvall), SE3 (Stockholm) och SE4 (Malmö), var för sig eller tillsammans.
- **Period:** dag, vecka (mån–sön), månad eller ett intervall mellan två datum (högst ett år).
- **Standardvy:** dagens priser. När morgondagens priser har publicerats, normalt runt kl. 13–14, visar startvyn i stället idag 09:00 till midnatt imorgon. En öppen sida byter vy av sig själv inom fem minuter efter att priserna har kommit.
- **Diagram:** linje eller staplar. Klicka på eller dra över diagrammet för att se exakta värden.
- **Sammanfattning:** pris just nu, medel, lägsta och högsta per elområde. Alla priser finns också som tabell.
- **Moms:** vippan **Utan / Med** styr om alla priser i appen visas med eller utan 25 % moms. Nord Pools spotpris är utan moms.

### Inställningar

Knappen **Inställningar** öppnar en meny med:

- **Enhet:** öre/kWh eller kr/MWh. Appen visar alltid svenska kronor.
- **Upplösning:** automatisk, 15 minuter, timmedel eller dygnsmedel.

### Tillägg: vad elen kostar totalt

Knappen **Tillägg** öppnar en meny där du fyller i, utan moms:

- abonnemangsavgift (kr/år)
- elöverföringsavgift (öre/kWh)
- energiskatt (öre/kWh)

Till vänster ovanför grafen visas sedan totalpriset just nu för det första valda elområdet:

> Just nu i SE3: **156,7 öre/kWh** = spotpris 70,6 + energiskatt 54,9 + elöverföring 31,3, inkl. moms
> Abonnemang **250 kr/månad**

Abonnemanget visas per månad, alltså årsavgiften delad med 12. Momsvippan styr också tilläggen. Elhandlarens påslag ingår inte.

### Bästa starttid

Med **Lägg till…** lägger du till maskiner, till exempel tvättmaskin, diskmaskin, torktumlare, elbilsladdning eller varmvattenberedare. Du anger hur lång tid programmet tar och, om du vill, förbrukningen i kWh.

- Appen räknar ut när snittpriset under hela körningen blir lägst bland de kommande priserna, alltså idag och, efter att de har publicerats, imorgon.
- Starttiden visas i ett kort och som en lodrät linje i grafen. Varje maskin har en egen färg. Ligger starttiden utanför vyn visar en pil i grafens kant åt vilket håll den ligger.
- Kortet visar också snittpris, ungefärlig kostnad per körning och hur mycket du sparar jämfört med att starta nu.
- Starttiden flyttas av sig själv om ett billigare läge dyker upp, till exempel när morgondagens priser kommer. När starttiden har passerats låses den och kortet visar **Pågår**.
- När körningen är klar, alltså starttiden plus programtiden, tas maskinen bort automatiskt.
- **Pennan** på kortet ändrar namn, programtid och förbrukning. **Krysset** tar bort maskinen. Efter en borttagning kan du trycka **Ångra** en stund.

Maskiner och inställningar sparas i webbläsaren, så en telefon och en dator har var sin lista.

## Så fungerar det

Nord Pool tillåter inte att en webbsida hämtar priserna direkt, eftersom deras API saknar CORS-stöd. Därför hämtas priserna av en GitHub Action, [.github/workflows/spotpriser.yml](.github/workflows/spotpriser.yml):

- **Hämtar:** var 15:e minut kl. 11–14 svensk tid, då morgondagens priser publiceras, och dessutom ett par gånger per dygn. Den hämtar priserna för SE1–SE4 i SEK med [scripts/Hamta-Priser.ps1](scripts/Hamta-Priser.ps1).
- **Sparar:** priserna läggs som filer i mappen `data/`, en fil per dag, till exempel `data/2026-12-18-SEK.json`. Arkivet växer med tiden, så historiken blir längre än de cirka två månader som Nord Pool lämnar ut.
- **Publicerar:** appen läggs ut på GitHub Pages när det har kommit nya priser, eller när en ny version laddas upp.

### Sätta upp en egen kopia

1. Skapa ett repo på github.com. Det måste vara **Public** för att GitHub Pages ska ingå gratis.
2. Ladda upp `index.html`, `data/`, `scripts/`, `.github/` och övriga filer, till exempel med GitHub Desktop. Mappen `cache/` behövs inte.
3. Gå till **Settings → Pages** och välj **Source: GitHub Actions**.
4. Gå till fliken **Actions**, välj **Spotpriser** och klicka **Run workflow**. Efter någon minut ligger appen på `https://<användarnamn>.github.io/<repo>/`.

Om steget "Spara nya priser i repot" misslyckas med ett behörighetsfel: gå till **Settings → Actions → General → Workflow permissions** och välj **Read and write permissions**.

Bra att veta:

- GitHub kan fördröja schemalagda körningar med 5–30 minuter.
- I ett publikt repo kan vem som helst se koden och prisfilerna. Det som sparas i webbläsaren, till exempel maskiner, avgifter och inställningar, laddas aldrig upp.
- Läs Nord Pools villkor för hur deras data får återpubliceras.
- GitHub stänger av schemalagda körningar i repon som inte har haft någon aktivitet på 60 dagar. Prisfilerna som sparas varje dag räknas som aktivitet. Om körningarna ändå stannar kan du starta dem igen under fliken Actions.

## Köra lokalt på en Windows-dator

Dubbelklicka på `Starta-Spotpriser.cmd`. Webbläsaren öppnas då på http://localhost:8080. Stäng fönstret eller tryck Ctrl+C för att stoppa. Du kan också köra servern från PowerShell i mappen:

```powershell
.\Spotpriser-server.ps1
```

`Spotpriser-server.ps1` är en liten server i Windows PowerShell som inte kräver någon installation. Den visar sidan, läser prisfilerna i `data/` och hämtar det som saknas direkt från Nord Pool. Avslutade dagar sparas i mappen `cache/`.

### Från telefonen på samma nätverk

Kör en gång i PowerShell **som administratör**. Byt 8080 om du använder en annan port.

```powershell
netsh http add urlacl url=http://+:8080/ user=$env:USERDOMAIN\$env:USERNAME
```

```powershell
New-NetFirewallRule -DisplayName "Spotpriser 8080" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow -Profile Private
```

Starta sedan med `Starta-Spotpriser.cmd -Lan`. Servern skriver ut adressen som du öppnar på telefonen, till exempel `http://192.168.1.23:8080/`. På en jobbdator kan IT:s policy blockera detta, så fråga IT innan du öppnar porten.

## Begränsningar

- Utan inloggning lämnar Nord Pool bara ut ungefär de senaste två månaderna. Äldre dagar finns bara om appen sparade dem när de var nya.
- Morgondagens priser publiceras normalt runt kl. 13.
- Spotpriset är utan moms, energiskatt, nätavgift och elhandlarens påslag. Moms, energiskatt och nätavgift kan läggas till via momsvippan och **Tillägg**.

## Licens

**Koden** (`index.html`, skripten i `scripts/`, `Spotpriser-server.ps1`, `Starta-Spotpriser.cmd` och workflow-filen i `.github/`) får användas fritt enligt [MIT-licensen](LICENSE). Du får använda, ändra och dela den, privat och kommersiellt, så länge licenstexten och copyright-raden följer med. Koden levereras som den är, utan garantier.

**Prisdatan** omfattas inte av licensen. Det gäller filerna i `data/` och de priser appen visar. Priserna kommer från Nord Pool och tillhör Nord Pool. De lyder under Nord Pools villkor, så läs dem innan du använder eller sprider datan vidare.

Spotpriser är ett fritidsprojekt och har ingen koppling till Nord Pool.
