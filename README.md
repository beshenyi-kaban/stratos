# Stratos

Ada 2012 library for short-term conflict alert (STCA) and medium-term
conflict detection (MTCD) in en-route and terminal-area air traffic
control. Stratos ingests surveillance reports (ASTERIX CAT048/CAT062),
maintains a track store with per-track Kalman smoothing, projects
trajectories forward, and emits alerts when projected separation
falls below configured minima.

The library is designed to be embedded inside a controller working
position or a flight-data processor. It does not own a network stack
and it does not paint glass; consumers are expected to wire surveillance
input and alert output to their own transport.

## Components

| Package                | Role                                                |
|------------------------|-----------------------------------------------------|
| `Stratos.Types`        | Core scalar types, units, identifiers               |
| `Stratos.Geo`          | WGS-84, ECEF, great-circle distance, bearings       |
| `Stratos.Tracks`       | Track store, update, aging, history ring            |
| `Stratos.Kalman`       | 6-state Kalman filter (pos, vel) per track          |
| `Stratos.Conflict`     | Closest-point-of-approach, STCA scoring, dedup      |
| `Stratos.Airspace`     | Sectors, restricted volumes, vertical bands         |
| `Stratos.Alerts`       | Alert manager, severity, deduplication, lifecycle   |
| `Stratos.Asterix`      | EUROCONTROL ASTERIX CAT048/CAT062 decode            |
| `Stratos.Config`       | Runtime configuration loader                        |
| `Stratos.Logging`      | Structured logging facade                           |

## Build

Stratos uses `gprbuild`. With Alire:

```
alr build
```

Or directly:

```
gprbuild -P stratos.gpr
```

## Separation minima

Defaults follow ICAO Doc 4444 en-route minima (5 NM lateral,
1000 ft vertical above FL290 with RVSM). Both can be overridden in
`config/stratos.cfg`. Separation in terminal areas (3 NM) is enabled
per-sector via `Stratos.Airspace.Set_Sector_Class`.

## Status

Internal use. Not certified for safety-of-life operation.
