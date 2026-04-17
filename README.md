# Libre Racing 3D

Jeu de course automobile simulation 3D open-source, inspiré Gran Turismo. Physique portée de Speed Dreams (Pacejka), 8 voitures, 3 circuits, IA adversaires, météo dynamique.

**Licence :** AGPLv3

## Technologies

- **Moteur :** Godot 4.4 (MIT)
- **Gameplay :** GDScript (59 scripts)
- **Physique véhicule :** C++ via GDExtension — Pacejka + load sensitivity, 120 Hz
- **Physique source :** Port de Speed Dreams simuv5 (GPL)
- **Plateformes :** Linux, Windows, macOS

## Installation

```bash
git clone --recurse-submodules https://github.com/<user>/jeu_libre_gaming_race_3d.git
cd jeu_libre_gaming_race_3d

# Installer (venv Python + scons + Godot 4.4)
./install.sh

# Compiler le module physique C++
./build.sh

# Lancer
./bin/godot --path .
```

## Features

### Voitures
8 véhicules de 90 ch à 1000 ch avec couleurs métalliques uniques :
- Urbana 110 (citadine), Strada RS (berline), Veloce GT (GT)
- Furio 500 (supercar), Apex Proto (prototype)
- Nemesis GT3 (GT course), Vortex RS (hypercar V10)
- **Turismo EV** (hypercar électrique 1000 ch, 8 vitesses)

### Circuits
- **Ovale Test** — 2 lignes droites, 2 virages, avec IA et décors
- **Circuit Serpent** — S-curves et épingle, virages techniques
- **Circuit Colline** — Figure-8, virages larges et rapides
- **Circuit Côtier** — Long circuit rapide avec chicane et vue mer

### Physique (Speed Dreams)
- Pneus Pacejka Magic Formula avec load sensitivity
- Suspension 2-stage damper (bump/rebound asymétrique)
- Anti-roll bar (ARB) par essieu
- Différentiel à glissement limité (LSD)
- Traction control, rolling resistance, self-aligning torque
- Voir [docs/physics.md](docs/physics.md) pour détails complets

### Modes de jeu
- **Course Rapide** — 1-20 tours contre 3 IA, difficulté réglable
- **Championnat** — 4 courses sur tous les circuits, système de points (25/18/15/12)
- **Time Trial** — Solo chrono, ghost car du meilleur tour

### Gameplay
- Countdown 3-2-1-GO avec grille de départ
- 3 adversaires IA avec personnalités (agressivité, consistance)
- Difficulté IA : Facile / Normal / Difficile
- Nitro boost (N/Space) avec barre de charge
- Ghost car du meilleur tour
- Records sauvegardés par circuit
- Garage complet (7 onglets, 20+ paramètres, barres de stats)
- Pit stop pour réparer les dégâts
- Système de dégâts (moteur, grip, direction)
- Marche arrière automatique, reset voiture (X)
- Météo : pluie (5/F5) réduit le grip de 45%
- Sélecteur de couleur carrosserie

### HUD
- Speedomètre à aiguille + digital
- Tachymètre avec couleur RPM (vert/jaune/rouge)
- Mini-carte avec position voiture
- Leaderboard live (position de chaque voiture)
- Flèche directionnelle vers le prochain checkpoint
- Compteur de tours, chrono, meilleur tour, delta temps
- Barre de nitro
- Indicateur de rapport (flash rouge au redline)
- Notifications : nouveau tour, dernier tour, meilleur tour, mauvais sens
- Barre de dégâts (vert/jaune/rouge)
- Chrono 0-100 / 0-200 km/h automatique

### Audio
- Son moteur procédural (pitch = RPM)
- Crissement de pneus (glissement latéral)
- Son de vent (vitesse)
- Impact collision (métallique)

### Visuel
- Voiture CSG : capot, cabine vitrée, aileron arrière
- Phares avant + feux arrière rouges
- Particules : échappement, poussière hors-piste, étincelles collision, pluie
- Traces de pneus au sol
- Kerbs rouge/blanc + ligne de départ damier
- Arbres et barrières en béton
- Ciel bleu avec éclairage ambiant
- Caméra dynamique (FOV, pull-back, shake à haute vitesse)
- Pit stop orange avec marquage "PIT"
- Dégâts visuels : carrosserie noircit progressivement

## Contrôles

| Clavier | Manette | Action |
|---------|---------|--------|
| W | RT | Accélérer |
| S | LT | Freiner / Marche arrière |
| A / D | Stick L | Direction |
| E / Q | RB / LB | Monter / Descendre rapport |
| N / Space | A | Nitro boost |
| C | Y | Changer de caméra |
| U / I | — | Orbiter / Reset caméra |
| X | — | Remettre voiture sur piste |
| T / F3 | — | Telemetry + graphique vitesse |
| R | — | Reset chrono |
| 5 / F5 | — | Pluie on/off |
| H / F1 | — | Aide contrôles |
| P / ESC | — | Pause |

## Structure

```
├── gdextension/          # Physique C++ (tire, suspension, wheel, vehicle, diff)
├── src/
│   ├── ai/               # IA adversaires (waypoints, comportement)
│   ├── audio/            # Son moteur, pneus, vent, collision
│   ├── camera/           # Chase camera, hood camera
│   ├── tracks/           # 3 circuits, kerbs, scenery, checkpoints, météo
│   ├── ui/               # HUD, menus, garage, telemetry, speedomètre, minimap, options
│   ├── vehicles/         # Contrôleur, ghost, dégâts, particules, phares
│   └── weather/          # Système météo (pluie)
├── scenes/               # Scène de course
├── resources/            # VehicleConfig
├── docs/                 # Specs, plans, physics.md
└── tests/                # Tests GdUnit4
```

## Feuille de route

- **v0.1 Proto** — Physique de base, 1 voiture, 1 circuit ✅
- **v0.2 Alpha** — 8 voitures, 3 circuits, IA, HUD complet ✅
- **v0.3 Beta** — Garage, dégâts, championnat, options ✅ *(actuel)*
- **v0.4** — Vrais modèles 3D (Blender), splitscreen local
- **v1.0** — Contenu complet, multijoueur en ligne

## Contribuer

Projet sous AGPLv3. Contributions bienvenues — ouvrez une issue ou un PR.
