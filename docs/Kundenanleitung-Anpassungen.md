# E-Rechnungs-Vorschau anpassen – Anleitung für Kunden und Partner

*English version: [Customer-Guide-Customization.md](Customer-Guide-Customization.md)*

Diese Anleitung beschreibt, wie Sie die HTML-Vorschau für E-Rechnungen in Continia
Document Capture um eigene Felder erweitern, z. B. eine zusätzliche Spalte in der
Positionstabelle oder ein Feld im Kopfbereich.

| Datei | Formate | Document-Capture-Vorlage |
|---|---|---|
| `cii-preview-‹lang›.xsl` | XRechnung (CII), Factur-X, ZUGFeRD | CII-Vorlage (z. B. XRECH-CII) |
| `ubl-preview-‹lang›.xsl` | XRechnung (UBL), Peppol BIS 3, EHF | UBL-, Peppol- und EHF-Vorlagen |

‹lang› ist die Sprache der Vorschau: `de` Deutsch, `en` Englisch, `fr` Französisch,
`nl` Niederländisch. Texte, Zahlen (1.234,50) und Datumsangaben (31.12.2026) richten
sich nach der Sprache. Die Sprache wird je Vorlage gewählt, indem Sie die Datei
dieser Sprache hochladen; sie kann nicht je Business-Central-Benutzer abweichen.

## Das Wichtigste in Kürze

- Ändern Sie **nur** den Abschnitt zwischen `CUSTOMER HOOKS (edit here) - START`
  und `CUSTOMER HOOKS - END` am Anfang der Datei. Alles darunter ist der
  Standard von Continia und wird bei jedem Update ersetzt.
- Jeder Abschnitt der Vorschau hat eine eigene Andockstelle („Hook“). Jeder Hook
  enthält ein auskommentiertes Beispiel, das Sie einschalten oder anpassen können.
- Testen Sie jede Änderung zuerst in einer Testumgebung.
- Bewahren Sie die Originaldatei und Ihre geänderte Datei auf.

## Schritt für Schritt: ein Beispiel einschalten

Beispiel: zusätzliche Spalte „Käufer-Art.-Nr.“ in der Positionstabelle.

1. Kopieren Sie `cii-preview-de.xsl` (oder die Datei Ihrer Sprache) und öffnen Sie die Kopie in einem Texteditor
   (z. B. Visual Studio Code oder Notepad++, **nicht** Word).
2. Suchen Sie `hook-line-head`. Der Hook sieht so aus:

   ```xml
   <xsl:template name="hook-line-head">
     <!-- Example: buyer's item number
     <th class="l">Käufer-Art.-Nr.</th>
     -->
   </xsl:template>
   ```

3. Löschen Sie die Zeile, die mit `<!-- Example:` beginnt, und die Zeile `-->`:

   ```xml
   <xsl:template name="hook-line-head">
     <th class="l">Käufer-Art.-Nr.</th>
   </xsl:template>
   ```

4. Machen Sie dasselbe bei `hook-line-cells`. Eine neue Spalte braucht **immer
   beide** Hooks: die Überschrift (`hook-line-head`) und den Wert je Zeile
   (`hook-line-cells`).
5. Speichern Sie die Datei (Kodierung UTF-8).
6. Laden Sie die Datei in Business Central als XML-Stylesheet der Vorlage hoch.
   Fragt BC nach dem Stylesheet für Rechnung und Gutschrift, wählen Sie beide
   Male dieselbe Datei.
7. Lassen Sie die Vorschau der vorhandenen Belege neu erstellen (alle oder
   einzelne) und prüfen Sie das Ergebnis.

## Die Hooks

| Hook | Wo erscheint die Änderung? | Beispiel in der Datei |
|---|---|---|
| `hook-css` | eigene Formatierung (CSS) | Hintergrund der Tabellenköpfe |
| `hook-header-meta` | Kopfbereich neben Rechnungsdatum, Währung … | Bestellnummer |
| `hook-party` | in jedem Adressblock (Rechnungssteller, -empfänger …) | Abteilung bzw. Rechtsform |
| `hook-after-parties` | eigener Abschnitt nach den Adressblöcken | Lieferdatum |
| `hook-totals` | zusätzliche Kachel in der Summenzeile | Vorauszahlung |
| `hook-payment` | am Ende des Zahlungsblocks | Zahlungsempfänger |
| `hook-before-lines` | eigener Abschnitt vor der Positionstabelle | Projekt |
| `hook-line-head` + `hook-line-cells` | zusätzliche Spalte in der Positionstabelle | Käufer-Art.-Nr. |
| `hook-line-description` | Zusatztext unter der Artikelbezeichnung | Ursprungsland |
| `hook-after-lines` | eigener Abschnitt am Ende | Anzahl Positionen mit Nachlass |

## Eigene Felder

Die Beispiele zeigen das Muster. Für ein eigenes Feld tauschen Sie den Pfad zum
XML-Element und die Beschriftung aus. Häufige Felder:

| Feld | CII (`cii-preview-‹lang›.xsl`) | UBL (`ubl-preview-‹lang›.xsl`) |
|---|---|---|
| Bestellnummer | `$agr/ram:BuyerOrderReferencedDocument/ram:IssuerAssignedID` | `$doc/cac:OrderReference/cbc:ID` |
| Projekt | `$agr/ram:SpecifiedProcuringProject/ram:ID` | `$doc/cac:ProjectReference/cbc:ID` |
| Lieferdatum | `$dlv/ram:ActualDeliverySupplyChainEvent/ram:OccurrenceDateTime/udt:DateTimeString` | `$doc/cac:Delivery/cbc:ActualDeliveryDate` |
| Käufer-Art.-Nr. (je Position) | `ram:SpecifiedTradeProduct/ram:BuyerAssignedID` | `cac:Item/cac:BuyersItemIdentification/cbc:ID` |
| Ursprungsland (je Position) | `ram:SpecifiedTradeProduct/ram:OriginTradeCountry/ram:ID` | `cac:Item/cac:OriginCountry/cbc:IdentificationCode` |

Hilfsfunktionen, die Sie in den Hooks nutzen können:

| Aufruf | Ergebnis |
|---|---|
| `<xsl:call-template name="meta">` mit `label` und `value` | Feld im Kopfbereich wie „Rechnungsdatum“ |
| `<xsl:call-template name="amt">` mit `v` | Betrag im Zahlenformat der Sprache der Datei |
| `<xsl:call-template name="date">` mit `d` | Datum im Datumsformat der Sprache der Datei |

Selbst geschriebene Beschriftungen erscheinen genau so, wie Sie sie schreiben –
schreiben Sie sie in der Sprache der Datei.

## Regeln

- **Nur XSLT 1.0.** Nicht erlaubt sind u. a. `if … then … else`, `tokenize()`,
  `xsl:function`.
- **Jedes geöffnete Element wieder schließen.** Zu `<td>` gehört `</td>`. Eine
  fehlende Endmarke macht die ganze Datei ungültig.
- **Leere Elemente vermeiden.** Geben Sie Elemente wie `<b>` oder `<p>` nur aus,
  wenn ein Wert vorhanden ist:
  `<xsl:if test="normalize-space(...) != ''"> … </xsl:if>`.
  In Tabellenzellen (`<td>`) ist ein leerer Wert dagegen in Ordnung.
- **Präfixe wie in den Beispielen** verwenden: CII `ram:` / `rsm:` / `udt:`,
  UBL `cac:` / `cbc:`.

## Wenn etwas nicht funktioniert

- **Keine neue Vorschau oder eine Fehlermeldung:** Meist enthält die Datei einen
  Tippfehler, z. B. eine fehlende Endmarke oder ein nicht vollständig gelöschtes
  `<!--`. Öffnen Sie die Datei im Browser (Edge, Chrome): Ist sie ungültig, zeigt
  der Browser die Zeile des Fehlers an.
- **Spalten verrutscht:** `hook-line-head` und `hook-line-cells` müssen gleich
  viele Spalten liefern.
- **Zurück zum Standard:** Laden Sie die unveränderte Originaldatei wieder hoch
  und lassen Sie die Vorschau neu erstellen.

## Neue Version von Continia übernehmen

Die Version steht klein am Ende jeder Vorschau („Vorschau-Version 1.0.8“) und im
Kommentar am Anfang der Datei.

1. Öffnen Sie Ihre bisherige, angepasste Datei und die neue Datei von Continia
   **in derselben Sprache**.
2. Kopieren Sie in Ihrer alten Datei alles zwischen
   `CUSTOMER HOOKS (edit here) - START` und `CUSTOMER HOOKS - END`.
3. Ersetzen Sie in der neuen Datei denselben Abschnitt damit.
4. Speichern, in der Testumgebung prüfen, dann produktiv hochladen.

## Support

Geben Sie bei Rückfragen bitte immer die Vorschau-Version und das Format an
(z. B. „XRechnung (UBL), Vorschau-Version 1.0.8, Deutsch“) und legen Sie, wenn möglich,
die XML-Rechnung und Ihre geänderte `.xsl`-Datei bei.
