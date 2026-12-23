-- =============================================================================
-- Brigi+ Scan — Données initiales (seed idempotent, EB-06)
-- AUCUN mot de passe ni clé secrète ne doit figurer dans ce fichier.
-- =============================================================================

-- 1. Catalogue des 3 drones (§4.1)
-- Note : valeurs de Sparrow S4 provisoires (non visibles dans la vidéo).
-- Note : valeurs de Condor X8 (45 min, 50 km/h, 61 MP) à confirmer si besoin.
insert into public.drones (id, name, label, description, endurance_min, speed_kmh, camera_mp, rotors, active)
values
  (
    'sparrow-s4',
    'Sparrow S4',
    'Léger',
    'Compact et agile pour le repérage rapide des petites parcelles.',
    28,
    72,
    24,
    4,
    true
  ),
  (
    'kestrel-h6',
    'Kestrel H6',
    'Équilibré',
    'Six rotors et un capteur multispectral polyvalent.',
    38,
    64,
    48,
    6,
    true
  ),
  (
    'condor-x8',
    'Condor X8',
    'Grandes fermes',
    'Cartographie des exploitations entières en un seul vol.',
    45,
    50,
    61,
    8,
    true
  )
on conflict (id) do update set
  name = excluded.name,
  label = excluded.label,
  description = excluded.description,
  endurance_min = excluded.endurance_min,
  speed_kmh = excluded.speed_kmh,
  camera_mp = excluded.camera_mp,
  rotors = excluded.rotors,
  active = excluded.active;

-- 2. Ferme par défaut avec la parcelle North Wheat (§4.4)
insert into public.farms (id, name, config)
values (
  'default-farm',
  'Ferme Brigi+ Nord',
  '{
    "helipad": { "x": 0.16, "y": 0.80, "radius": 0.055 },
    "pond": { "x": 0.78, "y": 0.74, "rx": 0.11, "ry": 0.07 },
    "paths": [
      [ { "x": 0.16, "y": 0.80 }, { "x": 0.50, "y": 0.62 }, { "x": 0.50, "y": 0.25 } ],
      [ { "x": 0.18, "y": 0.56 }, { "x": 0.82, "y": 0.56 } ]
    ],
    "trees": [
      { "x": 0.08, "y": 0.22, "scale": 1.0 },
      { "x": 0.11, "y": 0.42, "scale": 0.9 },
      { "x": 0.88, "y": 0.20, "scale": 1.1 },
      { "x": 0.91, "y": 0.48, "scale": 0.95 },
      { "x": 0.64, "y": 0.84, "scale": 0.85 },
      { "x": 0.36, "y": 0.86, "scale": 0.9 }
    ],
    "fields": [
      {
        "id": "north-wheat",
        "name": "North Wheat",
        "crop": "Blé",
        "x": 0.20,
        "y": 0.14,
        "width": 0.58,
        "height": 0.36,
        "color": "#D9B64E"
      }
    ],
    "explorationPath": [
      { "x": 0.16, "y": 0.80 },
      { "x": 0.22, "y": 0.55 },
      { "x": 0.76, "y": 0.58 },
      { "x": 0.74, "y": 0.26 },
      { "x": 0.26, "y": 0.22 },
      { "x": 0.22, "y": 0.34 }
    ],
    "anomalies": [
      {
        "id": "anom-pest-1",
        "type": "pest",
        "fieldName": "North Wheat",
        "label": "Foyer de parasites détecté · North Wheat",
        "x": 0.38,
        "y": 0.25,
        "radius": 0.045
      },
      {
        "id": "anom-unhealthy-1",
        "type": "unhealthy",
        "fieldName": "North Wheat",
        "label": "Culture affaiblie détectée · North Wheat",
        "x": 0.61,
        "y": 0.32,
        "radius": 0.05
      },
      {
        "id": "anom-other-1",
        "type": "other",
        "fieldName": "North Wheat",
        "label": "Stress hydrique détecté · North Wheat",
        "x": 0.49,
        "y": 0.41,
        "radius": 0.04
      }
    ]
  }'::jsonb
)
on conflict (id) do update set
  name = excluded.name,
  config = excluded.config;

-- 3. Annonce d'anniversaire annuelle — 30 décembre (§4.6, EF-91, EF-101)
insert into public.announcements (id, title, name, message, month, day, enabled)
values (
  'founder-birthday',
  'Joyeux anniversaire !',
  'Monsieur Gaëtan MVIBUNDULU',
  'Toute l''équipe Brigi+ Scan vous souhaite une merveilleuse journée.',
  12,
  30,
  true
)
on conflict (id) do update set
  title = excluded.title,
  name = excluded.name,
  message = excluded.message,
  month = excluded.month,
  day = excluded.day,
  enabled = excluded.enabled;

-- 4. Compte enseignant (EB-06) — PROCÉDURE MANUELLE SÉCURISÉE
-- Aucun mot de passe n'est stocké dans Git.
-- Étapes dans le tableau de bord Supabase :
--   a) Authentication -> Users -> Add user (crée un compte de test enseignant)
--   b) SQL Editor -> exécute ensuite (en remplaçant l'adresse) :
--      update public.profiles
--      set role = 'teacher', display_name = 'Enseignant Brigi+ Scan'
--      where id = (select id from auth.users where email = 'enseignant@exemple.com');
