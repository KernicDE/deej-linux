# di-tui auf deej Slider 4 legen — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `di-tui` wird in der deej-Konfiguration Slider 4 hinzugefügt, damit dessen Lautstärke über den Hardware-Slider geregelt wird.

**Architecture:** Reine Konfigurationsänderung in zwei `config.yaml`-Dateien (aktive Config und Repo-Quelle). Kein Code, keine neue Dateien.

**Tech Stack:** YAML, systemd user service, PipeWire/PulseAudio.

---

### Task 1: Backup der Konfigurationsdateien

**Files:**
- Read: `~/deej/config.yaml`
- Read: `~/Development/deej-linux/config.yaml`
- Create: `~/deej/config.yaml.bak.<timestamp>`
- Create: `~/Development/deej-linux/config.yaml.bak.<timestamp>`

- [ ] **Step 1: Backup der aktiven Config erstellen**

Run:
```bash
cp ~/deej/config.yaml ~/deej/config.yaml.bak.$(date +%Y%m%d_%H%M%S)
```

- [ ] **Step 2: Backup der Repo-Config erstellen**

Run:
```bash
cp ~/Development/deej-linux/config.yaml ~/Development/deej-linux/config.yaml.bak.$(date +%Y%m%d_%H%M%S)
```

---

### Task 2: `di-tui` zu Slider 4 hinzufügen

**Files:**
- Modify: `~/deej/config.yaml`
- Modify: `~/Development/deej-linux/config.yaml`

- [ ] **Step 1: Aktive Config anpassen**

Füge in `~/deej/config.yaml` unter `slider_mapping:` im Block für Slider `4` die Zeile `- di-tui` hinzu.

Vorher:
```yaml
  4:
    - steamwebhelper
    - gameoverlayui
    - steamerrorreporter
    - pressure-vessel
    - proton
    - wine
    - wine64
    - wine64-preloader
    - wine-preloader
    - wineserver
    - explorer.exe
```

Nachher:
```yaml
  4:
    - di-tui
    - steamwebhelper
    - gameoverlayui
    - steamerrorreporter
    - pressure-vessel
    - proton
    - wine
    - wine64
    - wine64-preloader
    - wine-preloader
    - wineserver
    - explorer.exe
```

- [ ] **Step 2: Repo-Config anpassen**

Gleiche Änderung in `~/Development/deej-linux/config.yaml` vornehmen.

- [ ] **Step 3: YAML-Syntax prüfen**

Run:
```bash
python3 -c "import yaml; yaml.safe_load(open('~/deej/config.yaml'))" && echo "OK"
python3 -c "import yaml; yaml.safe_load(open('~/Development/deej-linux/config.yaml'))" && echo "OK"
```

Expected: `OK` für beide Dateien.

---

### Task 3: deej neu starten

**Files:**
- None

- [ ] **Step 1: deej.service neu starten**

Run:
```bash
systemctl --user restart deej.service
```

- [ ] **Step 2: Status prüfen**

Run:
```bash
systemctl --user status deej.service --no-pager
```

Expected: Service läuft ohne Fehler (`Active: active (running)`).

---

### Task 4: Funktionstest

**Files:**
- None

- [ ] **Step 1: di-tui starten und Audio abspielen**

Run:
```bash
di-tui --username <user> --password <pass>
```

- [ ] **Step 2: Slider 4 bewegen**

Bewege den physischen Slider 4. Die Lautstärke der `di-tui`-Audio-Session sollte sich ändern.

- [ ] **Step 3: PipeWire-Session verifizieren**

Run:
```bash
pw-cli ls Node | grep -i "di-tui" -A 5
```

Expected: `di-tui` erscheint als aktive Audio-Node.

---

## Rollback

Falls etwas schiefgeht:
```bash
cp ~/deej/config.yaml.bak.<timestamp> ~/deej/config.yaml
systemctl --user restart deej.service
```
