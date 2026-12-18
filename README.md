En webbapp som visar day-ahead-spotpriser för SE1, SE2, SE3 och SE4 från Nord Pool.

- **Valuta:** SEK, EUR, NOK eller DKK (det är de valutor Nord Pools API ger ut). Visas per kWh (öre/cent) eller per MWh.
- **Diagram:** linje (trappsteg, eftersom varje pris gäller ett helt intervall) eller staplar.
- **Period:** dag, vecka (mån–sön), månad, eller ett intervall mellan två datum (högst ett år).
- **Upplösning:** automatisk, 15 minuter, timmedel eller dygnsmedel.
- **Sammanfattning:** pris just nu, medel, lägsta och högsta per elområde. Priserna finns också som tabell.
- **Bästa starttid:** med **Lägg till…** lägger du till maskiner, till exempel tvättmaskin, diskmaskin och torktumlare. Du anger hur lång tid ett program tar och, om du vill, förbrukningen i kWh. Appen räknar ut när snittpriset under hela körningen blir lägst bland kommande priser (idag och, efter kl. 13, imorgon). Varje maskin får en egen färg. Starttiden visas i ett kort och som en lodrät linje i maskinens färg i grafen, med namn och klockslag ovanför. Kort och linje visar alltid samma tid. Ligger starttiden utanför den dag eller period du tittar på, visar en pil i grafens kant åt vilket håll den ligger, till exempel "Tvättmaskin imorgon 02:15 ▶". Sidan kollar efter nya priser var femte minut, så starttiden flyttas av sig själv när morgondagens priser kommer. Om du bläddrar till en tidigare period visar linjen den billigaste starttiden under den perioden. Maskinerna sparas i webbläsaren, så en telefon och en dator har var sin lista.
- Anpassad för telefon. Fungerar även i webbläsaren på datorn. Klicka på eller dra över diagrammet för att se exakta värden.
