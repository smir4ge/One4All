-- One4All Localization (German)
local addonName, addon = ...
addon.L = addon.L or {}
local L = addon.L

L["One4All"] = "One4All"
L["Configuration"] = "Konfiguration"
L["Reset to defaults"] = "Auf Standardwerte zurücksetzen"
L["Are you sure you want to reset all settings?"] = "Möchtest du wirklich alle Einstellungen zurücksetzen?"

-- Tabs
L["Nameplates"] = "Namensplaketten"
L["Aggro Thresholds"] = "Aggro-Schwellen"
L["General"] = "Allgemein"
L["Profiles"] = "Profile"
L["Castbars"] = "Zauberleisten"

-- Nameplates Tab
L["Display"] = "Anzeige"
L["Show Aggro Percent"] = "Aggro-Prozent anzeigen"
L["Show Aggro Percent Tooltip"] = "Zeigt den aktuellen Aggro-Wert in Prozent über der Namensplakette an"
L["Show Health Numbers"] = "Lebenspunkte als Zahlen anzeigen"
L["Show Health Numbers Tooltip"] = "Zeigt aktuelle/maximale Lebenspunkte als formatierte Zahlen (z.B. 1.2M / 5.0M)"
L["Show Health Percent"] = "Lebenspunkte als Prozent anzeigen"
L["Show Health Percent Tooltip"] = "Zeigt die Lebenspunkte zusätzlich als Prozentwert in Klammern (z.B. (24%))"
L["Stack Nameplates in Combat"] = "Namensplaketten im Kampf stapeln"
L["Stack Nameplates Tooltip"] = "Stapelt alle gegnerischen Namensplaketten im Kampf vertikal übereinander (nicht überlappend, klickbar)"
L["Stack Offset"] = "Stapel-Abstand (Pixel)"
L["Stack Offset Tooltip"] = "Vertikaler Abstand zwischen gestapelten Namensplaketten"
L["Appearance"] = "Erscheinungsbild"
L["Font"] = "Schriftart"
L["Font Tooltip"] = "Schriftart für die Zusatztexte auf Namensplaketten"
L["Aggro Text Color"] = "Aggro-Text Farbe (Standard)"
L["Aggro Text Color Tooltip"] = "Standardfarbe für Aggro-Text wenn keine Bedrohung vorliegt"
L["Health Text Color"] = "Lebenspunkte-Text Farbe"
L["Health Text Color Tooltip"] = "Farbe für die Lebenspunkte-Anzeige"
L["Behavior"] = "Verhalten"
L["Only In Combat"] = "Nur im Kampf anzeigen"
L["Only In Combat Tooltip"] = "Blendet die Zusatzinformationen außerhalb des Kampfes aus"
L["Click Through"] = "Namensplaketten klickbar machen"
L["Click Through Tooltip"] = "Macht gestapelte Namensplaketten klickbar (Linksklick = Ziel auswählen)"
L["Show On Friendly"] = "Auch bei freundlichen Einheiten anzeigen"
L["Show On Friendly Tooltip"] = "Aktiviert die Anzeigen auch für freundliche Namensplaketten (Standard: nur Gegner)"

-- Aggro Tab
L["Low Threshold"] = "Niedriger Schwellenwert (%)"
L["Low Threshold Tooltip"] = "Ab diesem Wert wechselt die Farbe von Grün zu Gelb"
L["High Threshold"] = "Hoher Schwellenwert (%)"
L["High Threshold Tooltip"] = "Ab diesem Wert wechselt die Farbe von Gelb zu Rot"
L["Color Low"] = "Farbe: Niedrig (Sicher)"
L["Color Low Tooltip"] = "Farbe wenn Aggro unter niedrigem Schwellenwert"
L["Color Medium"] = "Farbe: Mittel (Warnung)"
L["Color Medium Tooltip"] = "Farbe wenn Aggro zwischen niedrigem und hohem Schwellenwert"
L["Color High"] = "Farbe: Hoch (Gefahr)"
L["Color High Tooltip"] = "Farbe wenn Aggro über hohem Schwellenwert"
L["Preview"] = "Vorschau"

-- General Tab
L["Enable Addon"] = "Addon aktivieren"
L["Enable Addon Tooltip"] = "Schaltet das gesamte Addon ein/aus"
L["Debug Mode"] = "Debug-Modus"
L["Debug Mode Tooltip"] = "Zeigt Debug-Informationen im Chat-Fenster an"
L["Lock Nameplates"] = "Namensplaketten Position sperren"
L["Lock Nameplates Tooltip"] = "Verhindert versehentliches Verschieben der Namensplaketten"
L["Reset Settings"] = "Auf Standardwerte zurücksetzen"
L["Version Info"] = "One4All v%s | WoW Forever / Classic Era"

-- Profiles Tab
L["Current Profile"] = "Aktuelles Profil: %s"
L["New Profile"] = "Neues Profil erstellen"
L["Profile Name"] = "Profilname"
L["Create"] = "Erstellen"
L["Available Profiles"] = "Verfügbare Profile"
L["Switch Profile"] = "Profil wechseln"
L["Delete Profile"] = "Profil löschen"
L["Delete Profile Confirm"] = "Profil '%s' wirklich löschen?"
L["Cannot Delete Default"] = "Das Standardprofil kann nicht gelöscht werden."
L["Profile Created"] = "Profil '%s' erstellt."
L["Profile Switched"] = "Profil gewechselt zu: %s"
L["Profile Deleted"] = "Profil '%s' gelöscht."
L["Profile Exists"] = "Profil '%s' existiert bereits."

-- Castbars Tab
L["Enable Castbars"] = "Zauberleisten aktivieren"
L["Enable Castbars Tooltip"] = "Zeigt Zauberleisten auf Namensplaketten an"
L["Castbar Height"] = "Zauberleisten Höhe"
L["Castbar Height Tooltip"] = "Höhe der Zauberleisten in Pixeln"
L["Castbar Width"] = "Zauberleisten Breite"
L["Castbar Width Tooltip"] = "Breite der Zauberleisten in Pixeln (0 = automatische Breite)"
L["Castbar Position"] = "Zauberleisten Position"
L["Castbar Position Tooltip"] = "Position der Zauberleiste relativ zur Namensplakette"
L["Show Cast Time"] = "Zauberzeit anzeigen"
L["Show Cast Time Tooltip"] = "Zeigt die verbleibende/gesamte Zauberzeit an"
L["Show Spell Icon"] = "Zaubersymbol anzeigen"
L["Show Spell Icon Tooltip"] = "Zeigt das Symbol des Zaubers auf der Leiste an"
L["Show Shield Icon"] = "Unterbrechungs-Symbol anzeigen"
L["Show Shield Icon Tooltip"] = "Zeigt ein Schild-Symbol bei nicht-unterbrechbaren Zaubern an"
L["Castbar Colors"] = "Zauberleisten Farben"
L["Color Casting"] = "Farbe: Wird gewirkt"
L["Color Casting Tooltip"] = "Farbe für normale Zauber"
L["Color Channeling"] = "Farbe: Kanalisiert"
L["Color Channeling Tooltip"] = "Farbe für kanalisierte Zauber"
L["Color Uninterruptible"] = "Farbe: Nicht unterbrechbar"
L["Color Uninterruptible Tooltip"] = "Farbe für nicht-unterbrechbare Zauber"
L["Castbar Font"] = "Zauberleisten Schriftart"
L["Castbar Font Tooltip"] = "Schriftart für Zauberleisten-Texte"
L["Castbar Texture"] = "Zauberleisten Textur"
L["Castbar Texture Tooltip"] = "Textur für die Zauberleisten"
L["Hide Blizzard Castbars"] = "Standard-Zauberleisten ausblenden"
L["Hide Blizzard Castbars Tooltip"] = "Blendet die Standard-Zauberleisten von WoW aus"

-- Castbar Positions
L["Below Nameplate"] = "Unter Namensplakette"
L["Above Nameplate"] = "Über Namensplakette"
L["Attached"] = "An Namensplakette angehängt"

-- Commands
L["Slash Help"] = "Befehle:"
L["Slash Config"] = "  /one4all          - Konfiguration öffnen/schließen"
L["Slash Reset"] = "  /one4all reset    - Alle Einstellungen zurücksetzen"

-- Misc
L["Enabled"] = "Aktiviert"
L["Disabled"] = "Deaktiviert"
L["Active"] = "(aktiv)"
L["Default"] = "Standard"
L["Yes"] = "Ja"
L["No"] = "Nein"
L["Close"] = "Schließen"
L["Cancel"] = "Abbrechen"
L["OK"] = "OK"

-- Set locale
addon.locale = GetLocale()
if addon.locale == "deDE" then
    addon.GetLocaleString = function(key)
        return L[key] or key
    end
else
    addon.GetLocaleString = function(key)
        return L[key] or key
    end
end