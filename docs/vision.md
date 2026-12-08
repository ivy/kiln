# kiln's vision

kiln is one person's computer: an intentional, personal computing environment with the polish of a consumer operating system and the transparency, composability and control of Linux. It is built for its owner, not offered as a product, so its choices answer to one person's taste and threat model.

> A refined everyday operating system with the soul of an engineering workstation, where beauty, security and control reinforce one another.

It should feel like one thing from power-on to desktop: beautiful without distraction, powerful without ceremony, and secure without needless friction.

## Principles

1. **Cohesion over collection.** Typography, colour, spacing, motion and authentication form one system. Components are implementation details; the experience is kiln.
2. **Calm by default, capable on demand.** Restrained presentation and glanceable controls, with expert capability a keystroke away rather than always on screen.
3. **Security without needless friction.** Authentication reflects intent and context. Convenience never silently weakens a boundary, and a control the owner resents gets worked around, which is worse than not having it.
4. **Observable, not noisy.** Show health, connectivity, updates and security posture when they need attention; don't build dashboards of raw counters.
5. **Reproducibility over accumulated state.** The OS and its policy are versioned artifacts. Updates are atomic, and rollback and rebuild are ordinary operations.
6. **Composition over reinvention.** Maintained upstream components and stable interfaces first. kiln-specific code only where integrating them is worth it.
7. **Progressive adoption.** Promising technology arrives through measured trials that can be rolled back, not because it is interesting.
8. **The owner stays in control.** Behaviour is inspectable, decisions are reversible where possible, and automation, agents included, gets explicit, scoped capabilities.
9. **Locality is a signal, not an identity.** Being at the console can show presence. Only an authentication that also establishes who the user is unlocks their session.
10. **Recovery is a feature.** Every security or update mechanism keeps an independent way back.

## The design test

Before a component or feature goes in:

- Does it improve the everyday experience?
- Does it keep or strengthen the trust boundaries?
- Can it be reproduced, maintained and recovered?
- Does it reduce complexity for the owner?
- Does it belong in kiln, or is it merely interesting?

bootc, Hyprland, composefs and every other technology named in these docs serve these principles. None of them is kiln's identity.

## Where the rest is written down

- [design-language.md](design-language.md): how kiln looks and behaves.
- [architecture.md](architecture.md): how kiln is built, booted, delivered and secured.
- [differences-from-omarchy.md](differences-from-omarchy.md): the desktop kiln started from, and where it departs from it. kiln is growing into a Fedora flavor of its own ([ADR 0003](adrs/0003-a-fedora-flavor-of-its-own.md)).
