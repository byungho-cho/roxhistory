# Loading motion — 0.452.467

Phone recording shows the orbit rotating while the real loading progress stays at 29%. The previous sheen traversed the entire track and was clipped to the filled part, hiding most of each cycle. It was not a continuous application freeze in that segment.

The sheen now wraps inside the filled portion. A subtle travelling track pattern remains visible at zero progress. The hourglass holds and turns over every 1.6 seconds and the orbit is faster. Progress still reflects actual resource readiness, remains monotonic, and only reports 100% when complete. Inactive application pauses the visual clock. No loading/cache/battle behavior changes.

Native rendering test: 16 checks passed, including pixel changes inside a held-progress bar independently of the spinner, no artificial progress, pause/resume, and compact/Fold-sized layout. Android physical validation is not claimed.
