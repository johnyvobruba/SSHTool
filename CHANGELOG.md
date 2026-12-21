# SSHTool – historie změn

Nejnovější změny jsou na konci souboru. Sekce `## x.y.z` se automaticky použije jako poznámky k vydání na GitHubu.


Nativní macOS SSH klient: uložené session ve skupinách, hesla v Apple Keychain, zvýrazňování výstupu podle pravidel (jako Tabby highlight).

## Sestavení

Potřebuješ macOS 13+ a Xcode (nebo Command Line Tools: `xcode-select --install`).

    ./build-app.sh            # → build/SSHTool.app
    ./build-app.sh --install  # → /Applications/SSHTool.app

Máš-li vývojářský certifikát (zjistíš přes `security find-identity -p codesigning -v`):

    SIGN_IDENTITY="Apple Development: …" ./build-app.sh --install

S ad-hoc podpisem se po každém novém buildu Keychain jednou zeptá na povolení
přístupu k uloženým heslům – zvol „Vždy povolit“. S certifikátem se to neděje.

## Data

- `~/Library/Application Support/SSHTool/sessions.json` – session
- `~/Library/Application Support/SSHTool/rules.json` – pravidla zvýraznění (pořadí = priorita)
- Hesla: Keychain Access → hledej „SSHTool“

## Ovládání (od verze 0.2)

- Jedno okno: vlevo session (hledání, skupiny), vpravo záložky s terminály.
- Dvojklik na session / Enter = nová záložka. `⌘T` rychlé připojení (hledání), `+` v liště záložek = výběr podle skupin.
- `⌘W` zavřít záložku, `⌘R` znovu připojit, `⇧⌘D` duplikovat, `⌘1–9` přepnout, `⌃Tab` / `⌃⇧Tab` další/předchozí, `⇧⌘←/→` přesun záložky.
- `⌘,` editor pravidel zvýraznění: zapnuto, `(.*)` regex, `Aa` velikost písmen, barva písma/pozadí, tučně, pořadí tažením, import/export JSON, „Výchozí (Tabby)“.

## Import session z Tabby

`import/tabby-sessions.json` obsahuje session převedené z Tabby `config.yaml` (bez hesel).
V aplikaci: tlačítko Import v seznamu session (nebo menu File → Importovat session…).
Session se stejným id se při opakovaném importu přeskočí.

## Technické poznámky

- SwiftTerm je zamčený na 1.99.0. V této verzi `LocalProcessTerminalView` posílá výstup procesu interním
  adaptérem, takže zvýraznění je řešeno vlastním `SSHTerminalView` (TerminalView + LocalProcess).
- Kód nepoužívá `@State`/`@Binding`: v SDK z Command Line Tools jsou to makra bez pluginu (SwiftUIMacros).

## Lokální terminál a SFTP (0.3)

- `⇧⌘N` (nebo `+` → Lokální terminál): tvůj login shell v domovské složce – pro scp, rsync, ping…
- SFTP: pravé tlačítko na session → Otevřít SFTP, `+` → SFTP → skupina → session, `⇧⌘S` = SFTP k aktivní záložce,
  v ⌘T tlačítko „SFTP“. Používá `/usr/bin/sftp` se stejným uživatelem, portem, klíčem a jump hostem jako SSH.
- Přetažení souboru z Finderu do terminálu vloží escapovanou cestu (např. `put <cesta>` v SFTP nebo `scp <cesta> …`).
- Check Point Gaia: SFTP/SCP funguje jen pro uživatele se shellem /bin/bash (clish: `set user <jméno> shell /bin/bash`).

## Barevné záložky a web (0.4)

- Záložka má podklad v barvě session (aktivní plná barva + linka, neaktivní tlumená), písmo bílé/černé podle jasu.
- Pravé tlačítko na session nebo záložce → „Otevřít web (https://<host>)“ – otevře v Safari novou záložku. `⇧⌘O` pro aktivní záložku.
- `⌃⌘S` nebo ikona vlevo v liště záložek skryje/zobrazí seznam session (víc místa pro terminál). `⌃⌘F` celá obrazovka.

## Schránka a logy (0.5)

- Označení textu myší ho rovnou zkopíruje, pravé tlačítko vloží ze schránky (vypnutelné v ⌘, → Terminál a logy).
- Logování: ⌘, → Terminál a logy → složka, automatické logování všech záložek, čistý text. Ručně: pravé tlačítko na záložce
  nebo `⇧⌘L`. Soubory `RRRR-MM-DD_HH-MM-SS_<session>.log` s právy 600, složka 700.
- Historie terminálu (scrollback): výchozí 20 000 řádků, nastavitelné v ⌘, → Terminál a logy (1 000 – 100 000).
- Velikost písma: `⌘+` / `⌘−` / `⌘0`, nebo podrž `⌥⌘` a posuň dvěma prsty po trackpadu (nahoru větší, dolů menší). Platí pro všechny záložky a pamatuje se.

## Ochrana uložených hesel (0.7)

- U session s heslem z Keychainu lze zapnout „Před použitím hesla vyžadovat Touch ID / heslo Macu“ (nové session: zapnuto).
- Příznak je uložen v položce Keychainu (ne v sessions.json), takže ho nejde obejít úpravou souboru. Vypnutí vyžaduje ověření.
- Starší uložená hesla ochranu nemají – v editoru session ji zapni a ulož.

## SSH klíče a zkratky (0.8)

- Přihlášení „Klíč“: výběr z ~/.ssh (soubory s .pub) nebo libovolného souboru, passphrase do Klíčenky macOS
  (`UseKeychain`), tlačítko pro zkopírování veřejného klíče.
- Přihlášení „SSH agent“: systémový, **Bitwarden** (socket se najde automaticky) nebo vlastní socket; kontrola, že socket
  existuje, a „Zkopírovat veřejné klíče z agenta“ (`ssh-add -L`).
- `⌘L` / `⌘K` vyčistí obrazovku i historii, `⌘R` = Ctrl+R (hledání v historii příkazů), znovu připojit je nově `⇧⌘R`.

## Sériová konzole (0.9)

- USB konzolové kabely (FTDI, Prolific, CP210x, CH340, Cisco USB console…) se automaticky objeví v levém panelu
  v sekci „Sériové porty“; po zastrčení kabelu aplikace nabídne „Připojit“.
- Dvojklik = připojit (výchozí 9600 baud, 8N1, bez řízení toku), pravé tlačítko = jiná rychlost (pamatuje se pro port).
  Také `+` → Sériová konzole.
- Konzole je běžná záložka (zvýraznění, logování, historie). `⌥⌘B` pošle Break. Odpojení kabelu záložku ukončí.
- Port obsluhuje aplikace sama (žádný screen/minicom); port se otevírá výhradně (TIOCEXCL).

## Rozdělené zobrazení (0.10)

- `⇧⌘D` vedle sebe, `⌘D` pod sebou (jako v Tabby). Zobrazí aktivní a sousední záložku; když je záložka jen jedna,
  otevře se druhé spojení na stejnou session. Pravé tlačítko na záložce → „Zobrazit vedle / pod aktivní záložkou“.
- Panely jdou zvětšovat tažením dělicí čáry. Fokus: klik do panelu nebo `⌥⌘←/→`; příkazy (⌘L, ⇧⌘L, ⌘W…) míří na aktivní panel.
- Klik na jinou záložku v liště ji zobrazí v aktivním panelu. `⌥⌘U` zruší rozdělení, ikona v liště nabízí i prohození panelů.

## Nový vzhled (0.11)

- Grafitový (šedý) vzhled: karty záložek se stavovou tečkou (zelená připojeno, žlutá připojování, červená odpojeno),
  druhý řádek s hostem, podtržení aktivní záložky v barvě session.
- Levý panel: vyhledávání, **Oblíbené** (hvězdička u serveru), skupiny se sbalují/rozbalují klikem na záhlaví
  (stav se pamatuje), počet serverů ve skupině, stav spojení u každého serveru.
- Po odpojení karta „spojení bylo ukončeno“ s důvodem, **Znovu připojit (⌘R)**, Ponechat výstup, Nový terminál.
- Stavový řádek: stav, protokol, host, délka relace, kódování, velikost terminálu, ⌘K příkazová paleta, nastavení.
- `⌘K` = příkazová paleta (hledání serveru), `⌘R` = Ctrl+R, u odpojené záložky znovu připojí.

## Paleta Slate a nové funkce (0.12)

- Barvy: pozadí #14161B, levý panel #1C1F26, lišta #20232B, aktivní záložka #303540, text #E2E5EA / #8D95A3,
  OK #4CC38A, varování #E5A44B, chyba #E06C75, akcent #7799E8. Tečka na záložce = barva session.
- Rozdělení až na 4 panely (2 vedle/pod sebou, 3 = velký + dva, 4 = mřížka 2×2): `⇧⌘D` / `⌘D` přidá panel.
- `⌘K` příkazová paleta (servery + akce), `⇧⌘K` rychlé připojení `user@host:port` (volitelně uložit).
- `⌘F` hledání ve výstupu terminálu, `⌘G` / `⇧⌘G` další / předchozí výskyt.
- `⇧⌘I` broadcast vstupu do více relací (při rozdělení do viditelných panelů, jinak do všech SSH záložek) –
  vyžaduje potvrzení se seznamem relací, zapnutý stav je červeně v liště, rámečcích panelů a stavovém řádku.
- Bez titulkové lišty okna: okno se táhne za prázdné místo v liště záložek nebo nad vyhledáváním (dvojklik = zvětšit),
  „+“ vedle vyhledávání = nový server (podržením rychlé připojení / import).

## Doladění dle zadání v2 (0.13)

- Paleta: sidebar #1E2028, terminál #14161B, lišta #20232B, aktivní záložka #2C303C, neaktivní #242731,
  hover #292E39, vybraná položka #343C4D, akcent #648CFF, čáry #343843. Stavy: připojeno #42C78A,
  připojování #E5B45A, bez relace/odpojeno #747985, chyba spojení #E66B70 (stav relace, ne dostupnost serveru).
- Levý panel: název bez IP (IP zvlášť menším šedým písmem), režim Kompaktní / Pohodlný (⌘, → Terminál a logy),
  aktivní server = server fokusované záložky (podbarvení + modrá linka 3 px), zvýraznění shody při hledání,
  tooltip s celým názvem, oblíbené jsou jen odkazy na stejné záznamy. Šířka 220–420 px (výchozí 290).
- Záložky 38 px (lišta 54 px), mezera 5 px, tečka = barva prostředí, druhý řádek = stav + host, tooltip,
  přetahování záložek myší, menu „všechny relace“, štítek PROD (v editoru serveru).
- Terminál: vnitřní okraj 14 × 10 px (SwiftTerm počítá sloupce/řádky i PTY z plochy bez okraje),
  volba písma (SF Mono / JetBrains / Geist / Berkeley, pokud jsou nainstalované), řádkování, vypínatelné zvýrazňování.
- Odpojení: tenká lišta dole „SSH spojení ukončeno · důvod · Znovu připojit ⌘R“, výstup zůstává.
- Stavový řádek 28 px: stav · SKUPINA / server · PROD · IP · délka relace · latence (ICMP ping á 10 s, vypínatelné)
  · UTF-8 · sloupce×řádky · ⌘K · nastavení.

## Barevné profily (0.14)

- ⌘, → Vzhled: Midnight Graphite (výchozí), Tokyo Night, Nord Frost, Catppuccin Mocha, Emerald Terminal, Arctic Light –
  každý mění celé UI i terminál (popředí, pozadí, kurzor, výběr, 8 + 8 ANSI barev). Náhled s ukázkou výstupu.
- Samostatný profil terminálu (vypni „Terminál podle profilu aplikace“), režim Tmavý / Světlý / Podle macOS.
- Rychlé přepnutí: menu „…“ → Barevný profil, nebo ⌘K → „profil“. Změna se projeví hned, relace i historie zůstanou.
- Stavové barvy mají ve všech profilech stejný význam (zelená/žlutá/šedá/červená), mění se jen odstín.

## 0.15.0

- Editor serveru v barvách aktivního profilu; skupinu lze vybrat ze stávajících (menu vedle pole), prostředí Production / Test / Development.
- Levý panel: jediné zvýraznění (aktivní server), IP vždy celá, název se zkracuje „…“, tooltip s detaily; záhlaví skupin s odznakem počtu, hover, sbalit/rozbalit vše.
- Kontextové menu serveru: Připojit / Přejít, Připojit v rozděleném panelu, Upravit, Duplikovat, Kopírovat IP, Kopírovat SSH příkaz, Oblíbené, Přesunout do skupiny, Smazat (s potvrzením).
- Záložky: identita = svislý barevný pruh (barva serveru), stav SSH = kulatá tečka (zelená/žlutá/šedá/červená), štítek PROD/TEST/DEV.
- Odpojení: kompaktní oznámení vpravo nahoře, samo zmizí po 6 s; stav zůstává ve stavovém řádku, klik na stav = znovu připojit (⌘R zůstává).
- Stavový řádek: latence jen při spojení, celé ms; po odpojení „Poslední relace: …“.
- ⇧⌘] / ⇧⌘[ další/předchozí záložka; dvojklik do prázdné lišty záložek = nová záložka (paleta).
- Export serverů bez hesel a klíčů.

## 0.16.0

- Nastavení s postranní navigací: Obecné, Vzhled, Terminál, Zvýrazňování, Logování, Klávesové zkratky. Fixní záhlaví, scrollovatelný obsah, minimum 900 × 650. Jednotné komponenty (vstupy a tlačítka 32 pt, řádek 44 pt, karty 10 pt).
- Vzhled: klikací karty profilů (88 pt, ✓ Aktivní, rámeček), náhled 280 × 76, samostatně profil terminálu a automatický vzhled.
- Terminál: živý náhled písma, řádkování 1,0–1,5× (výchozí 1,15×), scrollback 5k–100k + vlastní hodnota.
- Logování: samostatná sekce, formát (čistý text / ANSI), rotace po N MB (_part2…, nic se nemaže).
- Zvýrazňování: kompaktní řádky, detail po kliknutí, vyhledávání a filtry, skupiny pravidel (vypínatelné), test výrazu na vlastním textu, chyby regexu u pravidla, detekce konfliktů priorit, přetažení pořadí, náhled se všemi pravidly. Pojistka výkonu: 8 ms na pravidlo, 25 ms na blok, bloky > 64 kB se nezvýrazňují, pomalé pravidlo se po 3 překročeních pozastaví.
- Editor serveru: 620 pt, sekce Základní / Připojení / Autentizace / Pokročilé, výběr skupiny s hledáním a novou skupinou, prostředí Production/Staging/Development/Test, paleta barev, interaktivní přihlášení, KeepAlive, Timeout, politika host key (bez „no“), validace a varování k argumentům, test připojení (DNS, SSH banner, known_hosts, autentizace v BatchMode – nemění known_hosts).

## 0.16.1 – vzor JSON se servery pro kolegy

Menu „+“ v levém panelu (a menu Soubor / „…“) → **Uložit vzor JSON pro kolegy…**. Stejný vzor je v `examples/sshtool-servers-template.json`.
Uprav hodnoty a nahraj přes **Importovat servery (JSON)…**.

| Pole | Povinné | Hodnoty / výchozí |
|---|---|---|
| name, host | ano | název; IP nebo hostname |
| port | ne | 22 |
| user, group | ne | "" / "Default" |
| colorHex | ne | "#RRGGBB" |
| environment | ne | prod, stage, test, dev, "" |
| auth | ne | agent (výchozí), key, password, interactive |
| identityFile, useKeychain | ne | jen pro auth = key |
| agentSocket | ne | "" systémový, "bitwarden", nebo cesta k socketu |
| requireUserAuth | ne | Touch ID před použitím hesla (auth = password) |
| jumpHost | ne | user@bastion |
| keepAlive, connectTimeout | ne | sekundy, 0 = výchozí |
| hostKeyPolicy | ne | "", ask, yes, accept-new („no“ se při importu zahodí) |
| extraArgs, favorite | ne | další argumenty ssh; true/false |

Klíče začínající `_` (např. `_poznamka`) se ignorují. Hesla se do souboru nepíší – zadávají se po importu v editoru (Klíčenka macOS).
Duplicity (stejný název + skupina + host + port) se při importu přeskočí, takže vzor lze nahrát opakovaně.

## 0.16.2

- Nastavení → **Import serverů**: import/export, vzor JSON přímo zobrazený v aplikaci (kopírovat / uložit jako soubor) a tabulka všech polí.
- Nastavení → **O aplikaci** a menu SSHTool → O aplikaci: „Vytvořil Jan Vobruba · Claude · Vibecoding“ (také v Info.plist jako NSHumanReadableCopyright).

---
Vytvořil Jan Vobruba · Claude · Vibecoding

## 0.17.0 – výkon a opravy

- Výkon: čtení z PTY, log a zvýrazňování běží pro každou relaci na vlastní frontě mimo hlavní vlákno; do terminálu se data předávají dávkově. Víc relací s velkým výstupem už neblokuje UI.
- Latence: překreslí se jen při změně hodnoty.
- Rozdělené zobrazení: po přepnutí vedle sebe ↔ pod sebou (i prohození panelů) je text v terminálu hned vidět – terminál si bere vždy nový panel, fokus se nastavuje jen když je potřeba.
- Klávesnice: ⌥ píše znaky macOS (⌥2 = @, ⌥3 = # …). Option jako Meta (Esc+) lze zapnout v Nastavení → Terminál → Klávesnice.

### Jak spustit
`./build-app.sh` → `open build/SSHTool.app` (ne přímo `build/SSHTool.app` – .app je složka). Instalace do Aplikací: `./build-app.sh --install`.

## 0.18.0

- Levý panel: server v Oblíbených se zvýrazní jen jednou (ne zároveň ve skupině). Skupiny mají barvu (automatickou podle názvu, nebo ruční) a jdou přejmenovat – pravým tlačítkem na záhlaví skupiny.
- Záložky: více relací stejného serveru se čísluje (`fw1-praha · 1`, `· 2`); záložku lze přejmenovat (platí jen pro relaci).
- Rozdělené zobrazení: hlavička panelu 24 pt `● název · IP … ⋯`, aktivní panel = akcentová linka + štítek AKTIVNÍ, neaktivní bez rámečku a jemně utlumený; menu ⋯: samostatná záložka, rozdělit vedle/pod, přejmenovat, znovu připojit, zavřít.
- Režim soustředění (⌥⌘F): skryje levý panel i záložky, stavový řádek volitelně.
- Arctic Light: vyšší kontrast sekundárních textů, ikon, čar a počtů.
- Editor serveru: pevná velikost 660 × 640, fixní spodní lišta, skupina + prostředí na jednom řádku, host + port na jednom řádku, barva „Podle skupiny“ (výchozí) / paleta / bez barvy / vlastní. Test připojení v 5 krocích: DNS/IP, TCP port, SSH handshake, klíč serveru, autentizace – s konkrétní příčinou chyby.
- Nastavení: šířka obsahu max. 760 pt, okno 1040 × 720 (min. 850), typografie 22/13/15/13/11,5 pt, kratší popisky (detail v tooltipu), titulek „Nastavení“, aplikace v češtině (CFBundleDevelopmentRegion cs).
- Vzhled: karta profilu 60 % info / 40 % náhled, výška 96 pt, po najetí „Náhled rozhraní“ (levý panel, záložky, terminál, stavový řádek).
- Terminál: řádkování Compact 1,05 / Normal 1,15 / Comfortable 1,25 + slider (dvojklik na hodnotu = výchozí), náhled písma s tučným textem, ANSI barvami, speciálními znaky a blokovým kurzorem.
- Zvýrazňování: tooltipy štítků, „Bez testovacího textu“, pole „Otestovat výraz“, u testu výpis „použito pravidlo #n“.
- Snippety (nová sekce nastavení + tlačítko v liště záložek): vložení bez spuštění, nebo „Vložit a spustit“ s potvrzením u produkce / broadcastu; výchozí sada Check Point.

## 0.19.0

- Přesun serveru do jiné skupiny přetažením (na záhlaví skupiny nebo na server v ní); cílová skupina se zvýrazní a rozbalí.
- Snippety jsou ve výchozím stavu prázdné. Nastavení → Snippety → **Šablony podle technologie**: Check Point Gaia, Check Point Maestro (MHO), Palo Alto Networks, Cisco FTD (Firepower), Cisco ASA 9.x, Cisco IOS 15.x, F5 BIG-IP, Fortinet FortiGate, Juniper Junos, Linux – pro všechny servery nebo jen pro vybranou skupinu. Šablony obsahují jen diagnostické (čtecí) příkazy. V liště záložek jsou snippety řazené podle šablon.

## 0.20.0 – průvodce zachytáváním paketů (⌥⌘P)

Tlačítko s průběhem signálu v liště záložek, menu Terminál nebo „…“. Nástroje:

- **tcpdump** – rozhraní (prázdné = any), zdroj / cíl (IP, síť s maskou, hostname), oba směry, protokol, port nebo rozsah (`portrange`), počet paketů, snaplen, `-nn`, `-v`, zápis do pcap.
- **fw monitor -F** (R80.20+, funguje i se SecureXL) – zdroj, cíl, jeden port, protokol, oba směry (generuje potřebné `-F` filtry včetně odpovědí), VSID, `-ci/-co`, `-o`.
- **fw monitor -e** (INSPECT) – totéž včetně rozsahu portů.

Příkaz se sestavuje živě, vstupy se validují (do shellu jdou jen povolené znaky). „Vložit do terminálu“ příkaz jen vloží (Enter zmáčkneš sám), „Vložit a spustit“ se u produkce / broadcastu ptá. Parametry zůstávají mezi otevřeními.

Příklad: `tcpdump -nn -i eth1 -c 1000 -s 0 -w /var/log/capture.pcap '((src net 10.0.0.0/24 and dst host 192.0.2.10) or (src host 192.0.2.10 and dst net 10.0.0.0/24)) and tcp and portrange 8000-8100'`

## 0.21.0 – monitor serveru ve stavovém řádku

`CPU ▬ 23 % · RAM ▬ 5.1 GB volno · Disk ▬ 87 % /var/log · load 0.52` – barevně (oranžová / červená nad prahy), detail v tooltipu, aktualizace každých 5 s.

- Zapnutí: klik na „Monitor“ ve stavovém řádku, nebo automaticky (Nastavení → Obecné → Monitor serveru automaticky; výchozí vypnuto). Vypnutí: pravým tlačítkem na monitor.
- Jak: hlavní ssh běží jako ControlMaster s vlastním socketem pro každou záložku (`~/Library/Caches/SSHTool/cm-*`, práva 700). Monitor otevře přes stejné přihlášené spojení jeden další kanál – žádné nové přihlášení ani TCP spojení, funguje i s heslem / Touch ID. Ve vzdáleném shellu běží smyčka, která čte `/proc/stat`, `/proc/meminfo`, `/proc/loadavg` a `df -Pk` (nic nemění).
- Disk ukazuje `/` a nejzaplněnější souborový systém (typicky `/var/log` na Gaia).
- Podpora: Linux / Check Point Gaia s uživatelem se shellem bash/sh. U clish, Cisco, PAN-OS apod. se zobrazí „Monitor –“ s důvodem v tooltipu.

## 0.21.1

- Přesun serveru mezi skupinami přímo v levém panelu: chyť server a pusť ho na záhlaví jiné skupiny nebo na server v ní (drag & drop přes NSItemProvider – funguje uvnitř seznamu).
- tcpdump: přepínače `-l` `-p` `-e` `-nn` a podrobnost `-v/-vv/-vvv` lze zapínat; výchozí `tcpdump -lpenni <rozhraní>`.

## 0.21.2

- Průvodce zachytáváním: přepínač **Security Group – Check Point Maestro** → `g_tcpdump -lpenni …` (tcpdump na všech SGM), s upozorněním, že limit paketů i soubor platí pro každého člena zvlášť.

## 0.22.0 – Wireshark

V průvodci zachytáváním (⌥⌘P) sekce **Wireshark (lokálně v Macu)**:

- **Živě do Wiresharku** (tcpdump): na serveru `tcpdump -U -s 0 -nn -w - '<filtr> and not (host $SSH_CLIENT_IP and port $SSH_CLIENT_PORT)'`, stream jde přes stejné, už přihlášené SSH spojení (ControlMaster – bez nového přihlášení, funguje i s heslem) do lokálního `Wireshark -k -i -`. Vlastní SSH spojení se z odchytu vyřadí přesně (IP + port klienta). Ve stavovém řádku „● Wireshark live · velikost · Zastavit“; po dosažení počtu paketů / zastavení zůstane odchyt otevřený ve Wiresharku. Obdoba `ssh host tcpdump -U -s0 -w - 'not port 22' | wireshark -k -i -`.
- **Stáhnout soubor a otevřít**: stáhne soubor z `-w` / `fw monitor -o` přes stejné spojení do `~/Downloads/SSHTool-captures/` (práva 600) a otevře ve Wiresharku.
- Volitelně `sudo -n` pro uživatele bez root práv. Živě nelze s `g_tcpdump` (výstup ze všech SGM by poškodil pcap) – tam použij soubor.
- U PROD zařízení se před odchytem zobrazí potvrzení.
- Požadavek: Wireshark v /Applications, na serveru uživatel s bash/sh (expert).

## 0.23.0

- Projekt připravený pro GitHub: README, CHANGELOG, `.gitignore` (bez session, logů, odchytů a klíčů), GitHub Actions.
- Automatické vydání: při změně verze v `build-app.sh` na větvi `main` se aplikace sestaví na macOS runneru a publikuje jako GitHub Release (`SSHTool-x.y.z.zip`, `.sha256`, `.sig`).
- Aktualizace v aplikaci: kontrola při spuštění (max. 4× denně, vypnutelná) a menu SSHTool → Zkontrolovat aktualizace…; po potvrzení stáhne, ověří podpis Ed25519, nahradí aplikaci (stará verze do Koše) a restartuje.
- `./publish.sh`: kontroly před publikací (verze, CHANGELOG, citlivé soubory a tajné údaje, privátní IP, zkušební build), souhrn, commit a push.

## 0.24.0

- **Soubory serveru (SFTP prohlížeč)** – panel vpravo vedle terminálu (⇧⌘E, ikona složky v liště záložek, menu Terminál):
  - procházení souborového systému serveru (dvojklik do složky, ↑ o úroveň výš, domovská složka, zadání cesty, skryté soubory),
  - **↑ Nahrát**: výběr souborů / složek z Macu do aktuální složky serveru, nebo přetažení z Finderu do panelu (dotaz při přepsání),
  - **↓ Stáhnout**: vybrané soubory / složky do Macu (jeden soubor → dialog Uložit, více → výběr složky), dvojklik na soubor = stáhnout,
  - nová složka, přejmenování, smazání (s potvrzením), kopírování cesty a vložení cesty do terminálu,
  - seznam přenosů se stavem a „Zobrazit ve Finderu“.
- Běží přes stejné přihlášené SSH spojení (ControlMaster) – bez nového přihlášení, funguje i s heslem / Touch ID. U PROD serverů se zápisy potvrzují.

## 0.24.1

- **SFTP záložka = grafický prohlížeč souborů**: „Otevřít SFTP“ (⇧⌘S, menu serveru, +) teď otevře procházení serveru s tlačítky ↑ Nahrát / ↓ Stáhnout, přetažením z Finderu a kontextovým menu. Pod seznamem je malý terminál pro přihlášení (heslo / OTP / potvrzení klíče serveru); prohlížeč počká na přihlášení a pak otevře domovskou složku.
- Panel souborů u SSH záložky (⇧⌘E) zůstává.
- Oprava vzhledu horní lišty u verze stažené z GitHubu (příliš vysoká lišta, chybějící tlačítka okna): aplikace má zapnutý kompatibilní vzhled (UIDesignRequiresCompatibility), takže nové SDK nemění vzhled oken.

## 0.24.2

- Oprava horní části okna: zpět tlačítka okna (zavřít / minimalizovat / celá obrazovka) a bez velké mezery nad záložkami. Levý panel už nepoužívá systémový NavigationSplitView (v novém macOS SDK si vyhrazoval místo pro toolbar), ale vlastní rozložení; okno se nastavuje přímo přes AppKit.
- Šířka levého panelu jde měnit tažením za okraj (pamatuje se), dvojklik na okraj = výchozí šířka.

## 0.25.0

- **Stromová struktura složek** v levém panelu: složky ve složkách (např. `ANECT / Praha / DC1`), libovolná hloubka, počty serverů včetně podsložek.
- Pravým tlačítkem na složku: Nový server v této složce, Nová podsložka, Přejmenovat (přejmenuje celý podstrom), Přesunout do složky / do kořene, Barva (podsložky ji dědí), Smazat prázdnou složku.
- Přetažení: server na složku = přesun serveru; **složka na složku = přesun celé složky i s obsahem** (nelze do sebe sama ani do vlastní podsložky).
- Menu „+“ → Nová složka… (podsložky odděl lomítkem, např. `ANECT/Praha`); prázdné složky se pamatují.
- Editor serveru: výběr složky zobrazuje celé cesty, novou podsložku zadáš jako `A/B`.
- Kompatibilní s existujícími daty: dosavadní skupiny jsou složky nejvyšší úrovně.

## 0.25.1

- Aktualizace fungují i u aplikace sestavené ze ZIPu bez gitu: výchozí zdroj `johnyvobruba/SSHTool` a veřejný klíč podpisu jsou přímo v aplikaci.

## 0.26.0

- **RDP (Windows) přes FreeRDP**: v editoru serveru přepínač Protokol SSH / RDP. RDP relace se otevře ve vlastním okně FreeRDP (dvojklik na server, menu Připojit). Nastavení: doména, RD Gateway, rozlišení (dynamické / celá obrazovka / pevné), více monitorů, sdílená schránka, sdílení domovské složky (vypnuto, s varováním), politika certifikátu (zeptat se / TOFU – „ignorovat“ se nenabízí), další argumenty.
  - Heslo z Klíčenky (volitelně s Touch ID) se předává FreeRDP přes stdin (`/args-from:stdin`), nikdy v příkazovém řádku. Bez uloženého hesla se zeptá okno FreeRDP.
  - Běžící RDP relace má v levém panelu zelenou tečku, pravé tlačítko → Odpojit. U PROD serverů potvrzení.
  - Požadavek: `brew install freerdp` (FreeRDP 3, SDL klient – bez XQuartz). Cestu lze nastavit v Nastavení → Obecné.
- Sjednocené názvosloví: všude **složky** (místo „skupiny“) – sbalit / rozbalit všechny složky, přesunout do složky, barva složky, nová složka…

## 0.26.1

- **FreeRDP přibalený v aplikaci**: vydání z GitHubu obsahují klienta FreeRDP i jeho knihovny (`Contents/Helpers/FreeRDP`) – RDP funguje bez `brew install freerdp`. Pořadí hledání: vlastní cesta z nastavení → přibalený → Homebrew.
- Lokální sestavení FreeRDP přibalí automaticky, pokud je nainstalovaný `freerdp` a `dylibbundler` (`BUNDLE_FREERDP=0` vypne).
- THIRD-PARTY-NOTICES.md s licencemi přibalených komponent.

## 0.26.2

- RDP editor: nová sekce „Zabezpečení a kompatibilita“
  - Zabezpečení: Automaticky / NLA / TLS / RDP (`/sec:`), u TLS a RDP varování, že jde o přihlášení bez NLA.
  - Barevná hloubka: výchozí / 24 / 16 bit (`/bpp:`).
  - Přepínače Grafický kanál GFX (`-gfx`) a UDP multitransport (`-multitransport`).
  - Řeší okno RDP, které se otevře a hned zavře (TRANSPORT_FAILED) – bez ručních argumentů.
- RDP: automatická detekce kompatibilního režimu (výchozí zapnuto). Když se relace hned po otevření ukončí
  chybou spojení/aktivace (TRANSPORT_FAILED), SSHTool ji zkusí znovu bez GFX a UDP s 24 bity; když ani to nestačí,
  nabídne TLS místo NLA – **jen po potvrzení** (ochrana proti downgrade útoku). Funkční nastavení se uloží do serveru.
  Neopakuje se při chybném hesle, zamčeném účtu, nedostupném hostu ani zrušení. Tlačítko „Obnovit výchozí a detekovat znovu“.
- Popisky polí „Další argumenty“ už nejsou neproporcionálním písmem.
- Import serverů (JSON) zná nová pole `rdpSecurity`, `rdpBpp`, `rdpGfx`, `rdpUDP`, `rdpAutoDetect`.

## 0.26.3

- RDP: automatická detekce kompatibilního režimu (výchozí zapnuto). Když se relace hned po otevření ukončí
  chybou spojení/aktivace (TRANSPORT_FAILED), SSHTool ji zkusí znovu bez GFX a UDP s 24 bity; když ani to nestačí,
  nabídne TLS místo NLA – **jen po potvrzení** (ochrana proti downgrade útoku). Funkční nastavení se uloží do serveru.
- Neopakuje se při chybném hesle, zamčeném účtu, nedostupném hostu ani zrušení.
- Výslovně zvolené zabezpečení (NLA/TLS/RDP) se nikdy nemění.
- Editor RDP: přepínač „Automaticky najít kompatibilní režim“ a tlačítko „Obnovit výchozí a detekovat znovu“.
- Import serverů (JSON) zná pole `rdpAutoDetect`.

## 0.26.4

- RDP: výstup FreeRDP se ukládá do `~/Library/Logs/SSHTool/rdp-<název>.log` (každé připojení i kompatibilní pokusy, heslo se maskuje, soubor 0600).
  - V editoru přepínač „Podrobný log (diagnostika)“ (`/log-level:DEBUG`) a tlačítko „Zobrazit log“; chybová hláška má také „Zobrazit log“.
- RDP: relace v režimu „Dynamické“ startuje ve velikosti obrazovky Macu místo 1024 × 768.
- RDP: tlačítko ⏏ pro odpojení u běžící relace v levém panelu.
- RDP: nápověda klávesových zkratek FreeRDP (pravý ⇧ + Enter celá obrazovka, pravý ⇧ + D odpojit…) – při prvním RDP připojení a v editoru serveru.
- Import serverů (JSON) zná pole `rdpDebugLog`.

## 0.26.5

- **Oprava NLA:** přibalený FreeRDP neměl OpenSSL „legacy“ provider (MD4/RC4), takže chybělo NTLM
  a přihlášení přes NLA na počítače mimo doménu končilo pádem relace. Provider se nyní přibaluje
  (`ossl-modules` vedle přibalených knihoven) a předává přes `OPENSSL_MODULES`.
- Servery, kterým automatická detekce uložila TLS, lze vrátit na NLA tlačítkem „Obnovit výchozí a detekovat znovu“.
- Okno RDP relace má v Docku a v přepínači ⌘Tab ikonu a název „SSHTool RDP“ – FreeRDP je nově přibalený
  jako vnořená aplikace `Contents/Helpers/SSHTool-RDP.app` (knihovny v jejím `Contents/Frameworks`).

## 0.26.6

- RDP: zavření okna relace (nebo ⏏ Odpojit) už nehlásí chybu `ERRCONNECT_CONNECT_CANCELLED`.
- RDP: úspěšná relace se pozná podle přihlášení do Windows (Logon Info), ne podle délky běhu –
  automaticky nalezené kompatibilní nastavení se uloží hned po přihlášení, i když relaci zavřeš do 30 s.
- FreeRDP dostává `/log-filters:com.freerdp.client.common:INFO` (jen zpráva o přihlášení, log se tím téměř nezvětší).

## 0.26.7

- **Oprava „SSHTool Not Opened“ po aktualizaci:** updater odstraňoval karanténu macOS příkazem `xattr` a chybu ignoroval;
  u souborů jen pro čtení (přibalené knihovny FreeRDP) karanténa zůstala a Gatekeeper aplikaci zablokoval.
  - Karanténa se nyní odstraňuje přímo (removexattr) ze všech souborů, souborům jen pro čtení se doplní zápis pro vlastníka.
  - Před instalací kontrola, že karanténa nikde nezůstala, a `codesign --verify --deep --strict`; když neprojde, nová verze se neinstaluje
    a zobrazí se ruční postup.
  - Build: `chmod -R u+w` na celou aplikaci před podpisem.
- RDP: před spuštěním přibalené `SSHTool-RDP.app` se zkontroluje a odstraní karanténa; když to nejde, srozumitelná hláška s příkazy místo „Not Opened“.

## 0.26.8

- RDP: **sdílené složky** – v editoru serveru sekce „Sdílené složky“, kde lze vybrat libovolné složky Macu
  (`/drive:<název>,<cesta>`). Ve Windows se objeví jako `\\tsclient\<název>`. Neexistující složky se přeskočí,
  stejné názvy se rozliší příponou. Varování, že server může soubory číst i měnit.
- Editor RDP: RD Gateway a certifikát v samostatné sekci „Brána a certifikát“.
- RDP: **výběr složky ve Finderu při připojení** – pravé tlačítko na serveru → „Připojit se sdílenou složkou…“
  (jen pro tuto relaci, neukládá se), nebo přepínač „Při každém připojení vybrat složku ve Finderu“.
- RDP: **⌘C / ⌘V ve Windows** – levý ⌘ se posílá jako Ctrl (`/kbd:remap:0x15b=0x1d`), přepínač
  „Levý ⌘ jako Ctrl“ (výchozí zapnuto). Pravý ⌘ zůstává klávesou Windows.
- Import serverů (JSON) zná pole `rdpFolders`, `rdpAskFolder`, `rdpMacKeys`.

## 0.26.9

- RDP: **měřítko ve Windows** (`/scale-desktop`) – Automaticky / 100–200 % v editoru serveru.
  Automaticky: celá obrazovka na Retině 150 % (ostré a čitelné místo drobného), jinak beze změny.
  Ruční `/scale-desktop` v Dalších argumentech má přednost.
- Import serverů (JSON) zná pole `rdpScale`.

## 0.26.10

- RDP: **výběr monitoru pro celou obrazovku** – relace se otevře na zvoleném monitoru v jeho rozlišení
  (výchozí: monitor, kde je okno SSHTool). Název z macOS se při připojení převede na ID podle
  `sdl-freerdp /list:monitor` → `/monitors:<id>`.
- RDP: pravé tlačítko na serveru → „Připojit na monitoru ▸ / Přepojit na monitor ▸“ – běžící relaci odpojí
  a připojí na jiném monitoru (Windows relace i otevřené aplikace zůstanou).
- Automatické měřítko se řídí cílovým monitorem (Retina 150 %, běžný monitor 100 %).
- RDP: **automatické přepojení po přesunu na jiný monitor** (celá obrazovka) – SSHTool sleduje, na kterém monitoru
  je okno relace (CGWindowList, bez zvláštních oprávnění); když na jiném zůstane ≥ 2 s, relaci přepojí na celou
  obrazovku toho monitoru (rozlišení i měřítko). Přepínač v editoru, výchozí zapnuto.
- RDP: **změna měřítka za běhu** – pravé tlačítko na serveru → „Měřítko ve Windows ▸“; uloží se k serveru
  a běžící relace se přepojí (FreeRDP neumí měřítko změnit bez přepojení).
- Automatické přepojení se znovu neptá na potvrzení PROD (už bylo potvrzeno).
- Import serverů (JSON) zná pole `rdpMonitor`, `rdpAutoMonitor`.

## 0.26.11

- Editor RDP serveru přeuspořádaný podle Windows App: Přihlášení · Zobrazení · Klávesnice a schránka · Složky ·
  Brána a certifikát · **Pokročilé** (sbalené).
- Sekce „Pokročilé – zabezpečení, kompatibilita, diagnostika“ (zabezpečení, barevná hloubka, GFX, UDP,
  automatická detekce, další argumenty, podrobný log, cesta k FreeRDP) je ve výchozím stavu skrytá a rozbalí se
  šipkou. Když se nastavení liší od výchozího, nadpis ukazuje štítek „upraveno“.

## 0.27.0

- **Odeslat příkazy do relací** (Terminál → „Odeslat příkazy do relací…“, ⌥⌘I): jeden příkaz nebo sada příkazů
  do vybraných aktivních SSH / sériových relací.
  - Výběr cílů zaškrtnutím, rychlé volby Vše / Nic / Bez PROD / Jen složka; předvybrané jsou relace mimo PROD.
  - Příkazy jeden na řádek, vložení ze snippetů, vynechání prázdných řádků a komentářů `#`.
  - Řádky se posílají postupně s nastavitelnou prodlevou (výchozí 300 ms), lze zastavit; volitelně bez Enteru (jen vložit).
  - Vždy potvrzení se seznamem cílů a příkazů, PRODUKČNÍ zařízení zvýrazněna.
  - Auditní záznam každého odeslání: `~/Library/Logs/SSHTool/multisend.log` (0600).
- RDP: odstraněno **bliknutí obrazovky při spuštění relace** – FreeRDP (SDL) při startu krátce vytvářel a rušil
  černý Space (nativní celá obrazovka macOS). Spouští se nyní s `SDL_VIDEO_MAC_FULLSCREEN_SPACES=0`:
  celá obrazovka je okno přes celý monitor bez přepínání ploch, pravý ⇧ + Enter přepíná okamžitě.

## 0.27.1

- **Odeslat příkazy do relací** je nově **panel ve spodní části okna** (přes všechny relace) místo modálního okna –
  ⌥⌘I panel zobrazí / skryje, křížkem se zavře. Relace se dají používat dál, text a výběr cílů v panelu zůstávají.
  - Cíle v menu „Cíle: n z m“ (zaškrtávání, Vše / Nic / Bez PROD / Jen složka), štítek PROD při produkčním cíli.
  - ⌘↩ odešle, potvrzení se seznamem cílů a příkazů zůstává; průběh a Zastavit přímo v panelu.

## 0.27.2 – bezpečnostní opravy

- **Import serverů – SSH:** z importovaných profilů se odstraní další argumenty ssh, které spouštějí lokální příkazy,
  načítají kód nebo vypínají kontrolu klíče serveru (`ProxyCommand`, `LocalCommand`, `PermitLocalCommand`,
  `KnownHostsCommand`, `Match`, `Include`, `PKCS11Provider`, `SecurityKeyProvider`, `StrictHostKeyChecking`,
  `UserKnownHostsFile`, `-F`, `-I`, `-E`). Profily s hostem / uživatelem / jump hostem začínajícím „-“ se odmítnou.
  Hláška po importu vypíše, co bylo odstraněno.
- **Import serverů – RDP:** vynuluje se sdílení domovské složky, sdílené složky a další argumenty FreeRDP
  (mohly zpřístupnit soubory Macu cizímu serveru).
- **Uložené heslo SSH a neznámý klíč serveru:** místo tichého `StrictHostKeyChecking=accept-new` se zobrazí dialog
  s otiskem SHA256 (výchozí volba Odmítnout). Změněný klíč se dál odmítá.
- **RDP + Touch ID:** příznak „vyžadovat Touch ID“ se čte i z Klíčenky (jako u SSH), ne jen ze `sessions.json`.
- ssh dostává `--` před cílem – host / uživatel začínající „-“ nemůže být vyložen jako volba.

## 0.27.3 – bezpečnostní opravy (2. kolo)

- **Askpass vydá heslo jen ssh spuštěnému z SSHTool:** ověřuje řetězec rodičovských procesů (askpass ← ssh, případně
  ssh pod ssh u jump hostu ← běžící aplikace SSHTool). Dřív stačilo spustit binárku SSHTool s `SSHTOOL_SESSION_ID`
  a uložené heslo bez Touch ID se vypsalo.
- **RDP:** z argumentů pro FreeRDP se odstraní konce řádků – přes `/args-from:stdin` by jinak název / uživatel /
  doména s `\n` podstrčil další argument (např. `/drive:`).
- **Validace serverů v editoru i při importu:** host, uživatel, jump host a RD Gateway nesmí začínat „-“, obsahovat
  mezery ani řídicí znaky; `--` před cílem i u monitoru, Wiresharku živě a kontrola u pingu.
- Spouštěné procesy (ssh, FreeRDP, sftp, lokální terminál…) nedostávají proměnné `DYLD_*` z prostředí aplikace.
- `~/Library/Application Support/SSHTool` má práva 0700, `sessions.json` a ostatní soubory 0600.
- Import pravidel zvýraznění vynechá regulární výrazy s vnořenými kvantifikátory (`(a+)+`, `(.*)*`) a delší než 500 znaků.

## 0.27.5

(Obsahuje změny z nevydané 0.27.4 – její build v CI selhal.)

- **Retence logů:** při spuštění se mažou logy starší než 30 dní (nastavitelné 7 / 30 / 90 / 365 dní / neomezeně
  v Nastavení → Logování) – logy relací, RDP logy a záznamy v auditu odeslaných příkazů. Mažou se jen soubory
  vytvořené SSHToolem. Rozšířené upozornění na citlivý obsah logů.
- **Přibalené závislosti RDP:** verze FreeRDP, OpenSSL, FFmpeg, SDL… se při buildu zapíší do aplikace
  (editor RDP → Pokročilé → „Verze přibalených knihoven…“) a do poznámek k vydání.
- **Sledování CVE FreeRDP:** GitHub Action jednou týdně kontroluje bezpečnostní oznámení FreeRDP a při novém
  založí issue v repozitáři.
- Wireshark (stažení odchytu): `--` před cílem ssh.
- Build: soupis verzí závislostí nesmí shodit build (`set -euo pipefail` + chybějící formule Homebrew).

## 0.28.0

- **Tunelování portů** (jako v PuTTY → Connection → SSH → Tunnels) v editoru SSH serveru, sekce „Tunelování portů“:
  - **Lokální** (`-L`): port na Macu → přes server → cíl (např. web / SmartConsole zařízení dostupné jen ze serveru).
  - **Vzdálený** (`-R`): port na serveru → přes Mac → cíl.
  - **Dynamický** (`-D`): SOCKS5 proxy na Macu.
  - Každý tunel lze zapnout / vypnout, poznámka, náhled výsledného `ssh -L …`.
  - Bezpečně ve výchozím stavu: naslouchá jen na 127.0.0.1 (Mac) / localhost (server); „Povolit z jiných počítačů“
    je výslovná volba s varováním.
- **Tunely za běhu:** pravé tlačítko na SSH záložce → „Tunely…“ – přehled aktivních tunelů, zrušení a přidání nového
  bez odpojení (přes ControlMaster `ssh -O forward / cancel`), volitelně uložit i k serveru.
- Stavový řádek ukazuje počet aktivních tunelů (⇄ n), kliknutím se otevře okno Tunely.
- „Kopírovat SSH příkaz“ obsahuje i tunely.
- Import serverů: tunely z cizího profilu se naimportují **vypnuté** a omezené na tento Mac (vzdálený tunel by
  otevřel cestu do Macu / sítě).

## 0.28.1

- **SFTP – průběh přenosu:** u nahrávání i stahování se zobrazuje procento, ukazatel průběhu, přenesená / celková
  velikost, rychlost a odhad zbývajícího času. Průběh se čte z otevřených souborů procesu sftp na Macu (libproc),
  nic navíc se na server neposílá. U stahování celé složky (velikost předem neznámá) se ukazuje přenesený objem a rychlost.

## 0.28.2

- Odeslat příkazy do relací: cíle se zobrazují pod **názvem záložky** (i přejmenované), ne pod názvem serveru –
  relace na různá zařízení přes stejný skokový server jdou rozlišit. Dvě nepřejmenované relace na stejný server
  mají číslo („jump-mgmt 2“). V potvrzení a auditním logu je název záložky i skutečný server („sw-core2 (přes jump-mgmt · 192.0.2.7)“).

## 0.28.3

- Nový barevný profil **Walnut** (teplý ořech): hnědé pozadí aplikace, postranního panelu, záložek i terminálu,
  text v barvě slonové kosti, měděný akcent (aktivní záložka, přepínače, zaškrtávací pole místo modré),
  výběr textu #604832. Stavové barvy: šalvějová (připojeno), světlá zlatá (připojování), lososová (chyba).
- Při výběru Walnut aplikace nabídne přebarvení pravidel zvýraznění do přírodních odstínů – ACTIVE šalvějová,
  STANDBY levandulová, BOOTING zlatá na hnědém, IP olivová, hostname písková, rozhraní tyrkysová, TX medová,
  RX růžovofialová, chyby lososová. Původní pravidla se uloží do `rules-before-walnut.json`.

## 0.28.4

- Nový světlý barevný profil **Sandstone** (teplý písek): krémové pozadí, pískové panely, tmavě hnědý text,
  měděný akcent #925B32. Aktivní záložka splývá s krémovým terminálem (#F5EFE5) a má měděnou linku,
  sidebar je o stupeň tmavší. Světlejší než Walnut, méně zářivý než Arctic Light.
- Při výběru Sandstone se nabídne přebarvení pravidel zvýraznění do hlubších přírodních odstínů
  (ACTIVE lesní zelená, STANDBY tlumená fialová, BOOTING tmavá okrová na #F1DFBA, IP olivová, hostname ořechová,
  rozhraní petrolejová, TX karamelová, RX švestková, chyby cihlová); původní pravidla do `rules-before-sandstone.json`.
- Oprava: režim vzhledu „Světlý“ používal vždy Arctic Light – nyní použije zvolený světlý profil.

## 0.29.0

- **Telnet** (editor serveru → Protokol: Telnet, port 23): vestavěný klient – macOS už `telnet` nemá. Vyjednává
  ECHO, SGA, velikost okna (NAWS) a typ terminálu. Funguje s logováním, odesíláním příkazů do relací i rozdělením okna.
  Editor upozorní, že Telnet není šifrovaný.
- **X11 forwarding** (Pokročilé SSH nastavení): Vypnuto / Nedůvěryhodné (`-X`, doporučeno) / Důvěryhodné (`-Y`);
  upozornění na XQuartz. Import z cizího profilu převede `-Y` na `-X`.
- **Poznámky k serveru**: pole v editoru, zobrazí se v tooltipu v levém panelu.
- **Koš**: smazaný server jde do koše (Soubor → Koš…), lze ho obnovit i s heslem; trvalé smazání / vysypání koše;
  položky starší 30 dní se mažou trvale při spuštění.
- **Hromadná úprava** (Soubor → Hromadná úprava serverů…, nebo pravé tlačítko na složce): výběr serverů s filtrem
  a změna jen zaškrtnutých vlastností – složka, uživatel, port, jump host, prostředí, barva, legacy algoritmy,
  X11, KeepAlive, kontrola klíče serveru.
- **Starší zařízení – legacy algoritmy** (editor serveru → Pokročilé SSH nastavení): pro konkrétní server přidá
  k výchozím `ssh-rsa`, `diffie-hellman-group14/1-sha1`, CBC šifry a `hmac-sha1`. Použijí se jen algoritmy,
  které klient ssh skutečně zná (`ssh -Q`), takže nová verze OpenSSH v macOS připojení neshodí chybou „Bad …“.
- **Vlastní klient SSH** (Nastavení → Obecné → Klient SSH): místo `/usr/bin/ssh` lze použít např. Homebrew
  OpenSSH – pro případ, že systémové OpenSSH algoritmus úplně odstraní. Používá ho terminál, SFTP (`sftp -S`),
  monitor, tunely, Wireshark i test připojení. Zobrazí se verze (`ssh -V`).

## 0.30.0

- **Import serverů z jiných nástrojů** (Soubor → Importovat session…, lze vybrat více souborů najednou):
  - **RDCMan** (`.rdg`) – skupiny → složky, servery jako RDP včetně uživatele a domény.
  - **mRemoteNG** (`confCons.xml`) – kontejnery → složky; RDP, SSH, Telnet (ostatní protokoly se přeskočí;
    soubor šifrovaný celý je potřeba exportovat bez šifrování).
  - **iTerm2** (export profilů / Dynamic Profiles JSON) – profily s příkazem `ssh` / `telnet` (port, uživatel,
    jump host, klíč), první tag = složka.
  - **CSV** (oddělovač `,` nebo `;`) – sloupce host (povinný), name, port, user, protocol, folder, domain, notes, environment.
  - **Soubory `.rdp`** – adresa, port, uživatel / doména, RD Gateway, rozlišení, více monitorů, schránka.
  - Hesla se neimportují nikdy; vše prochází stejnou bezpečnostní kontrolou jako import JSON. XML bez externích entit (XXE).
- **Externí správci hesel** (editor serveru → Zdroj hesla, SSH i RDP):
  - **1Password** – `op://Trezor/Položka/password` (CLI `op`, ověření Touch ID v aplikaci 1Password).
  - **Bitwarden** – `bw://<položka>` (CLI `bw`; master heslo se zeptá dialogem, nebo využije `BW_SESSION`).
  - **KeePassXC** – `kpxc://<cesta k .kdbx>#<položka>` (`keepassxc-cli`; heslo databáze dialogem).
  - Heslo se načte až při připojení, nikam se neukládá; tlačítko „Otestovat načtení“ ukáže jen délku hesla.
  - Při importu se odkaz na správce hesel z bezpečnostních důvodů vynuluje (jinak by cizí profil po připojení
    poslal tvoje heslo na cizí server).

## 0.31.0

- **Úprava souborů přímo na serveru** (SFTP → pravé tlačítko na souboru → „Upravit v editoru“): soubor se stáhne
  do pracovní kopie (`~/Library/Caches/SSHTool/edit`, práva 0700/0600) a otevře ve výchozí aplikaci (jinak TextEdit).
  Každé uložení v editoru se automaticky nahraje zpět na server (u PROD jednou potvrdit). Sekce „Upravované soubory“
  ukazuje stav („✓ Uloženo na server 10:22:05“), „Ukončit“ smaže pracovní kopii; zapomenuté kopie se mažou po dni.
  Limit 20 MB.
- **Dvoupanelový prohlížeč** v SFTP záložce (přepínač „Dva panely“): vlevo soubory Macu, vpravo server.
  „Nahrát →“, „← Stáhnout do levého panelu“ (bez dialogu), přetažení z levého panelu do pravého = nahrání,
  dvojklik, skryté soubory, cesta s ~.

## 0.31.1

- **SCP pro zařízení bez SFTP**: editor serveru → Pokročilé SSH → *Přenos souborů: SCP*. Prohlížeč souborů pak používá `scp -O` a příkazy `ls`/`mkdir`/`mv`/`rm` přes stejné SSH spojení (ControlMaster, bez dalšího přihlášení). Funguje dvoupanelový režim, úpravy souborů v editoru i průběh přenosu.
- **FTP / FTPS**: nový protokol v editoru serveru. Výchozí je FTPS s AUTH TLS (explicitní), volitelně implicitní FTPS (port 990) nebo nešifrované FTP s varováním. Záložka FTP otevře přímo dvoupanelový prohlížeč souborů.
  - Heslo z Klíčenky (s Touch ID), ze správce hesel (1Password / Bitwarden / KeePassXC), nebo dotaz při otevření; prázdný uživatel = anonymní přístup.
  - Přenosy přes `curl` z macOS; heslo jde přes stdin, ne v argumentech procesu.
  - „Nekontrolovat certifikát“ jen výslovně, s varováním; při importu cizího profilu se vypne.
  - Složky se přes FTP přenášejí jen po jednotlivých souborech.

## 0.32.0

- **Samostatná okna pro záložky**: pravé tlačítko na záložce → *Otevřít v samostatném okně*, nebo ⌥⌘N. Relace se nepřepojuje, terminál se jen přesune do nového okna.
  - Příkazy z menu (⌘W, ⌘F, ⇧⌘R, ⌘L, logování…) míří na aktivní okno.
  - Multi-send, broadcast a stav v seznamu serverů zahrnují i oddělená okna. „Připojit“ u serveru s relací v samostatném okně toto okno vyzvedne.
  - Zpět do hlavního okna vede tlačítko *Do hlavního okna* nebo ⌥⌘N. Zavření okna u běžící relace nabídne vrátit ji do hlavního okna, nebo ji ukončit.
- **RDP – plynulý přechod do celé obrazovky**: při připojení a přepojení na jiný monitor se cílový monitor zakryje černým pozadím s textem „Připojování…“. Pozadí zmizí, až okno relace pokryje celý monitor, takže plocha mezi tím nebliká.
  - Dialogy FreeRDP (certifikát, přihlášení) zůstávají nad ním.
  - Kliknutím jde skrýt, samo zmizí nejpozději po 45 s.
  - Vypnout jde v editoru RDP serveru (Zobrazení → *Plynulý přechod do celé obrazovky*).

## 0.32.1

- **Oprava NLA u RDP**: Homebrew přešel na OpenSSL 4. Přibalený FreeRDP ji používá, ale sestavení dál bralo legacy provider z OpenSSL 3.
  - Provider se proto nenačetl, chyběla podpora NTLM a přihlášení přes NLA selhávalo. Relace se připojila až po dvou neúspěšných pokusech přes TLS, proto RDP trvalo tak dlouho.
  - Sestavení teď bere provider ze stejné verze OpenSSL jako FreeRDP. Když chybí nebo odkazuje mimo aplikaci, build skončí chybou.
- **Průběh připojování RDP**: nahoře na monitoru se zobrazí panel s fází připojení (spojení, certifikát, přihlašování NLA, licencování), uplynulým časem, číslem pokusu a tlačítkem Zrušit. Panel zmizí po přihlášení do Windows.
- **Rychlejší kompatibilní režim**: když selže už přihlášení NLA, nezkouší se zbytečně režim bez GFX/UDP a rovnou se nabídne TLS.
  - Když chybí NTLM (vadné sestavení), aplikace řekne proč a downgrade na TLS nenabízí.

## 0.32.2

- **RDP – panel průběhu zůstával viset**: u spojení přes TLS (bez NLA) FreeRDP nevypíše informaci o přihlášení, takže panel „Ověřování certifikátu serveru…“ nezmizel. Teď zmizí, jakmile je spojení navázané a okno relace kreslí (značka `gdi_init_ex`). Pojistka je nově 90 s místo 3 minut.

## 0.32.3

- **RDP – panel průběhu zmizí, jakmile se otevře okno relace**: FreeRDP píše výpis přes rouru s bufferem, takže zprávy do SSHTool přicházejí se zpožděním (i minuty). Panel proto sleduje okna procesu FreeRDP (CGWindowList, bez zvláštních oprávnění).
  - Panel zmizí, když je okno relace (alespoň 640 × 400) vidět asi 1 s.
  - Menší připojovací a chybové dialogy FreeRDP panel nezavřou.

## 0.33.0

- **RDP – na celou obrazovku přímo z okna relace**: v titulku okna RDP (relace v okně) je malá lišta *Celá obrazovka* a *⏏ Odpojit*.
  - Lišta je vidět, jen když je okno RDP aktivní.
  - Celá obrazovka relaci přepojí na monitor, na kterém okno je, v jeho rozlišení. Windows relace a otevřené aplikace zůstanou.
  - Zpět do okna: pravé tlačítko na serveru → *V okně (přepojit)*.
  - V kontextovém menu serveru je i *Celá obrazovka (přepojit)*.
  - Lištu jde vypnout v editoru RDP serveru.
- **Ikona aplikace podle barevného profilu**: ikona v Docku a v přepínači ⌘Tab se přebarví podle zvoleného profilu (pozadí, okno terminálu a zámek SSH v barvě zvýraznění). Midnight Graphite má původní ikonu.
  - Finder a Launchpad dál ukazují ikonu z balíčku; macOS za běhu mění jen ikonu v Docku.
  - Vypnout jde v Nastavení → Vzhled → Ikona aplikace.

## 0.34.0

- **Lišta RDP relace po najetí myší nahoru** (podobně jako lišta připojení ve Windows): nahrazuje tlačítko v titulku z verze 0.33.0.
  - **Kdy se ukáže:** v celé obrazovce po najetí myší k hornímu okraji, u okna po najetí na titulek. Zmizí asi 1 s po odjetí myši.
  - **Rozlišení:** podle okna (dynamické), pevné rozlišení v okně (1280×720 až 2560×1440), nebo celá obrazovka na zvoleném monitoru.
  - **Měřítko:** DPI ve Windows (Automaticky, 100–200 %); uloží se k serveru.
  - **Celá obrazovka / Okno:** přepínání jedním tlačítkem.
  - **Odpojit:** ukončí relaci, aplikace ve Windows běží dál.
  - Změny se provedou přepojením relace, Windows relace a otevřené aplikace zůstanou.
  - Lištu jde vypnout v editoru RDP serveru.

## 0.35.0

- **RDP – změny bez přepojení**: lišta relace mění velikost a režim přímo v běžící relaci, Windows dostanou nové rozlišení hned.
  - **Celá obrazovka ↔ okno:** zkratka FreeRDP (pravý ⇧ + Enter) poslaná přímo procesu FreeRDP.
  - **Rozlišení:** změna velikosti okna relace. FreeRDP s dynamickým rozlišením pošle Windows nové rozlišení přes kanál Display Control.
  - **Celá obrazovka na jiném monitoru:** přesun okna a přepnutí.
  - Relace spuštěné na celou obrazovku mají nově i dynamické rozlišení, takže přepnutí do okna rozlišení přizpůsobí.
  - Vyžaduje oprávnění macOS **Zpřístupnění**; SSHTool o něj požádá při první změně. Bez oprávnění, nebo když zkratka nezabere, se relace přepojí jako dosud.
  - **Měřítko (DPI)** běžný FreeRDP za běhu měnit neumí, proto dál přepojuje (v menu je označené).
  - Volba v editoru RDP serveru: *Rozlišení a celou obrazovku měnit bez přepojení*.
  - Po přepnutí relace do okna už přesun okna na jiný monitor relaci nepřepojí.

## 0.35.1

- **Lišta RDP relace a výřez displeje (notch)**: v celé obrazovce na MacBooku s výřezem byla lišta uprostřed nahoře a výřez zakrýval část tlačítek a menu.
  - Na displeji s výřezem je lišta automaticky vpravo vedle výřezu.
  - Tlačítkem ⋯ na liště jde zvolit umístění: vlevo, uprostřed nebo vpravo; volba se pamatuje.
  - Uprostřed, nebo když se lišta vedle výřezu nevejde, se posune pod výřez.

## 0.35.2

- **RDP v celé obrazovce – panel průběhu nezmizel** („Ověřování certifikátu serveru…“ běžel dál): okno FreeRDP v celé obrazovce má vyšší vrstvu než běžná okna a detekce ho přehlížela. Teď se panel zavře i v celé obrazovce.
- **Menu lišty u horního okraje** (výřez displeje): menu se otevírá níž, aby ho macOS neodroloval a byla vidět i první položka.

## 0.35.3

- **Vlastní ikona RDP klienta**: přibalený FreeRDP (SSHTool RDP) má v Docku vlastní ikonu: stejný motiv, ale kurzor myši místo „>_“ a na zámku nápis **RDP**. Ikonu při sestavení vykreslí sama binárka SSHTool.
  - Barvu podle profilu RDP ikona nemění: je to samostatná aplikace a macOS nedovolí jiné aplikaci měnit její ikonu v Docku za běhu. Má barvy výchozího profilu Midnight.

## 0.35.4

- **RDP – méně bliknutí při spuštění na celou obrazovku**:
  - **Zjišťování monitorů na pozadí:** pomocné spuštění FreeRDP (`/list:monitor`) běží jako aplikace na pozadí (`SDL_MAC_BACKGROUND_APP=1`), bez ikony v Docku a bez přepnutí aktivní aplikace.
  - **Mezipaměť monitorů:** seznam monitorů se pamatuje podle jejich zapojení. Pomocné spuštění tak proběhne jen poprvé nebo po změně monitorů.
  - **Černé pozadí:** objeví se až po 0,35 s a pozvolna (0,3 s). Když je relace do té doby vidět, nezobrazí se vůbec, takže rychlé připojení je bez přechodu „obraz → černá → plocha“.

## 0.36.0 – bezpečnost

- **Karanténa na stažené soubory**: vše stažené ze serveru (SFTP, SCP, FTP, stažení do levého panelu i pracovní kopie pro úpravy) dostane atribut karantény macOS jako soubory z prohlížeče. Spustitelné soubory tak při otevření zkontroluje Gatekeeper.
- **Spustitelné typy se neotevřou bez potvrzení**: soubory `.command`, `.app`, `.pkg`, `.jar`, `.sh`, `.py`, `.terminal`, `.webloc` a podobné, i soubory bez přípony s právem spuštění.
  - **Úprava v editoru:** jen jako text (`open -t`) po potvrzení, nikdy výchozí aplikací.
  - **Dvojklik v panelu Mac:** volba *Otevřít jako text / Otevřít výchozí aplikací / Zrušit*.
- **askpass vydá heslo jen důvěryhodnému klientovi ssh**: přesná cesta nastaveného klienta (ne jen program jménem „ssh“), vlastník root a zápis jen pro roota (soubor i složka). `/usr/bin/ssh` to splňuje.
  - Vlastní klient, který tyto podmínky nesplňuje (např. Homebrew v `/opt/homebrew/bin`), uložená hesla nedostane: heslo se zadá v terminálu a v terminálu i v Nastavení → Obecné se zobrazí upozornění.

## 0.36.1

- **SFTP – po přepnutí záložky zůstával vidět předchozí server**: ve dvoupanelovém prohlížeči se po přepnutí na jinou SFTP záložku neobnovil obsah (AppKit `HSplitView` nepřekreslí panely při změně dat). Panely se teď při přepnutí záložky postaví znovu pro správnou relaci. Levý panel (Mac) si složku pamatuje dál.

## 0.37.0 – bezpečnost (podle externího security review)

- **[H-1, M-2] Import profilů – další argumenty ssh přes allowlist.** Původní kontrolu šlo obejít spojenými přepínači (`-voProxyCommand=…`), takže by se po připojení spustil příkaz na Macu. Totéž platilo pro `-A`, `-R`, `-L`, `-D` a `-Y`.
  - Z importu teď projdou jen bezpečné volby `-o`: ServerAlive*, ConnectTimeout, Compression, LogLevel, algoritmy a podobné. Parsují se stejně jako v ssh.
  - Ostatní argumenty se zahodí a vypíšou v hlášce po importu. Ruční zadání v editoru není omezené.
  - **Doporučení:** u profilů importovaných dříve zkontroluj v editoru pole *Další argumenty* (hlavně tokeny začínající `-…o`, `-A`, `-R`, `-L`, `-D`).
- **[M-1] Heslo jen cílovému serveru.** U relace přes jump host (ProxyJump) vydá askpass uložené heslo jen výzvě cílového serveru. Výzvu jump hostu obslouží dialog pro ruční zadání. Dřív mohl uložené heslo dostat i jump host z importovaného profilu.
- **[I-3, L-2] Import:** přijetí nového klíče serveru bez dotazu (`accept-new`) se mění na dotaz s otiskem a automatické přijetí certifikátu RDP (`tofu`) se vypíná.
- **[L-3] Bitwarden:** master heslo jde do `bw unlock` přes pojmenovanou rouru v soukromé složce, ne přes proměnnou prostředí.
- **[L-4] Aktualizace:** přesná kontrola hostů u balíčku i podpisu (`github.com`, `*.githubusercontent.com`, jen HTTPS) a kontrola velikosti staženého souboru.
- **[L-6] Telnet:** omezený buffer pro subnegotiation (server bez `IAC SE` už nemůže zahltit paměť).
- **[L-7] Otevírání souborů ze serveru:** doplněné další rizikové typy (`saver`, `qlgenerator`, `appex`, `xpc`, `dylib`, Office s makry, `html`, `svg`…).
- **[I-1] Log RDP:** zápis po celých řádcích, takže se maskuje i heslo rozdělené mezi dvě čtení výstupu.
- **[I-2] Logování:** upozornění v Nastavení, že log obsahuje celý výstup terminálu včetně konfigurací.

## 0.38.0

- **Monitor serveru – podrobnosti po najetí myší** (podobně jako MobaXterm). Po najetí na úsek ve stavovém řádku (asi ½ s) nebo po kliknutí se otevře okénko s podrobnostmi:
  - **CPU:** vytížení každého jádra (dva vzorky `/proc/stat` po 1 s) a procesy s největším využitím CPU.
  - **RAM:** `free -m` a procesy s největším využitím paměti.
  - **Disk:** `df -hP` bez tmpfs; řádky nad 85 % a 95 % jsou barevně zvýrazněné.
  - **load:** `uptime`, počet jader, procesy a největší spotřebitelé CPU.
  - Data se načtou jednorázově přes stejné SSH spojení (pevné skripty, jen čtení) a tlačítkem ↻ jdou načíst znovu. Okénko zmizí po odjetí myši.
- **Průvodce zachytáváním – fw monitor:**
  - **Varování u -e:** filtr `-e` nezachytí akcelerovaný provoz (SecureXL), takže výstup může zůstat prázdný. Průvodce na to jasně upozorní a doporučí `-F`.
  - **Maestro:** volba Security Group nově funguje i pro fw monitor (`g_fw monitor`). Přibylo upozornění, že provoz v Maestro FastForward na SGM nedorazí.
  - **Limit -F:** kontrola na nejvýš 5 filtrů `-F`.
  - **VSX:** připomínka ověřit VSID.

## 0.38.1

- **Monitor – podrobnosti disku a CPU byly prázdné**: posuvná oblast v okénku neměla výšku a sbalila se, takže byla vidět jen hlavička `df -h`. Výška se teď řídí počtem řádků (nejvýš 280 px u disků a 260 px u jader, delší seznam jde posouvat).

## 0.39.0

- **Zvýrazňování i v celoobrazovkových aplikacích** (`watch`, `top`, `less`, `vim`, `mc`…): nová volba v Nastavení → Obecné. Ve výchozím stavu je vypnutá.
  - Celoobrazovkové aplikace (ncurses) často překreslují jen změněné znaky, takže zvýraznění může být neúplné nebo poblikávat.
  - U `watch -d` se barvy pravidel míchají s inverzí změn.
  - Rozvržení obrazovky se nerozbije (barevné sekvence nemají šířku).
  - Změna platí okamžitě i v otevřených záložkách.

## 0.40.0

- **Kompaktní záložky**: karty relací mají jeden řádek a menší písmo (výška 24 px místo 38 px, šířka 84–170 px). V liště se tak vejde víc otevřených relací a lišta je nižší. Řádek obsahuje barvu serveru, stav, název, štítek prostředí a tlačítko zavřít; host a typ relace jsou v nápovědě po najetí myší. Původní dvouřádkové karty zapneš v Nastavení → Obecné → *Kompaktní záložky*.

## 0.40.1

- **Kompaktní záložky**:
  - Za názvem relace je malým písmem IP / host. Neopakuje se, když je už v názvu, a lokální terminál ho nemá.
  - Lišta záložek je nižší (34 px místo 54 px), karty mají výšku 22 px.
  - Menší je i tlačítko + a ikony v liště.

## 0.40.2

- **Kompaktní záložky – IP adresa v bublině**: IP už není přímo v kartě, takže karta zůstává úzká (nejvýš 170 px). Po najetí myší na záložku se asi po ⅓ s ukáže bublina s IP adresou (dá se označit), názvem, uživatelem a portem, typem a stavem relace. V kontextovém menu záložky přibyla položka *Kopírovat IP adresu*.

## 0.40.3

- **Kompaktní záložky**:
  - **Křížek pro zavření reaguje spolehlivě:** má větší plochu pro kliknutí. Nad křížkem se nezobrazuje bublina s IP, takže první klik už nespotřebuje její zavření.
  - **Karta je jen tak široká, jak je potřeba:** zmizela mezera mezi názvem a křížkem a dlouhý název se zkrátí „…“.
  - **Text bubliny:** „uživatel … · port …“ a „SSH · připojeno X min Y s“, bez zdvojeného stavu.

## 0.40.4

- **Popisky ikon:** po najetí myší na ikonu se po chvilce ukáže bublina s popisem (dřív se systémový popisek často neukázal).

## 0.40.5

Bezpečnostní úpravy podle revize Project CodeGuard:
- **Starší šifry:** u serverů s volbou „Starší zařízení“ ukazuje stavový řádek štítek „starší šifry“ s popisem, co je zapnuto (ssh-rsa/SHA-1, DH group1/14-sha1, CBC vč. 3DES, hmac-sha1). Moderní algoritmy mají dál přednost.
- **FTPS** vyžaduje minimálně TLS 1.2.
- Monitor serveru volá ssh s oddělovačem `--` před cílem (obrana proti podstrčeným přepínačům).
- **Release:** GitHub Actions připnuté na commit SHA (+ Dependabot), oprávnění jen na úrovni jobu, ke každému vydání **SBOM** (verze FreeRDP a všech přibalených knihoven Homebrew vč. SHA-256 bottlů, balíčky SwiftPM) a podepsaná **provenance buildu** (Sigstore – ověření `gh attestation verify SSHTool-<verze>.zip -R johnyvobruba/SSHTool`).

## 0.41.0

- **Modernější vzhled** (ve stylu okna Úklid z FileTool), barvy dál podle zvoleného barevného profilu:
  - okno s jemným přechodem z barev profilu a září v rohu, průhledná lišta záložek, levý panel a stavový řádek;
  - terminál jako zaoblená karta se stínem (v režimu soustředění ⌥⌘F přes celé okno);
  - hromadné odesílání příkazů na skleněné kartě.

## 0.42.0

- **Barevný profil přebarví celé rozhraní** – každý z 8 profilů má vlastní navigaci, horní lištu a dvoubarevný přechod pro aktivní prvky (Midnight Graphite: ocelově modrá → modrá, Tokyo Night: modrá → fialová, Nord Frost: petrolejová → ledově modrá, Catppuccin Mocha: levandulová → pastelově růžová, Emerald Terminal: smaragdová → tyrkysová, Walnut: měděná → jantarová, Sandstone: bronzová → medová, Arctic Light: královská → azurová). Aktivní záložka/panel s rámečkem v přechodu profilu, navigace v barvě profilu.
- **Nové nastavení Styl rozhraní: Výrazný / Jemný** (Nastavení → Vzhled) – síla přechodů, stínů a zvýraznění. Barevný profil a styl jsou dvě samostatné volby (např. Walnut + Výrazný).
- Velikosti tlačítek, lišt a rozložení se nemění. Významové barvy zůstávají: zelená připojeno, oranžová upozornění, červená chyba.

## 0.43.0

- **Nový barevný profil Neon Orchid** – křiklavá růžovofialová: sytě fialová navigace a horní lišta s výrazným přechodem fialová → neonově růžová, světlé pracovní plochy (terminál) s tmavým textem. Funguje se stylem Výrazný i Jemný.
- Při výběru Neon Orchid se nabídne přebarvení pravidel zvýraznění do sytých odstínů pro světlý terminál (ACTIVE zeleně, STANDBY fialově, IP modře).
- **Neon Orchid podle přesné specifikace barev:** hlavní pozadí #281235, sidebar #30143F, horní lišta s přechodem #482064 → #96358D, aktivní záložka ve světlém přechodu #E7C6FA → #CF9FEE s tmavým textem, vybraný server v přechodu #8C28BD → #70209C, akcent a kurzor #922DD0, světlejší stavové tečky (#67DA91 / #F1BF69 / #FF829D). Pracovní plocha zůstává jednolitá #F7F3FA s tmavým švestkovým textem, přechody jen v lištách, aktivních prvcích a ikonách.
- Zvýraznění terminálu pro Neon Orchid: ACTIVE #28663A, STANDBY #7837A0, BOOTING #805015 na #F8E7C7, IP #3E42A3, hostname #66317F, eth/bond #086D73, TX #8B521D, RX #8C3977, chyby #B0274B.
- **Nový barevný profil Anthracite Steel** – antracit, grafit a ocelově šedá se stříbrnými akcenty, světle šedá pracovní plocha #F2F3F4. Neutrálnější než Midnight Graphite, ale s výraznými přechody: horní lišta #303336 → #565B60, aktivní záložka ve stříbrném přechodu #E1E4E7 → #BEC4CA s tmavým textem a proužkem #59636D, vybraný server v grafitovém přechodu #555E67 → #424A52 se světlým levým proužkem #D9DFE5, stavové tečky #74D39A / #E8BE73 / #F08B94.
  Zvýraznění terminálu: ACTIVE #2D6847, STANDBY #73528D, BOOTING #805318 na #F5E7CC, IP #345F8C, hostname #465568, eth/bond #236B70, TX #895720, RX #81516F, chyby #AC3547.

## 0.44.0

- **Zobrazení hesla při psaní** – u polí pro heslo je ikona oka: kliknutím se heslo ukáže jako text a zpět. Výchozí stav je vždy skrytý; v dialogu se dvěma poli (heslo + kontrola) přepíná oko obě najednou. Platí pro heslo v úpravě serveru a dotaz na heslo k trezoru (externí správci hesel).

## 0.45.0

- **Složka „Nezařazené“ pro servery z lokálního terminálu** – když se v lokálním terminálu připojíš příkazem `ssh` (i přes alias z ~/.ssh/config nebo z historie), server se automaticky uloží do složky Nezařazené. Pokud ho už máš uložený (stejný server, port a uživatel) nebo jsi ho smazal do koše, nic se nevytváří. Ukládá se jen uživatel, server, port, klíč (-i) a jump host (-J), žádná hesla ani další volby. Odtud ho můžeš přesunout do vlastní složky nebo upravit.
- Vypnout jde v Nastavení → Obecné → „Ukládat SSH z lokálního terminálu“.
- Složka Nezařazené je v seznamu serverů vždy na konci (ostatní složky abecedně).

## 1.0.0

- plna verze
- pokud naleznete chyby dejte vedet

## 1.1.0

- **Srozumitelnější tunelování portů** (editor serveru i okno Tunely…):
  - každý typ (Lokální / Vzdálený / Dynamický) má jednovětné vysvětlení, k čemu slouží,
  - **schéma Mac → server → cíl** – pole jsou přímo v uzlech, takže je jasné, co kam patří (port na Macu, cíl z pohledu serveru…),
  - **předvolby služeb** (HTTPS 443, HTTP 80, SSH 22, RDP 3389, SmartConsole 19009, MySQL, PostgreSQL) – vyplní cílový port a navrhnou port na Macu (443 → 8443, 22 → 2222…),
  - pod nastavením **jak tunel použít** (např. „V prohlížeči otevři https://127.0.0.1:8443“) s kopírováním adresy, v okně Tunely tlačítko **Otevřít** pro webová rozhraní,
  - upozornění, když je port na Macu obsazený,
  - seznam tunelů v editoru serveru jako přehledné řádky (zapnout/vypnout, název, shrnutí, Upravit…, Odebrat); tunel se upravuje v **samostatném okně** (Zrušit nic nezmění, Použít ho uloží do serveru); volba pro jiné počítače a odpovídající příkaz ssh jsou v části Pokročilé.
- **Změny tunelů se v připojené relaci použijí hned po uložení serveru** (bez odpojení) – dřív bylo nutné se znovu připojit.

## 1.1.1

- oprava rozlořžení 

## 1.2.0

- **RDP: srozumitelné chyby místo výpisu logu** – známé problémy se rozpoznají a okno rovnou řekne, co se stalo a co s tím:
  - odmítnuté přihlášení **bez domény** → nabídne „Doplnit doménu „pennycz.local“ a připojit“ (doména podle certifikátu serveru),
  - špatné jméno / heslo, zamčený, zakázaný nebo expirovaný účet, vypršelé heslo, „změnit heslo při příštím přihlášení“, chybějící právo na vzdálenou plochu (Remote Desktop Users),
  - **změněný certifikát serveru** – otisk SHA-256, upozornění na možný man-in-the-middle, tlačítko „Kopírovat příkaz k ověření“ (PowerShell pro správce) a „Ověřeno – přijmout nový certifikát“ (s druhým potvrzením),
  - nedostupný server / port, neznámý název (DNS), licence RDS, server vyžaduje NLA / nepovoluje TLS.
  Neznámé chyby dál ukazují výpis s tlačítkem Zobrazit log.

## 1.2.1

- oprava bezpečnostnich částí. Úroveň low 

## 1.3.0

- **Chyby RDP v designu aplikace:** místo šedého systémového okna (a anglického okna FreeRDP „ERRCONNECT_LOGON_FAILURE … cancel“) se ukáže okno v barvách zvoleného profilu – barevná dlaždice s ikonou podle druhu chyby, srozumitelný nadpis a vysvětlení, zvýrazněné bezpečnostní upozornění (změněný certifikát) a technický detail (otisk certifikátu) zvlášť. Hlavní akce (např. „Doplnit doménu a připojit“) je zvýrazněná, Enter / Esc fungují.
- Při známé konečné chybě (špatné přihlášení, zamčený / zakázaný účet, heslo, oprávnění, DNS, nedostupný server) SSHTool okno FreeRDP rovnou zavře a ukáže vlastní – už není potřeba klikat na „cancel“.
- Obecné okno „RDP se nepřipojilo“ je také v designu aplikace (poslední chybové řádky jako detail, tlačítko Zobrazit log).
- Oprava: odebrání uloženého certifikátu RDP najde soubor i u serverů zadaných velkými písmeny.

## 1.3.1

- **Oprava:** po ukončení okna FreeRDP kvůli známé chybě (např. špatné přihlášení) se nezobrazila hláška SSHTool. FreeRDP po ukončení hlásí „zrušeno“, což SSHTool bral jako zrušení uživatelem. Teď se okno s chybou v designu aplikace zobrazí vždy.

## 1.4.0

**Ochrana dat**
- Nečitelný nebo poškozený seznam serverů se už nepřepíše prázdným: původní soubor zůstane uložený stranou, načtou se všechny čitelné záznamy (nebo poslední záloha) a SSHTool to oznámí. Seznam serverů se denně zálohuje (5 posledních, složka `zalohy`).
- Chyby při ukládání nastavení a hesla do Klíčenky se zobrazí.
- **Oprava:** „Upravit v editoru“ měnilo práva souboru na serveru na 0600. Soubor si teď práva ponechá. Když ho mezitím změnil někdo jiný, SSHTool se před přepsáním zeptá.

**Bezpečnost**
- Uložené heslo se nevydá jump hostu nastavenému jen v `~/.ssh/config`.
- Odkazy z terminálu (⌘ + klik): jen http/https a u nového serveru s dotazem na skutečnou adresu.
- Broadcast jde jen do relací potvrzených při zapnutí, nově otevřené záložky se samy nepřidají.
- RDP: doména z certifikátu se nenabízí, když se certifikát od minula změnil. Přibalený RDP klient má hardened runtime. Uložený certifikát se odebírá podle nastavení serveru, ne podle logu.
- Při zobrazeném hesle je klávesnice chráněná (Secure Event Input).

**Opravy**
- „Znovu připojit“ (⌘R) použije aktuálně uložené nastavení serveru a zachová název záložky.
- Plný disk při logování už neshodí aplikaci, jen zastaví log a oznámí to.
- Import `.rdp` v kódování UTF-8. Server uložený z lokálního terminálu dostane port z `~/.ssh/config`.
- ⌘Q se zeptá, když běží relace.
