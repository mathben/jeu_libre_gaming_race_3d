# Libre Racing 3D

Jeu de course automobile simulation 3D open-source, inspiré Gran Turismo. Physique réaliste (Pacejka), mode carrière, météo dynamique, dégâts mécaniques.

**Licence :** AGPLv3

## Technologies

- **Moteur :** Godot 4.4 (MIT)
- **Gameplay :** GDScript
- **Physique véhicule :** C++ via GDExtension (Pacejka Magic Formula, 120 Hz)
- **Plateformes :** Linux, Windows, macOS

## Installation

```bash
# Cloner le projet
git clone --recurse-submodules https://github.com/<user>/jeu_libre_gaming_race_3d.git
cd jeu_libre_gaming_race_3d

# Installer les dépendances (venv Python + scons + Godot 4.4)
./install.sh

# Compiler le module physique C++
./build.sh
```

## Lancer le jeu

```bash
# Éditeur Godot
./bin/godot --editor --path .

# Jeu directement
./bin/godot --path .
```

## Contrôles

| Touche | Action |
|--------|--------|
| W | Accélérer |
| S | Freiner |
| A / D | Tourner gauche / droite |
| E | Monter un rapport |
| Q | Descendre un rapport |
| C | Changer de caméra |
| F3 | Télémétrie debug |

## Structure du projet

```
├── gdextension/       # Physique véhicule C++ (Pacejka, suspension, dynamique)
│   ├── src/           # Sources C++ (tire_model, wheel, vehicle_body)
│   └── tests/         # Tests unitaires C++ (doctest)
├── src/
│   ├── vehicles/      # Contrôleur véhicule, config, scène
│   ├── tracks/        # Circuit, checkpoints, chronométrage
│   ├── ui/            # HUD, menu, télémétrie
│   └── camera/        # Caméra poursuite et cockpit
├── scenes/            # Scène de course assemblée
├── resources/         # Ressources Godot (config véhicule)
├── assets/            # Modèles 3D, textures, sons (Git LFS)
└── docs/              # Specs et plans d'implémentation
```

## Feuille de route

- **v0.1 Proto** — 1 voiture, 1 circuit, physique Pacejka, chrono *(actuel)*
- **v0.2 Alpha** — 3 voitures, 3 circuits, IA adversaires, HUD complet
- **v0.3 Beta** — Garage/réglages, dégâts, météo dynamique, carrière
- **v1.0** — Contenu complet, multijoueur en ligne

## Contribuer

Le projet est sous AGPLv3. Les contributions sont les bienvenues — ouvrez une issue ou un PR.
