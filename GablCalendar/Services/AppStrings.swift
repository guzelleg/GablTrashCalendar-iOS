import Foundation

public struct AppStrings: Sendable {
    public let langCode: String
    public let locale: Locale

    public init(language: AppLanguage) {
        let code = language.resolveLanguageCode()
        self.langCode = code
        self.locale = language.toLocale()
    }

    public init(langCode: String) {
        self.langCode = langCode
        switch langCode {
        case "de": self.locale = Locale(identifier: "de_AT")
        case "sk": self.locale = Locale(identifier: "sk_SK")
        case "hu": self.locale = Locale(identifier: "hu_HU")
        default: self.locale = Locale(identifier: "en_US")
        }
    }

    // MARK: - App & District
    public var appName: String {
        switch langCode {
        case "en": return "Waste Calendar Bruck an der Leitha"
        case "sk": return "Kalendár odpadu Bruck an der Leitha"
        case "hu": return "Hulladéknaptár Bruck an der Leitha"
        default: return "Müllkalender Bruck an der Leitha"
        }
    }

    public var regionBruck: String {
        switch langCode {
        case "en": return "Bruck an der Leitha District"
        case "sk": return "Okres Bruck an der Leitha"
        case "hu": return "Bruck an der Leitha járás"
        default: return "Bezirk Bruck an der Leitha"
        }
    }

    // MARK: - Onboarding: Address Lookup
    public var addressTitle: String { appName }

    public var addressSubtitle: String {
        switch langCode {
        case "en": return "Find your street or municipality to view your pickup calendar"
        case "sk": return "Nájdite svoju ulicu alebo obec pre zobrazenie kalendára odvozu odpadu"
        case "hu": return "Keresse meg utcáját vagy települését a hulladéknaptár megtekintéséhez"
        default: return "Finden Sie Ihre Straße oder Gemeinde für Ihren Abfuhrkalender"
        }
    }

    public var unofficialShort: String {
        switch langCode {
        case "en": return "Unofficial app, not affiliated with GABL"
        case "sk": return "Neoficiálna aplikácia, nie je prepojená s GABL"
        case "hu": return "Nem hivatalos alkalmazás, nem áll kapcsolatban a GABL-lal"
        default: return "Inoffizielle App, nicht mit dem GABL verbunden"
        }
    }

    public var addressAddTitle: String {
        switch langCode {
        case "en": return "Add Address"
        case "sk": return "Pridať adresu"
        case "hu": return "Cím hozzáadása"
        default: return "Adresse hinzufügen"
        }
    }

    public var addressSearchPlaceholder: String {
        switch langCode {
        case "en": return "Search street, village, or town…"
        case "sk": return "Hľadať ulicu, časť alebo obec…"
        case "hu": return "Utca, településrész vagy község keresése…"
        default: return "Straße, Ort oder Gemeinde suchen…"
        }
    }

    public var addressNoResults: String {
        switch langCode {
        case "en": return "No matching address found in Bruck an der Leitha region."
        case "sk": return "V regióne Bruck an der Leitha sa nenašla žiadna zodpovedajúca adresa."
        case "hu": return "Nem található megfelelő cím a Bruck an der Leitha régióban."
        default: return "Keine passende Adresse im Bezirk Bruck an der Leitha gefunden."
        }
    }

    public var btnContinue: String {
        switch langCode {
        case "en": return "Continue"
        case "sk": return "Pokračovať"
        case "hu": return "Tovább"
        default: return "Weiter"
        }
    }

    // MARK: - Waste Setup
    public var wasteTitle: String {
        switch langCode {
        case "en": return "Select Waste Types"
        case "sk": return "Výber druhov odpadu"
        case "hu": return "Hulladéktípusok kiválasztása"
        default: return "Abfallarten wählen"
        }
    }

    public func wasteSubtitle(_ addressLabel: String) -> String {
        switch langCode {
        case "en": return "Choose categories and pickup intervals for \(addressLabel)"
        case "sk": return "Vyberte kategórie a intervaly odvozu pre \(addressLabel)"
        case "hu": return "Válassza ki a kategóriákat és a szállítási gyakoriságot (\(addressLabel))"
        default: return "Kategorien und Abholintervalle für \(addressLabel) wählen"
        }
    }

    public var wasteAmbiguousRoute: String {
        switch langCode {
        case "en": return "Your street has no fixed route in the GABL calendar. Choose your usual collection day, or ask GABL (www.gabl.gv.at)."
        case "sk": return "Vaša ulica nemá v kalendári GABL jednoznačnú oblasť odvozu. Vyberte svoj zvyčajný deň odvozu alebo sa opýtajte v GABL (www.gabl.gv.at)."
        case "hu": return "Az Ön utcájához a GABL naptárában nincs egyértelmű szállítási körzet. Válassza ki a szokásos szállítási napot, vagy érdeklődjön a GABL-nál (www.gabl.gv.at)."
        default: return "Für Ihre Straße gibt es im GABL-Kalender kein eindeutiges Abfuhrgebiet. Wählen Sie Ihren üblichen Abfuhrtag oder fragen Sie beim GABL nach (www.gabl.gv.at)."
        }
    }

    public var wasteRouteUnknown: String {
        switch langCode {
        case "en": return "I don't know yet"
        case "sk": return "Zatiaľ neviem"
        case "hu": return "Még nem tudom"
        default: return "Weiß ich noch nicht"
        }
    }

    public func routeMissingNotice(_ categories: String) -> String {
        switch langCode {
        case "en": return "Choose your pickup route for: \(categories). Until then, these pickups are missing from the calendar and reminders."
        case "sk": return "Vyberte oblasť odvozu pre: \(categories). Dovtedy tieto termíny v kalendári a pripomienkach chýbajú."
        case "hu": return "Válassza ki a szállítási körzetet ehhez: \(categories). Addig ezek az időpontok hiányoznak a naptárból és az emlékeztetőkből."
        default: return "Bitte Abfuhrgebiet wählen für: \(categories). Bis dahin fehlen diese Termine im Kalender und in den Erinnerungen."
        }
    }

    public var btnFinishSetup: String {
        switch langCode {
        case "en": return "Finish Setup"
        case "sk": return "Dokončiť nastavenie"
        case "hu": return "Beállítás befejezése"
        default: return "Einrichtung abschließen"
        }
    }

    public var btnSaveChanges: String {
        switch langCode {
        case "en": return "Save Changes"
        case "sk": return "Uložiť zmeny"
        case "hu": return "Módosítások mentése"
        default: return "Änderungen speichern"
        }
    }

    // MARK: - Calendar & Navigation
    public var navCalendar: String {
        switch langCode {
        case "en": return "Calendar"
        case "sk": return "Kalendár"
        case "hu": return "Naptár"
        default: return "Kalender"
        }
    }

    public var navSettings: String {
        switch langCode {
        case "en": return "Settings"
        case "sk": return "Nastavenia"
        case "hu": return "Beállítások"
        default: return "Einstellungen"
        }
    }

    public var btnToday: String {
        switch langCode {
        case "en": return "Today"
        case "sk": return "Dnes"
        case "hu": return "Ma"
        default: return "Heute"
        }
    }

    public var btnAddAddress: String {
        switch langCode {
        case "en": return "Add address"
        case "sk": return "Pridať adresu"
        case "hu": return "Cím hozzáadása"
        default: return "Adresse hinzufügen"
        }
    }

    public var btnSwitchLanguage: String {
        switch langCode {
        case "en": return "Switch language"
        case "sk": return "Zmeniť jazyk"
        case "hu": return "Nyelv váltása"
        default: return "Sprache wechseln"
        }
    }

    public var nextPickupLabel: String {
        switch langCode {
        case "en": return "Next Pickup:"
        case "sk": return "Najbližší odvoz:"
        case "hu": return "Következő szállítás:"
        default: return "Nächste Abholung:"
        }
    }

    public func nextPickupToday(_ dateStr: String, _ wastes: String) -> String {
        switch langCode {
        case "en": return "Today, \(dateStr) · \(wastes)"
        case "sk": return "Dnes, \(dateStr) · \(wastes)"
        case "hu": return "Ma, \(dateStr) · \(wastes)"
        default: return "Heute, \(dateStr) · \(wastes)"
        }
    }

    public func nextPickupTomorrow(_ dateStr: String, _ wastes: String) -> String {
        switch langCode {
        case "en": return "Tomorrow, \(dateStr) · \(wastes)"
        case "sk": return "Zajtra, \(dateStr) · \(wastes)"
        case "hu": return "Holnap, \(dateStr) · \(wastes)"
        default: return "Morgen, \(dateStr) · \(wastes)"
        }
    }

    public func nextPickupDate(_ dateStr: String, _ wastes: String) -> String {
        "\(dateStr) · \(wastes)"
    }

    public var noUpcomingPickups: String {
        switch langCode {
        case "en": return "No upcoming pickups in the loaded calendar period"
        case "sk": return "V načítanom období nie sú žiadne ďalšie termíny"
        case "hu": return "Nincs további szállítási időpont a betöltött időszakban"
        default: return "Keine weiteren Termine im geladenen Zeitraum"
        }
    }

    // MARK: - Date Detail Sheet
    public func scheduledForThisDay(_ readyTime: String) -> String {
        switch langCode {
        case "en": return "Scheduled for pickup · Put bin out by \(readyTime)"
        case "sk": return "Plánovaný odvoz · Vyložte nádobu do \(readyTime)"
        case "hu": return "Tervezett szállítás · Kihelyezés \(readyTime)-ig"
        default: return "Abholung geplant · Bereitstellen bis \(readyTime) Uhr"
        }
    }

    public var dropOffOpen: String {
        switch langCode {
        case "en": return "Recycling centre open"
        case "sk": return "Zberný dvor otvorený"
        case "hu": return "Hulladékudvar nyitva"
        default: return "Wertstoffzentrum geöffnet"
        }
    }

    public var next2ScheduledDates: String {
        switch langCode {
        case "en": return "Next 2 Scheduled Dates"
        case "sk": return "Ďalšie 2 termíny"
        case "hu": return "Következő 2 időpont"
        default: return "Nächste 2 Termine"
        }
    }

    public var noMoreDatesInCalendar: String {
        switch langCode {
        case "en": return "No further dates in loaded calendar"
        case "sk": return "Žiadne ďalšie termíny v načítanom kalendári"
        case "hu": return "Nincs további időpont a betöltött naptárban"
        default: return "Keine weiteren Termine im geladenen Kalender"
        }
    }

    public var noPickupsOnDate: String {
        switch langCode {
        case "en": return "No pickups scheduled for this date."
        case "sk": return "Na tento deň nie je naplánovaný žiadny odvoz."
        case "hu": return "Erre a napra nincs tervezett szállítás."
        default: return "Keine Abholung an diesem Tag geplant."
        }
    }

    public var btnClose: String {
        switch langCode {
        case "en": return "Close"
        case "sk": return "Zavrieť"
        case "hu": return "Bezárás"
        default: return "Schließen"
        }
    }

    // MARK: - Settings
    public var settingsAddressesHeader: String {
        switch langCode {
        case "en": return "Addresses"
        case "sk": return "Adresy"
        case "hu": return "Címek"
        default: return "Adressen"
        }
    }

    public var settingsAddressActiveBadge: String {
        switch langCode {
        case "en": return "Active"
        case "sk": return "Aktívna"
        case "hu": return "Aktív"
        default: return "Aktiv"
        }
    }

    public var settingsAddAdditionalAddress: String {
        switch langCode {
        case "en": return "Add Additional Address"
        case "sk": return "Pridať ďalšiu adresu"
        case "hu": return "További cím hozzáadása"
        default: return "Weitere Adresse hinzufügen"
        }
    }

    public var settingsDeleteAddressConfirmTitle: String {
        switch langCode {
        case "en": return "Remove Address?"
        case "sk": return "Odstrániť adresu?"
        case "hu": return "Eltávolítja a címet?"
        default: return "Adresse entfernen?"
        }
    }

    public func settingsDeleteAddressConfirmBody(_ label: String) -> String {
        switch langCode {
        case "en": return "Remove \"\(label)\" and its waste configuration?"
        case "sk": return "Odstrániť „\(label)“ a jej nastavenia odpadu?"
        case "hu": return "Eltávolítja a(z) „\(label)” címet és a hozzá tartozó beállításokat?"
        default: return "„\(label)“ und die zugehörigen Einstellungen entfernen?"
        }
    }

    public var btnCancel: String {
        switch langCode {
        case "en": return "Cancel"
        case "sk": return "Zrušiť"
        case "hu": return "Mégse"
        default: return "Abbrechen"
        }
    }

    public var btnRemove: String {
        switch langCode {
        case "en": return "Remove"
        case "sk": return "Odstrániť"
        case "hu": return "Eltávolítás"
        default: return "Entfernen"
        }
    }

    public var settingsWasteHeader: String {
        switch langCode {
        case "en": return "Waste Types"
        case "sk": return "Druhy odpadu"
        case "hu": return "Hulladéktípusok"
        default: return "Abfallarten"
        }
    }

    public var settingsManageWaste: String {
        switch langCode {
        case "en": return "Manage Waste Categories"
        case "sk": return "Spravovať kategórie odpadu"
        case "hu": return "Hulladékkategóriák kezelése"
        default: return "Abfallkategorien verwalten"
        }
    }

    public func settingsManageWasteSubtitle(_ count: Int) -> String {
        switch langCode {
        case "en": return "& Frequency (\(count) selected)"
        case "sk": return "a intervaly (\(count) vybraných)"
        case "hu": return "és gyakoriság (\(count) kiválasztva)"
        default: return "und Intervall (\(count) ausgewählt)"
        }
    }

    public var settingsRemindersHeader: String {
        switch langCode {
        case "en": return "Reminders"
        case "sk": return "Pripomienky"
        case "hu": return "Emlékeztetők"
        default: return "Erinnerungen"
        }
    }

    public func settingsRemindersFor(_ address: String) -> String {
        switch langCode {
        case "en": return "Address: \(address)"
        case "sk": return "Adresa: \(address)"
        case "hu": return "Cím: \(address)"
        default: return "Adresse: \(address)"
        }
    }

    public var settingsRemindersPerAddressHint: String {
        switch langCode {
        case "en": return "Each address has its own reminders. To change another one, select it in the list above."
        case "sk": return "Každá adresa má vlastné pripomienky. Ak chcete zmeniť inú, vyberte ju v zozname vyššie."
        case "hu": return "Minden címnek saját emlékeztetői vannak. Egy másik cím módosításához válassza ki azt a fenti listában."
        default: return "Jede Adresse hat eigene Erinnerungen. Um eine andere zu ändern, wählen Sie sie oben in der Liste aus."
        }
    }

    public var settingsNoReminders: String {
        switch langCode {
        case "en": return "No reminders"
        case "sk": return "Bez pripomienok"
        case "hu": return "Nincs emlékeztető"
        default: return "Keine Erinnerungen"
        }
    }

    public func settingsReminderSummaryWeekly(_ day: String, _ time: String) -> String {
        switch langCode {
        case "en": return "Weekly: \(day), \(time)"
        case "sk": return "Týždenne: \(day), \(time)"
        case "hu": return "Hetente: \(day), \(time)"
        default: return "Wöchentlich: \(day), \(time)"
        }
    }

    public var settingsPerPickupTitle: String {
        switch langCode {
        case "en": return "Before scheduled pickup"
        case "sk": return "Pred plánovaným odvozom"
        case "hu": return "Tervezett szállítás előtt"
        default: return "Vor jeder Abholung"
        }
    }

    public var settingsRemindMe: String {
        switch langCode {
        case "en": return "Remind me"
        case "sk": return "Pripomenúť"
        case "hu": return "Emlékeztetés"
        default: return "Erinnern"
        }
    }

    public var settingsRemindSameDay: String {
        switch langCode {
        case "en": return "Same day"
        case "sk": return "V ten istý deň"
        case "hu": return "Aznap"
        default: return "Am selben Tag"
        }
    }

    public var settingsRemind1Day: String {
        switch langCode {
        case "en": return "1 day before"
        case "sk": return "1 deň vopred"
        case "hu": return "1 nappal előtte"
        default: return "1 Tag vorher"
        }
    }

    public var settingsRemind2Days: String {
        switch langCode {
        case "en": return "2 days before"
        case "sk": return "2 dni vopred"
        case "hu": return "2 nappal előtte"
        default: return "2 Tage vorher"
        }
    }

    public var settingsAtTime: String {
        switch langCode {
        case "en": return "At"
        case "sk": return "O"
        case "hu": return "Időpont"
        default: return "Um"
        }
    }

    public var settingsWeeklyTitle: String {
        switch langCode {
        case "en": return "Weekly summary"
        case "sk": return "Týždenný prehľad"
        case "hu": return "Heti összesítő"
        default: return "Wochenübersicht"
        }
    }

    public var settingsWeeklyDay: String {
        switch langCode {
        case "en": return "Day of week"
        case "sk": return "Deň v týždni"
        case "hu": return "A hét napja"
        default: return "Wochentag"
        }
    }

    public var btnSetupReminder: String {
        switch langCode {
        case "en": return "Setup Reminder"
        case "sk": return "Nastaviť pripomienku"
        case "hu": return "Emlékeztető beállítása"
        default: return "Erinnerung einrichten"
        }
    }

    public var btnRemoveReminders: String {
        switch langCode {
        case "en": return "Remove reminders for this address"
        case "sk": return "Odstrániť pripomienky pre túto adresu"
        case "hu": return "Emlékeztetők törlése ennél a címnél"
        default: return "Erinnerungen für diese Adresse löschen"
        }
    }

    public func reminderSavedConfirmation(_ address: String) -> String {
        switch langCode {
        case "en": return "Reminders saved: \(address)"
        case "sk": return "Pripomienky uložené: \(address)"
        case "hu": return "Emlékeztetők mentve: \(address)"
        default: return "Erinnerungen gespeichert: \(address)"
        }
    }

    public var reminderSameDayTooLate: String {
        switch langCode {
        case "en": return "Bins must be out by 06:00, so a same-day reminder has to be earlier."
        case "sk": return "Nádoby musia byť vonku do 06:00, preto musí pripomienka v ten istý deň prísť skôr."
        case "hu": return "A kukáknak 06:00-ig kint kell lenniük, ezért az aznapi emlékeztetőnek korábbinak kell lennie."
        default: return "Die Tonnen müssen bis 06:00 Uhr draußen sein, daher muss eine Erinnerung am selben Tag früher kommen."
        }
    }

    public func reminderDisabledConfirmation(_ address: String) -> String {
        switch langCode {
        case "en": return "Reminders turned off: \(address)"
        case "sk": return "Pripomienky vypnuté: \(address)"
        case "hu": return "Emlékeztetők kikapcsolva: \(address)"
        default: return "Erinnerungen deaktiviert: \(address)"
        }
    }

    public func remindersRemovedConfirmation(_ address: String) -> String {
        switch langCode {
        case "en": return "Reminders removed: \(address)"
        case "sk": return "Pripomienky odstránené: \(address)"
        case "hu": return "Emlékeztetők törölve: \(address)"
        default: return "Erinnerungen gelöscht: \(address)"
        }
    }

    public var reminderSelectAtLeastOneMode: String {
        switch langCode {
        case "en": return "Enable at least one reminder type (before pickup or weekly summary)."
        case "sk": return "Zapnite aspoň jeden typ pripomienky."
        case "hu": return "Kapcsoljon be legalább egy emlékeztetőtípust."
        default: return "Bitte mindestens eine Erinnerungsart aktivieren."
        }
    }

    public var notificationPermissionDenied: String {
        switch langCode {
        case "en": return "Notifications are blocked. Open Settings to allow pickup reminders."
        case "sk": return "Upozornenia sú zablokované. Povoľte ich v nastaveniach."
        case "hu": return "Az értesítések le vannak tiltva. Engedélyezze őket a beállításokban."
        default: return "Benachrichtigungen sind blockiert. Bitte in den Einstellungen erlauben."
        }
    }

    public var btnOpenSettings: String {
        switch langCode {
        case "en": return "Open Settings"
        case "sk": return "Otvoriť nastavenia"
        case "hu": return "Beállítások megnyitása"
        default: return "Einstellungen öffnen"
        }
    }

    public var settingsAppearanceHeader: String {
        switch langCode {
        case "en": return "Appearance"
        case "sk": return "Vzhľad"
        case "hu": return "Megjelenés"
        default: return "Erscheinungsbild"
        }
    }

    public var themeSystem: String {
        switch langCode {
        case "sk": return "Systém"
        case "hu": return "Rendszer"
        default: return "System"
        }
    }

    public var themeLight: String {
        switch langCode {
        case "en": return "Light"
        case "sk": return "Svetlý"
        case "hu": return "Világos"
        default: return "Hell"
        }
    }

    public var themeDark: String {
        switch langCode {
        case "en": return "Dark"
        case "sk": return "Tmavý"
        case "hu": return "Sötét"
        default: return "Dunkel"
        }
    }

    public var settingsLanguageHeader: String {
        switch langCode {
        case "en": return "Language"
        case "sk": return "Jazyk"
        case "hu": return "Nyelv"
        default: return "Sprache"
        }
    }

    public func languageDisplayName(_ lang: AppLanguage) -> String {
        switch lang {
        case .de, .system: return "Deutsch"
        case .en: return "English"
        case .sk: return "Slovenčina"
        case .hu: return "Magyar"
        }
    }

    public var settingsMoreInfoHeader: String {
        switch langCode {
        case "en": return "More information"
        case "sk": return "Ďalšie informácie"
        case "hu": return "További információk"
        default: return "Weitere Informationen"
        }
    }

    public var unofficialNotice: String {
        switch langCode {
        case "en": return "This is an unofficial app. It is not affiliated with or endorsed by GABL. The dates come from the calendars published by GABL. If in doubt, the information at www.gabl.gv.at applies."
        case "sk": return "Toto je neoficiálna aplikácia. Nie je prepojená s GABL ani ním podporovaná. Termíny pochádzajú z kalendárov, ktoré zverejnil GABL. V prípade pochybností platia informácie na www.gabl.gv.at."
        case "hu": return "Ez egy nem hivatalos alkalmazás. Nem áll kapcsolatban a GABL-lal, és a GABL nem támogatja. Az időpontok a GABL által közzétett naptárakból származnak. Kétség esetén a www.gabl.gv.at oldalon található adatok érvényesek."
        default: return "Dies ist eine inoffizielle App. Sie steht in keiner Verbindung zum GABL und wird nicht von ihm unterstützt. Die Termine stammen aus den vom GABL veröffentlichten Kalendern. Im Zweifel gelten die Angaben auf www.gabl.gv.at."
        }
    }

    public var settingsGablWebsite: String {
        switch langCode {
        case "en": return "Open GABL website"
        case "sk": return "Otvoriť webovú stránku GABL"
        case "hu": return "A GABL weboldalának megnyitása"
        default: return "GABL-Website öffnen"
        }
    }

    public func notifPickupTitle(_ formattedDate: String) -> String {
        switch langCode {
        case "en": return "Trash Pickup (\(formattedDate))"
        case "sk": return "Odvoz odpadu (\(formattedDate))"
        case "hu": return "Hulladékszállítás (\(formattedDate))"
        default: return "Müllabfuhr (\(formattedDate))"
        }
    }

    public var notifWeeklyTitle: String {
        switch langCode {
        case "en": return "Upcoming Pickups This Week"
        case "sk": return "Odvoz odpadu tento týždeň"
        case "hu": return "E heti hulladékszállítások"
        default: return "Müllabfuhr diese Woche"
        }
    }

    // MARK: - Date Formatting Helpers
    private func makeFormatter(_ pattern: String) -> DateFormatter {
        let df = DateFormatter()
        df.locale = locale
        df.timeZone = LocalDate.viennaTimeZone
        df.dateFormat = pattern
        return df
    }

    public func formatMonthYear(_ ym: YearMonth) -> String {
        let df = makeFormatter("LLLL yyyy")
        let raw = df.string(from: ym.atDay(1).toDateInVienna())
        return capitalizeFirst(raw)
    }

    public func formatFullDateHeader(_ date: LocalDate) -> String {
        let pattern: String
        switch langCode {
        case "de", "sk": pattern = "EEEE, d. MMMM yyyy"
        case "hu": pattern = "yyyy. MMMM d., EEEE"
        default: pattern = "EEEE, MMMM d, yyyy"
        }
        return capitalizeFirst(makeFormatter(pattern).string(from: date.toDateInVienna()))
    }

    public func formatNextScheduledDate(_ date: LocalDate) -> String {
        let pattern: String
        switch langCode {
        case "de", "sk": pattern = "EEEE, d. MMM yyyy"
        case "hu": pattern = "yyyy. MMM d., EEEE"
        default: pattern = "EEEE, MMM d, yyyy"
        }
        return capitalizeFirst(makeFormatter(pattern).string(from: date.toDateInVienna()))
    }

    public func formatShortDate(_ date: LocalDate) -> String {
        let pattern: String
        switch langCode {
        case "de", "sk": pattern = "d. MMM"
        case "hu": pattern = "MMM d."
        default: pattern = "MMM d"
        }
        return makeFormatter(pattern).string(from: date.toDateInVienna())
    }

    public func formatFullShortDate(_ date: LocalDate) -> String {
        let pattern: String
        switch langCode {
        case "de", "sk": pattern = "EEE, d. MMM"
        case "hu": pattern = "MMM d., EEE"
        default: pattern = "EEE, MMM d"
        }
        return makeFormatter(pattern).string(from: date.toDateInVienna())
    }

    public var weekdayHeadersMondayFirst: [String] {
        let df = DateFormatter()
        df.locale = locale
        // veryShortStandaloneWeekdaySymbols is [Sun, Mon, Tue, Wed, Thu, Fri, Sat]
        let syms = df.veryShortStandaloneWeekdaySymbols ?? ["S", "M", "T", "W", "T", "F", "S"]
        guard syms.count == 7 else { return ["M", "T", "W", "T", "F", "S", "S"] }
        return Array(syms[1...6]) + [syms[0]]
    }

    public func fullWeekdayName(isoDay: Int) -> String {
        let df = DateFormatter()
        df.locale = locale
        let syms = df.standaloneWeekdaySymbols ?? ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let idx = (isoDay == 7) ? 0 : max(0, min(6, isoDay))
        return capitalizeFirst(syms[idx])
    }

    public func shortWeekdayName(isoDay: Int) -> String {
        let df = DateFormatter()
        df.locale = locale
        let syms = df.shortStandaloneWeekdaySymbols ?? ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let idx = (isoDay == 7) ? 0 : max(0, min(6, isoDay))
        return capitalizeFirst(syms[idx])
    }

    private func capitalizeFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return String(first).uppercased(with: locale) + text.dropFirst()
    }
}
