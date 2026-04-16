# Jeu Libre Gaming Race 3D — Design Spec

**Date :** 2026-04-15
**Licence :** AGPLv3 (code et assets)
**Moteur :** Godot 4.4+
**Plateformes :** Linux (primaire), Windows, macOS

## Vision

Jeu de course automobile simulation 3D, inspiré Gran Turismo. Physique réaliste (Pacejka), mode carrière complet, météo dynamique, dégâts mécaniques, multijoueur futur. Projet 100% libre.

## Architecture Projet

```
jeu_libre_gaming_race_3d/
├── project.godot
├── src/
│   ├── vehicles/              # Physique véhicule, modèle dynamique
│   ├── tracks/                # Circuits, checkpoints, IA trajectoire
│   ├── ai/                    # Adversaires IA (comportement course)
│   ├── career/                # Mode carrière, progression, garage
│   ├── ui/                    # Menus, HUD, classements
│   ├── weather/               # Météo dynamique, cycle jour/nuit
│   ├── damage/                # Système de dégâts visuels/mécaniques
│   ├── audio/                 # Moteur sonore, effets
│   └── network/               # Multijoueur (phase ultérieure)
├── assets/
│   ├── models/                # Voitures, décors (.glb/.gltf)
│   ├── textures/              # PBR textures
│   ├── sounds/                # SFX, moteur, ambiance
│   └── music/                 # Musique libre
├── addons/                    # Plugins Godot custom
├── gdextension/               # Modules C++ perf-critiques
│   └── vehicle_physics/       # Modèle pneu Pacejka, suspension
├── docs/                      # Documentation, specs
└── tests/                     # Tests unitaires GDScript
```

**Principe :** GDScript pour gameplay, UI, IA. C++ via GDExtension uniquement pour physique véhicule (Pacejka, suspension, forces — cœur simulation tournant à 120+ Hz).

## Phases de Développement

1. **Proto** — 1 voiture, 1 circuit plat, physique réaliste, chrono
2. **Alpha** — 3 voitures, 3 circuits, IA adversaires, HUD complet
3. **Beta** — garage/réglages, dégâts, météo, carrière basique
4. **v1.0** — contenu complet (5+ voitures/circuits), polish, multijoueur

## 1. Physique Véhicule

### Couche 1 — Modèle de Pneu (C++ GDExtension)

- Formule Pacejka "Magic Formula" — standard industrie simulation grip
- Calcule force latérale/longitudinale en fonction de : angle de dérive, charge verticale, glissement
- Tourne à 120 Hz (physics tick Godot configurable) pour stabilité

### Couche 2 — Dynamique Véhicule (C++ GDExtension)

- Modèle suspension (ressort/amortisseur par roue)
- Transfert de masse (accélération, freinage, virage)
- Différentiel (ouvert, limité, verrouillé)
- Boîte de vitesses (auto + manuelle séquentielle)
- Aérodynamique basique (traînée, appui)

### Couche 3 — Contrôle & Feedback (GDScript)

- Input joueur → steering, throttle, brake
- Assists configurables (ABS, traction control, stabilité)
- Force feedback (si gamepad compatible)
- Télémétrie temps réel (debug overlay)

### Données Véhicule

Fichiers `.tres` (ressources Godot) — chaque voiture = un fichier de config :

```
mass = 1350.0
engine_torque_curve = [...]
gear_ratios = [3.4, 2.5, 1.8, 1.3, 1.0, 0.75]
tire_pacejka_B = 10.0
tire_pacejka_C = 1.9
suspension_stiffness = 45000.0
```

Le joueur modifie ces paramètres dans le garage.

## 2. Circuits & IA

### Circuits

- Modélisés dans Blender → export `.glb` → import Godot
- Chaque circuit = 3 couches :
  - **Mesh visuel** — rendu PBR (asphalte, bordures, décors)
  - **Mesh collision** — simplifié, avec matériaux surface (asphalte, herbe, gravier, sable) affectant grip
  - **Données course** — spline centrale (racing line), checkpoints, positions départ, zones DRS/pit
- Surfaces multiples : chaque matériau physique a ses coefficients de friction

### IA Adversaires

- Basée sur racing line + state machine :
  - Chaque circuit a 1-3 racing lines précalculées (optimale, défensive, agressive)
  - IA suit la line avec correction PID (steering)
  - States : `FOLLOW_LINE`, `OVERTAKE`, `DEFEND`, `PIT`, `AVOID_CRASH`
- Niveaux de difficulté : modifient précision PID, line choisie, agressivité freinage
- IA utilise le même modèle physique que le joueur — pas de triche
- Chaque pilote IA a une "personnalité" (agressivité, consistance, gestion pneus)

### Système de Checkpoints

- Spline fermée divisée en segments
- Détecte position de chaque véhicule sur la spline → classement temps réel
- Détecte coupure circuit (anti-triche)

## 3. Météo, Dégâts & Cycle Jour/Nuit

### Météo Dynamique

- États : `CLEAR`, `CLOUDY`, `LIGHT_RAIN`, `HEAVY_RAIN`, `FOG`
- Transitions graduelles pendant la course
- Impact gameplay :
  - Pluie → coefficients Pacejka modifiés, aquaplaning possible
  - Brouillard → visibilité réduite, IA aussi affectée
  - Accumulation eau sur piste → trajectoire sèche vs mouillée
- Choix pneus stratégique : slick, intermédiaire, pluie
- Rendu : particules pluie, shader sol mouillé (screen-space reflections), skybox dynamique

### Dégâts

- **Visuels** : déformation mesh progressif aux points d'impact (vertex displacement)
- **Mécaniques** : chaque composant a des HP
  - Moteur → perte puissance
  - Suspension → altère géométrie roue, handling dégradé
  - Aéro → perte appui
  - Radiateur → surchauffe progressive
  - Direction → jeu dans le volant
- Collisions calculées via forces d'impact → seuils de dégâts par composant
- Réparable en pit stop (mode carrière)

### Cycle Jour/Nuit

- `DirectionalLight3D` qui tourne → soleil/lune
- Éclairage piste : phares voiture + lampadaires circuit
- `WorldEnvironment` transitions : exposition, ambient, fog color
- Courses configurables : départ aube → arrivée nuit, nuit complète, jour fixe

## 4. Mode Carrière & Garage

### Mode Carrière

- Progression par championnats en tiers :
  - **Tier 1** — Citadines/compactes, circuits courts (accès direct)
  - **Tier 2** — Sportives, circuits moyens (débloqué par résultats T1)
  - **Tier 3** — GT/Supercars, circuits longs (débloqué par résultats T2)
  - **Tier 4** — Prototypes/F1-like, circuits légendaires (endgame)
- Chaque championnat = 4-6 courses, points cumulés
- Crédits gagnés par course (position + objectifs bonus) → acheter voitures, upgrades
- Permis optionnels : épreuves spéciales (freinage, dérapage contrôlé, chrono) débloquant contenu bonus
- Sauvegarde : fichier JSON local

### Garage

- Vue 3D voiture rotative
- Onglets réglages :
  - **Suspension** — hauteur, raideur, amortissement (avant/arrière)
  - **Transmission** — rapports de boîte, type différentiel
  - **Freins** — répartition avant/arrière, force
  - **Aéro** — angle aileron (appui vs traînée)
  - **Pneus** — composé (soft/medium/hard/pluie), pression
- Chaque réglage modifie directement les `.tres` du véhicule
- Comparaison : overlay télémétrie avant/après réglage
- Upgrades : moteur, turbo, échappement, freins → modifient courbes performance

## 5. UI/HUD & Audio

### HUD en Course

- Tachymètre/compteur vitesse (analogique ou digital, configurable)
- Compte-tours avec zone rouge
- Indicateur rapport de vitesse
- Mini-carte circuit + positions adversaires
- Classement temps réel (position, écarts)
- Chrono (tour actuel, meilleur tour, écart)
- Indicateurs état : pneus (usure + température), carburant, dégâts
- Rétroviseur (viewport secondaire)

### Menus

- Menu principal → Solo / Carrière / Options / Quitter
- Sélection course : circuit, conditions météo, nb tours, grille
- Pré-course : choix voiture, garage/réglages, choix pneus
- Post-course : classement final, crédits gagnés, replay (stretch goal)
- Options : graphismes, audio, contrôles (clavier/gamepad remappable)

### Audio

- **Moteur** : samples multi-RPM mixés dynamiquement (pitch + volume = f(RPM, charge))
- **Pneus** : crissement proportionnel à l'angle de dérive
- **Environnement** : vent, pluie, foule
- **Impacts** : collisions, débris
- **UI** : sons menu, notifications
- Musique : uniquement dans les menus (pas en course)
- Assets audio libres : Freesound.org (CC0), OpenGameArt

## 6. Multijoueur (Phase Ultérieure)

### Architecture Réseau

- Client-serveur autoritatif — serveur fait foi pour la physique, anti-triche natif
- Protocole ENet (intégré Godot) — UDP fiable, faible latence
- Serveur dédié headless (même binaire Godot, sans rendu)

### Préparation dès la v1

- Toute logique gameplay via un GameState centralisé
- Input joueur découplé de la physique → facile à sérialiser/envoyer
- Système de tick déterministe pour la physique (fixed timestep strict)
- Identifiants uniques par entité (véhicule, checkpoint, événement)

### Implémentation Future

- Lobby + matchmaking (serveur web simple, REST API)
- 2-16 joueurs par course
- Interpolation + prédiction côté client
- Synchronisation : positions, inputs, état dégâts, météo
- Voice chat optionnel (Opus codec)
- Mode spectateur

## 7. Stack Technique

| Composant | Technologie | Licence |
|---|---|---|
| Moteur | Godot 4.4+ | MIT |
| Gameplay/UI/IA | GDScript | — |
| Physique véhicule | C++ via GDExtension | AGPLv3 |
| Modélisation 3D | Blender | GPL |
| Format assets 3D | glTF 2.0 (.glb) | Ouvert |
| Textures | PBR (albedo, normal, roughness, metallic) | — |
| Audio | Freesound (CC0), OpenGameArt | CC0/CC-BY |
| Versioning | Git + Git LFS (assets binaires) | — |
| CI/CD | GitHub Actions — export Godot headless | — |
| Tests | GdUnit4 | MIT |
| Build cross-platform | Godot export templates (Linux, Windows, macOS) | MIT |
| Documentation | Markdown dans docs/ | — |

### Git LFS

Configuré dès le départ pour `.glb`, `.wav`, `.ogg`, `.png` volumineux.

### CI Pipeline

1. Lint GDScript (gdtoolkit)
2. Tests unitaires (GdUnit4)
3. Build export Linux/Windows/macOS
4. Releases automatiques (tags git)
