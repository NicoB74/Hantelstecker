// Berechnungslogik für Hantelscheiben-Aufteilung (olympisches Gewichtheben, IWF-Standard)

const PLATES = [
  { w: 25,   color: '#d32f2f', text: '#ffffff' },
  { w: 20,   color: '#1976d2', text: '#ffffff' },
  { w: 15,   color: '#fbc02d', text: '#1a1a1a' },
  { w: 10,   color: '#388e3c', text: '#ffffff' },
  { w: 5,    color: '#f5f5f5', text: '#1a1a1a' },
  { w: 2.5,  color: '#d32f2f', text: '#ffffff' },
  { w: 1.25, color: '#1976d2', text: '#ffffff' },
  { w: 0.5,  color: '#fbc02d', text: '#1a1a1a' },
];

const BARS = [
  { id: 'men',    label: 'Herren-Stange (20 kg)',    weight: 20 },
  { id: 'women',  label: 'Damen-Stange (15 kg)',     weight: 15 },
  { id: 'youth',  label: 'Jugend-Stange (10 kg)',    weight: 10 },
  { id: 'technique', label: 'Technik-Stange (5 kg)', weight: 5 },
];

const DEFAULT_INVENTORY = () => {
  const inv = {};
  for (const p of PLATES) inv[p.w] = 2;
  return inv;
};

const round2 = (x) => Math.round(x * 100) / 100;

function formatKg(x) {
  return round2(x).toLocaleString('de-DE', { maximumFractionDigits: 2 });
}

/**
 * Verteilt das Zielgewicht auf die Scheiben pro Seite.
 * @param {number} total      Gesamtgewicht inkl. Stange (und Klemmen)
 * @param {number} barWeight  Gewicht der Hantelstange
 * @param {number} collarWeight Gewicht einer Hantelklemme (0 = keine)
 * @param {Object} inventory  { scheibenGewicht: Anzahl } (Anzahl pro Seite verfügbar)
 * @returns Ergebnisobjekt mit Scheiben pro Seite, Restgewicht und Meldungen
 */
function calculatePlates(total, barWeight, collarWeight = 0, inventory = DEFAULT_INVENTORY()) {
  const fixed = round2(barWeight + 2 * collarWeight);
  const load = round2(total - fixed);
  const perSideTarget = round2(load / 2);
  const result = {
    ok: false,
    total: round2(total),
    fixed,
    load,
    perSideTarget,
    perSide: [],
    achievedPerSide: 0,
    achievedTotal: round2(fixed),
    remainder: 0,
    messages: [],
  };

  if (!Number.isFinite(total) || total <= 0) {
    result.messages.push('Bitte ein gültiges Zielgewicht eingeben.');
    return result;
  }
  if (load < 0) {
    result.messages.push(`Zielgewicht liegt unter dem Grundgewicht (${formatKg(fixed)} kg Stange${collarWeight ? ' + Klemmen' : ''}).`);
    return result;
  }
  if (Math.abs(load % 1) > 1e-9 && !hasSubKilogramPlates(inventory)) {
    result.messages.push('Rest unter 1 kg kann nur mit Scheiben unter 1 kg gelöst werden.');
  }

  let remaining = perSideTarget;
  for (const p of PLATES) {
    const perSideCount = inventory[p.w] ?? 0;
    const n = Math.min(perSideCount, Math.floor(round2(remaining / p.w + 1e-9)));
    if (n > 0) {
      result.perSide.push({ w: p.w, count: n });
      remaining = round2(remaining - n * p.w);
      result.achievedPerSide = round2(result.achievedPerSide + n * p.w);
    }
  }
  result.achievedTotal = round2(fixed + 2 * result.achievedPerSide);
  result.remainder = round2(perSideTarget - result.achievedPerSide);
  result.ok = result.remainder === 0;
  if (!result.ok) {
    result.messages.push(
      `Mit dem vorhandenen Satz nicht exakt erreichbar. Es fehlen ${formatKg(result.remainder)} kg pro Seite ` +
      `(erreicht: ${formatKg(result.achievedTotal)} kg).`
    );
  }
  return result;
}

function hasSubKilogramPlates(inventory) {
  return PLATES.some((p) => p.w < 1 && (inventory[p.w] ?? 0) > 0);
}

/** Alle erreichbaren Seitenbeladungen (0,25-kg-Raster) als boolesches Subset-Sum-DP. */
function achievablePerSideSums(inventory, maxUnits) {
  const unit = 0.25;
  const dp = new Uint8Array(maxUnits + 1);
  dp[0] = 1;
  for (const p of PLATES) {
    const cnt = Math.min(inventory[p.w] ?? 0, Math.floor(maxUnits / Math.round(p.w / unit)));
    if (cnt <= 0) continue;
    const wU = Math.round(p.w / unit);
    for (let c = 0; c < cnt; c++) {
      for (let u = maxUnits; u >= wU; u--) {
        if (dp[u - wU]) dp[u] = 1;
      }
    }
  }
  const sums = [];
  for (let u = 0; u <= maxUnits; u++) if (dp[u]) sums.push(u * unit);
  return sums;
}

/** Nächstbestes erreichbares Gesamtgewicht mit vorhandenem Satz. */
function nearestAchievable(total, barWeight, collarWeight, inventory) {
  const fixed = round2(barWeight + 2 * collarWeight);
  const load = round2(total - fixed);
  if (!Number.isFinite(total) || load < 0) return null;
  const invMax = PLATES.reduce((a, p) => a + (inventory[p.w] ?? 0) * p.w, 0);
  const maxSide = Math.min(invMax, load + 6);
  const sums = achievablePerSideSums(inventory, Math.ceil(maxSide / 0.25));
  let best = null;
  for (const s of sums) {
    const t = round2(fixed + 2 * s);
    if (best === null || Math.abs(t - total) < Math.abs(best - total) - 1e-9) best = t;
  }
  return best;
}

if (typeof module !== 'undefined') {
  module.exports = { PLATES, BARS, DEFAULT_INVENTORY, calculatePlates, nearestAchievable, achievablePerSideSums, formatKg, round2 };
}
