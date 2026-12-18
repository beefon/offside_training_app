/*
 * Generates trainer_data.json for the native iOS app from the web app sources
 * (index.html for the offside trainer, signals.html for the signals quiz).
 *
 * Usage: node scripts/generate_data.js
 */
const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..', '..');
const OUT = path.resolve(__dirname, '..', 'OffsideTrainer', 'trainer_data.json');

function extractLiteral(src, openChar, startSearchFrom) {
  const start = src.indexOf(openChar, startSearchFrom);
  if (start < 0) throw new Error('not found ' + openChar);
  let i = start, depth = 0, inStr = null, esc = false;
  for (; i < src.length; i++) {
    const c = src[i];
    if (inStr) {
      if (esc) { esc = false; continue; }
      if (c === '\\') { esc = true; continue; }
      if (c === inStr) inStr = null;
      continue;
    }
    if (c === '"' || c === "'" || c === '`') { inStr = c; continue; }
    if (c === '[' || c === '{') depth++;
    else if (c === ']' || c === '}') { depth--; if (depth === 0) return src.slice(start, i + 1); }
  }
  throw new Error('unterminated literal');
}

function extractAfter(src, marker, openChar) {
  const idx = src.indexOf(marker);
  if (idx < 0) throw new Error('not found marker ' + marker);
  return extractLiteral(src, openChar, idx + marker.length);
}

function scriptOf(html) {
  const m = html.match(/<script>([\s\S]*?)<\/script>/);
  if (!m) throw new Error('no script');
  return m[1];
}

/* ---------------- Offside trainer ---------------- */
const indexHtml = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');
const indexScript = scriptOf(indexHtml);

function A(x, y, n, run) { return { x, y, n, t: 'red', run: run || null }; }
function D(x, y, n, run) { return { x, y, n, t: 'blue', run: run || null }; }
function GK(x, y) { return { x, y, n: 1, t: 'gk', run: null }; }

const SCENARIOS = new Function('A', 'D', 'GK', 'return (' + extractAfter(indexScript, 'const SCENARIOS = ', '[') + ')')(A, D, GK);
const OFF_I18N = new Function('return (' + extractAfter(indexScript, 'const I18N = ', '{') + ')')();
const OFF_SCENARIO_I18N = new Function('return (' + extractAfter(indexScript, 'const SCENARIO_I18N = ', '{') + ')')();
const VIA_LABELS = new Function('return (' + extractAfter(indexScript, 'const VIA_LABELS = ', '{') + ')')();

const OFFENCE = new Set(['play', 'opponent-blocking', 'opponent-challenge', 'advantage-rebound', 'advantage-save']);
function computeIsOffside(sc) {
  const opps = [...sc.blue, sc.gk].slice().sort((a, b) => a.y - b.y);
  const secondLast = opps[1] || opps[0];
  const lineY = Math.min(sc.ball.y, secondLast.y);
  const subject = sc.red[sc.subject];
  const inOffsidePosition = subject.y < lineY && subject.y < 0.5;
  return inOffsidePosition && OFFENCE.has(sc.involved) && !sc.exempt;
}

const scenariosOut = SCENARIOS.map(sc => {
  const ru = OFF_SCENARIO_I18N.ru[sc.id] || {};
  const stepsEn = sc.steps || [];
  const stepsRu = ru.steps || [];
  const steps = stepsEn.map((s, i) => ({ en: s, ru: stepsRu[i] !== undefined ? stepsRu[i] : s }));
  return {
    id: sc.id,
    isOffside: computeIsOffside(sc),
    exempt: !!sc.exempt,
    involved: sc.involved,
    subject: sc.subject,
    animDur: sc.animDur || null,
    category: { en: sc.category, ru: ru.category !== undefined ? ru.category : sc.category },
    situation: { en: sc.situation, ru: ru.situation !== undefined ? ru.situation : sc.situation },
    short: { en: sc.short, ru: ru.short !== undefined ? ru.short : sc.short },
    noOffside: { en: sc.noOffside, ru: ru.noOffside !== undefined ? ru.noOffside : sc.noOffside },
    steps,
    ball: sc.ball,
    ballStart: sc.ballStart || null,
    passTarget: sc.passTarget || null,
    via: (sc.via || []).map(v => ({ x: v.x, y: v.y, touch: !!v.touch, label: v.label || null })),
    red: sc.red.map(p => ({ x: p.x, y: p.y, n: p.n, runX: p.run ? p.run.x : null, runY: p.run ? p.run.y : null })),
    blue: sc.blue.map(p => ({ x: p.x, y: p.y, n: p.n, runX: p.run ? p.run.x : null, runY: p.run ? p.run.y : null })),
    gk: { x: sc.gk.x, y: sc.gk.y, n: sc.gk.n, runX: null, runY: null }
  };
});

const offUiKeys = Object.keys(OFF_I18N.en).filter(k => k !== 'rules');
const offUi = {};
for (const k of offUiKeys) {
  offUi[k] = { en: OFF_I18N.en[k], ru: OFF_I18N.ru[k] !== undefined ? OFF_I18N.ru[k] : OFF_I18N.en[k] };
}

const offside = {
  ui: offUi,
  rules: { en: OFF_I18N.en.rules, ru: OFF_I18N.ru.rules },
  viaLabels: VIA_LABELS,
  scenarios: scenariosOut
};

/* ---------------- Signals quiz ---------------- */
const signalsHtml = fs.readFileSync(path.join(ROOT, 'signals.html'), 'utf8');
const signalsScript = scriptOf(signalsHtml);
const SIG = new Function('return (' + extractAfter(signalsScript, 'const SIGNALS = ', '{') + ')')();
const SIG_I18N = new Function('return (' + extractAfter(signalsScript, 'const I18N = ', '{') + ')')();
const QUESTIONS = new Function('return (' + extractAfter(signalsScript, 'const QUESTIONS = ', '[') + ')')();
const Q_RU = new Function('return (' + extractAfter(signalsScript, 'const Q_RU = ', '{') + ')')();

const sigUi = {};
for (const k of Object.keys(SIG_I18N.en)) {
  sigUi[k] = { en: SIG_I18N.en[k], ru: SIG_I18N.ru[k] !== undefined ? SIG_I18N.ru[k] : SIG_I18N.en[k] };
}

const signalsOut = Object.keys(SIG).map(key => {
  const s = SIG[key];
  return {
    key,
    name: { en: s.name, ru: s.nameRu !== undefined ? s.nameRu : s.name },
    label: { en: s.label, ru: s.labelRu !== undefined ? s.labelRu : s.label },
    angle: s.angle === null || s.angle === undefined ? null : s.angle
  };
});

const questionsOut = QUESTIONS.map(q => {
  const ru = Q_RU[q.id] || {};
  return {
    id: q.id,
    prompt: { en: q.prompt, ru: ru.prompt !== undefined ? ru.prompt : q.prompt },
    explanation: { en: q.explanation, ru: ru.explanation !== undefined ? ru.explanation : q.explanation },
    correct: q.correct,
    options: q.options.map((o, i) => ({
      signal: o.signal || null,
      text: {
        en: o.text,
        ru: (ru.options && ru.options[i] !== undefined) ? ru.options[i] : o.text
      }
    }))
  };
});

const out = {
  offside,
  signals: {
    ui: sigUi,
    signals: signalsOut,
    questions: questionsOut
  }
};

fs.writeFileSync(OUT, JSON.stringify(out, null, 2));
console.log('Wrote', OUT);
console.log('  offside scenarios:', scenariosOut.length);
console.log('  signals:', signalsOut.length, 'questions:', questionsOut.length);
