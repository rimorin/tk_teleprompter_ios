"use strict";
var TeleprompterCore = (() => {
  var __defProp = Object.defineProperty;
  var __getOwnPropDesc = Object.getOwnPropertyDescriptor;
  var __getOwnPropNames = Object.getOwnPropertyNames;
  var __hasOwnProp = Object.prototype.hasOwnProperty;
  var __export = (target, all) => {
    for (var name in all)
      __defProp(target, name, { get: all[name], enumerable: true });
  };
  var __copyProps = (to, from, except, desc) => {
    if (from && typeof from === "object" || typeof from === "function") {
      for (let key of __getOwnPropNames(from))
        if (!__hasOwnProp.call(to, key) && key !== except)
          __defProp(to, key, { get: () => from[key], enumerable: !(desc = __getOwnPropDesc(from, key)) || desc.enumerable });
    }
    return to;
  };
  var __toCommonJS = (mod) => __copyProps(__defProp({}, "__esModule", { value: true }), mod);

  // src/native.ts
  var native_exports = {};
  __export(native_exports, {
    createSession: () => createSession,
    scriptStats: () => scriptStats
  });

  // src/outline.ts
  var LIST_ITEM = /^([ \t]*)(?:[-*•–]|\d{1,2}[.)])[ \t]+\S/;
  function findOutlineBullets(script, maxWords) {
    const groups = [];
    let top = null;
    let lineStart = 0;
    for (const line of script.source.split("\n")) {
      const m = LIST_ITEM.exec(line);
      if (m) {
        const indent = m[1].replace(/\t/g, "    ").length;
        const item = {
          indent,
          start: lineStart + m[1].length,
          contentStart: lineStart + m[0].length - 1,
          end: lineStart + line.trimEnd().length
        };
        if (top && indent > top[0].indent) top.push(item);
        else groups.push(top = [item]);
      } else if (line.trim()) {
        top = null;
      }
      lineStart += line.length + 1;
    }
    const bullets = [];
    for (const group of groups) {
      const head = group[0];
      const headTokens = tokensIn(script, head.contentStart, head.end);
      const words = headTokens.filter((t) => script.tokens[t].normalized).length;
      if (!words || words > maxWords) continue;
      const all = tokensIn(script, head.contentStart, group[group.length - 1].end);
      bullets.push({
        startTokenId: tokensIn(script, head.start, head.end)[0],
        firstTokenId: all[0],
        lastTokenId: all[all.length - 1]
      });
    }
    return bullets;
  }
  function tokensIn(script, start, end) {
    return script.tokens.filter((t) => t.startOffset >= start && t.endOffset <= end).map((t) => t.id);
  }

  // src/matcher/config.ts
  var DEFAULT_MATCHER_CONFIG = {
    phraseWords: 8,
    minLocalWords: 3,
    minTentativeWords: 2,
    localBackSlack: 12,
    localForward: 40,
    resyncForward: 80,
    localThreshold: 0.6,
    tentativeThreshold: 0.6,
    distanceFreeSlack: 4,
    localSkipMinWords: 5,
    localSkipThreshold: 0.7,
    distancePenaltyPerToken: 6e-3,
    farMinWords: 5,
    farThreshold: 0.8,
    farMinDistinctiveness: 8,
    farUniquenessMargin: 0.15,
    farCompetitorMinGap: 12,
    farConfirmWords: 10,
    farAgreementWindow: 25,
    farPendingMaxMisses: 2,
    uncertainAfterMisses: 2,
    costs: {
      fuzzy: 0.35,
      substitution: 1,
      insertion: 1,
      fillerInsertion: 0.15,
      deletion: 0.8
    },
    fuzzySimilarity: 0.75,
    fillerWords: ["um", "umm", "uh", "uhh", "er", "erm", "ah", "hmm", "mm", "like", "so", "okay"],
    stopWords: [
      "a",
      "an",
      "the",
      "and",
      "or",
      "but",
      "of",
      "to",
      "in",
      "on",
      "at",
      "for",
      "with",
      "by",
      "from",
      "is",
      "are",
      "was",
      "were",
      "be",
      "been",
      "it",
      "its",
      "this",
      "that",
      "these",
      "those",
      "i",
      "you",
      "we",
      "they",
      "he",
      "she",
      "me",
      "us",
      "them",
      "my",
      "our",
      "your",
      "their",
      "as",
      "so",
      "if",
      "not",
      "no",
      "do",
      "does",
      "did",
      "have",
      "has",
      "had",
      "will",
      "would",
      "can",
      "could",
      "just",
      "what",
      "which",
      "who",
      "there",
      "here",
      "all",
      "very",
      "thank",
      "thanks"
    ],
    outline: {
      maxBulletWords: 10,
      next: 0.2,
      evidenceWeight: 1.6,
      commitProbability: 0.6,
      repeatWindowWords: 30,
      farWindowFinals: 3,
      farFinals: 2,
      farMinEvidence: 0.8,
      uncertainAfterWords: 150,
      // prettier-ignore
      extraStopWords: [
        "about",
        "over",
        "down",
        "up",
        "out",
        "into",
        "off",
        "more",
        "most",
        "some",
        "any",
        "get",
        "got",
        "make",
        "made",
        "go",
        "going",
        "went",
        "take",
        "takes",
        "took",
        "way",
        "really",
        "thing",
        "things",
        "lot",
        "well",
        "also",
        "then",
        "than",
        "when",
        "where",
        "how",
        "why",
        "now",
        "new",
        "first",
        "next",
        "last",
        "back",
        "see",
        "say",
        "said",
        "know",
        "think",
        "want",
        "let",
        "lets",
        "one",
        "other",
        "every",
        "even",
        "still",
        "too",
        "much",
        "many",
        "here",
        "our",
        "were",
        "am",
        "im",
        "it",
        "okay",
        "right",
        "yeah",
        "yes",
        "great",
        "good"
      ]
    }
  };

  // src/matcher/outline.ts
  function stem(word) {
    const w = word.replace(/'/g, "");
    if (w.length <= 4) return w;
    return w.replace(/(ings?|ed|es|s|ly)$/, "").replace(/(.)\1$/, "$1") || w;
  }
  function sameStem(a, b) {
    if (a === b) return true;
    let p = 0;
    while (p < a.length && p < b.length && a[p] === b[p]) p++;
    return p >= 5 && Math.abs(a.length - b.length) <= 3;
  }
  function createOutlineContext(script, bullets, config = DEFAULT_MATCHER_CONFIG) {
    const stopWords = /* @__PURE__ */ new Set([
      ...config.stopWords,
      ...config.fillerWords,
      ...config.outline.extraStopWords
    ]);
    const keywords = bullets.map((b) => {
      const seen = /* @__PURE__ */ new Set();
      const out = [];
      for (let id = b.firstTokenId; id <= b.lastTokenId; id++) {
        const token = script.tokens[id];
        if (!token.normalized || stopWords.has(token.normalized)) continue;
        const single = (token.spokenForms ?? []).filter((f) => !f.includes(" "));
        const forms = [...new Set([token.normalized, ...single].map(stem))];
        if (seen.has(forms[0])) continue;
        seen.add(forms[0]);
        out.push(forms);
      }
      return out;
    });
    const df = /* @__PURE__ */ new Map();
    for (const ks of keywords) for (const k of ks) df.set(k[0], (df.get(k[0]) ?? 0) + 1);
    const n = bullets.length;
    const idf = keywords.map(
      (ks) => ks.map((k) => df.get(k[0]) === n ? 0 : Math.log(1 + n / df.get(k[0])))
    );
    const scale = idf.map((ws) => Math.max(1, Math.sqrt(ws.reduce((a, b) => a + b, 0))));
    return { config, bullets, keywords, idf, scale, stopWords };
  }
  function initialOutlineState(ctx, bullet = 0) {
    return {
      bullet,
      belief: ctx.bullets.map((_, i) => i === bullet ? 1 : 0),
      recent: [],
      history: [],
      quietWords: 0
    };
  }
  function contentStems(ctx, words) {
    return words.filter((w) => w && !ctx.stopWords.has(w)).map(stem);
  }
  function evidence(ctx, k, heard, recent) {
    let sum = 0;
    ctx.keywords[k].forEach((forms, i) => {
      const has = (words) => words.some((w) => forms.some((f) => sameStem(w, f)));
      if (has(heard) && !has(recent)) sum += ctx.idf[k][i];
    });
    return sum / ctx.scale[k];
  }
  function filter(ctx, state, ev) {
    const cfg = ctx.config.outline;
    const n = ev.length;
    const prior = new Array(n).fill(0);
    for (let i = state.bullet; i < n; i++) {
      const mass = state.belief[i];
      if (i + 1 < n) {
        prior[i] += mass * (1 - cfg.next);
        prior[i + 1] += mass * cfg.next;
      } else prior[i] += mass;
    }
    const post = prior.map((p, k) => p * Math.exp(cfg.evidenceWeight * ev[k]));
    const z = post.reduce((a, b) => a + b, 0);
    return post.map((p) => p / z);
  }
  function reachedBullet(ctx, from, belief) {
    let tail = 0;
    for (let k = belief.length - 1; k > from; k--) {
      tail += belief[k];
      if (tail >= ctx.config.outline.commitProbability) return k;
    }
    return from;
  }
  function reacquired(ctx, from, history) {
    const cfg = ctx.config.outline;
    const pooled = history[0].map((_, k) => history.reduce((a, ev) => a + ev[k], 0));
    let best = null;
    let between = Math.max(...pooled.slice(from, from + 2));
    for (let k = from + 2; k < pooled.length; k++) {
      const finals = history.filter((ev) => ev[k] > 0).length;
      if (finals >= cfg.farFinals && pooled[k] >= cfg.farMinEvidence && pooled[k] > between && (best === null || pooled[k] > pooled[best])) {
        best = k;
      }
      between = Math.max(between, pooled[k]);
    }
    return best;
  }
  function updateOutline(ctx, state, words) {
    const cfg = ctx.config.outline;
    const heard = contentStems(ctx, words);
    const recent = [...state.recent, ...heard].slice(-cfg.repeatWindowWords);
    const ev = ctx.bullets.map((_, k) => evidence(ctx, k, heard, state.recent));
    const ahead = ev.slice(state.bullet);
    if (Math.max(...ahead) === Math.min(...ahead)) {
      return { ...state, recent, quietWords: state.quietWords + words.length };
    }
    const history = [...state.history, ev].slice(-cfg.farWindowFinals);
    const far = reacquired(ctx, state.bullet, history);
    if (far !== null) return { ...initialOutlineState(ctx, far), recent, history: [] };
    const belief = filter(ctx, state, ev);
    return {
      bullet: reachedBullet(ctx, state.bullet, belief),
      belief,
      recent,
      history,
      quietWords: 0
    };
  }
  function tentativeOutlineBullet(ctx, state, interimWords) {
    const next = updateOutline(ctx, state, interimWords).bullet;
    return next > state.bullet ? next : null;
  }

  // src/matcher/context.ts
  function wordKey(word) {
    return word.replace(/'/g, "");
  }
  function createMatchContext(script, config = DEFAULT_MATCHER_CONFIG) {
    const tokenIds = [];
    const keys = [];
    const multiForms = [];
    const altKeys = [];
    const positionAtOrBefore = new Int32Array(script.tokens.length);
    for (const token of script.tokens) {
      if (token.normalized || token.spokenForms?.length) {
        const forms = (token.spokenForms ?? []).map((f) => f.split(" ").map(wordKey));
        tokenIds.push(token.id);
        keys.push(wordKey(token.normalized));
        const multi = forms.filter((f) => f.length > 1);
        const single = forms.filter((f) => f.length === 1).map((f) => f[0]);
        multiForms.push(multi.length ? multi : void 0);
        altKeys.push(single.length ? single : void 0);
      }
      positionAtOrBefore[token.id] = tokenIds.length - 1;
    }
    const counts = /* @__PURE__ */ new Map();
    for (const k of keys) counts.set(k, (counts.get(k) ?? 0) + 1);
    const stop = new Set(config.stopWords.map(wordKey));
    const n = Math.max(1, keys.length);
    const idf = keys.map((k) => stop.has(k) || !k ? 0 : Math.log(1 + n / counts.get(k)));
    const ids = /* @__PURE__ */ new Map();
    const keyIds = Int32Array.from(keys, (k, p) => {
      const id = `${k}|${altKeys[p]?.join(" ") ?? ""}`;
      if (!ids.has(id)) ids.set(id, ids.size);
      return ids.get(id);
    });
    return {
      config,
      keyIds,
      keyCount: ids.size,
      wordCosts: /* @__PURE__ */ new Map(),
      tokenCount: script.tokens.length,
      tokenIds,
      positionAtOrBefore,
      keys,
      multiForms,
      altKeys,
      idf,
      fillers: new Set(config.fillerWords.map(wordKey)),
      fuzzyCache: /* @__PURE__ */ new Map(),
      outlines: outlineRuns(script, config)
    };
  }
  function outlineRuns(script, config) {
    const groups = [];
    for (const b of findOutlineBullets(script, config.outline.maxBulletWords)) {
      const group = groups[groups.length - 1];
      if (group && b.startTokenId === group[group.length - 1].lastTokenId + 1) group.push(b);
      else groups.push([b]);
    }
    return groups.map((bullets) => ({
      startTokenId: bullets[0].startTokenId,
      lastTokenId: bullets[bullets.length - 1].lastTokenId,
      outline: createOutlineContext(script, bullets, config)
    }));
  }
  function positionOf(ctx, tokenId) {
    if (tokenId === null || tokenId < 0) return -1;
    return ctx.positionAtOrBefore[Math.min(tokenId, ctx.tokenCount - 1)] ?? -1;
  }

  // src/numberWords.ts
  var ONES = [
    "zero",
    "one",
    "two",
    "three",
    "four",
    "five",
    "six",
    "seven",
    "eight",
    "nine",
    "ten",
    "eleven",
    "twelve",
    "thirteen",
    "fourteen",
    "fifteen",
    "sixteen",
    "seventeen",
    "eighteen",
    "nineteen"
  ];
  var TENS = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"];
  var SCALES = [
    [1e9, "billion"],
    [1e6, "million"],
    [1e3, "thousand"]
  ];
  var ORDINAL_IRREGULAR = {
    one: "first",
    two: "second",
    three: "third",
    five: "fifth",
    eight: "eighth",
    nine: "ninth",
    twelve: "twelfth"
  };
  var MAX_INTEGER = 999999999999;
  function below100(n) {
    if (n < 20) return ONES[n];
    const rest = n % 10;
    return TENS[Math.floor(n / 10)] + (rest ? ` ${ONES[rest]}` : "");
  }
  function below1000(n) {
    const hundreds = Math.floor(n / 100);
    const rest = n % 100;
    if (!hundreds) return below100(rest);
    return `${ONES[hundreds]} hundred` + (rest ? ` ${below100(rest)}` : "");
  }
  function integerToWords(n) {
    if (!Number.isSafeInteger(n) || n < 0 || n > MAX_INTEGER) return null;
    if (n < 1e3) return below1000(n);
    const parts = [];
    let rest = n;
    for (const [value, name] of SCALES) {
      if (rest >= value) {
        parts.push(`${below1000(Math.floor(rest / value))} ${name}`);
        rest %= value;
      }
    }
    if (rest) parts.push(below1000(rest));
    return parts.join(" ");
  }
  function yearToWords(n) {
    if (!Number.isInteger(n) || n < 1100 || n > 2099) return null;
    const hi = Math.floor(n / 100);
    const lo = n % 100;
    if (n >= 2e3 && n < 2010) return integerToWords(n);
    if (lo === 0) return `${below100(hi)} hundred`;
    if (lo < 10) return `${below100(hi)} oh ${ONES[lo]}`;
    return `${below100(hi)} ${below100(lo)}`;
  }
  function withAnd(words) {
    const parts = words.split(" ");
    const last = parts.findLastIndex((w) => w === "hundred" || SCALES.some(([, name]) => name === w));
    if (last < 0 || last === parts.length - 1) return words;
    return [...parts.slice(0, last + 1), "and", ...parts.slice(last + 1)].join(" ");
  }
  function toOrdinalWords(words) {
    const parts = words.split(" ");
    const last = parts.pop();
    let ordinal;
    if (ORDINAL_IRREGULAR[last]) ordinal = ORDINAL_IRREGULAR[last];
    else if (last.endsWith("y")) ordinal = `${last.slice(0, -1)}ieth`;
    else ordinal = `${last}th`;
    return [...parts, ordinal].join(" ");
  }
  function numericSpokenForms(chunk) {
    const m = /^(\$)?(\d{1,3}(?:,\d{3})+|\d+)(?:\.(\d+))?(st|nd|rd|th|%|s)?$/i.exec(chunk);
    if (!m) return [];
    const [, dollar, intPart, decimals, suffixRaw] = m;
    const suffix = suffixRaw?.toLowerCase();
    const hasCommas = intPart.includes(",");
    const n = Number(intPart.replace(/,/g, ""));
    const base = integerToWords(n);
    if (!base) return [];
    const forms = [];
    const year = !hasCommas && !dollar && !decimals && intPart.length === 4 ? yearToWords(n) : null;
    if (suffix && ["st", "nd", "rd", "th"].includes(suffix)) {
      if (decimals || dollar) return [];
      return [toOrdinalWords(base)];
    }
    if (suffix === "s") {
      if (decimals || dollar) return [];
      const words = (year ?? base).split(" ");
      const last = words.pop();
      const plural = last.endsWith("y") ? `${last.slice(0, -1)}ies` : `${last}s`;
      return [[...words, plural].join(" ")];
    }
    const point = decimals ? ` point ${[...decimals].map((d) => ONES[Number(d)]).join(" ")}` : "";
    if (year) forms.push(year);
    forms.push(base + point);
    const british = withAnd(base);
    if (british !== base) forms.push(british + point);
    if (suffix === "%") return forms.map((f) => `${f} percent`);
    if (dollar) return forms.map((f) => `${f} ${n === 1 && !decimals ? "dollar" : "dollars"}`);
    return forms;
  }

  // src/normalize.ts
  var APOSTROPHES = /[\u2018\u2019\u02BC\u0060\u00B4]/g;
  var EDGE_PUNCTUATION = /^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$/gu;
  var DOTTED_ABBREVIATION = /^(?:\p{L}\.)+\p{L}$/u;
  var WORD_JOINERS = "\\-\u2010\u2011\u2012\u2013\u2014\u2015/";
  function normalizeWord(raw) {
    let s = raw.normalize("NFC").replace(APOSTROPHES, "'").toLocaleLowerCase("en");
    if (s === "&") return "and";
    s = s.replace(EDGE_PUNCTUATION, "");
    if (DOTTED_ABBREVIATION.test(s)) s = s.replace(/\./g, "");
    return s;
  }
  function spokenFormsFor(raw) {
    const trimmed = raw.normalize("NFC").replace(/^[^\p{L}\p{N}$]+/u, "").replace(/[^\p{L}\p{N}%]+$/u, "");
    return numericSpokenForms(trimmed);
  }
  function normalizeSpokenText(text) {
    const out = [];
    for (const chunk of text.split(/\s+/)) {
      for (const part of chunk.split(new RegExp(`[${WORD_JOINERS}]+`))) {
        if (!part) continue;
        const forms = spokenFormsFor(part);
        if (forms.length) {
          out.push(...forms[0].split(" "));
          continue;
        }
        const word = normalizeWord(part);
        if (!word) continue;
        if (/^\d+$/.test(word)) {
          const words = integerToWords(Number(word));
          if (words) {
            out.push(...words.split(" "));
            continue;
          }
        }
        out.push(word);
      }
    }
    return out;
  }

  // src/transcriptBuffer.ts
  var MAX_FINAL_WORDS = 256;
  var MAX_SEEN_SEGMENTS = 512;
  var EMPTY_BUFFER = {
    finalWords: [],
    finalOrders: [],
    dropped: 0,
    seenFinals: [],
    prunedThroughOrder: -Infinity,
    interim: null
  };
  function finalWordEnd(buf) {
    return buf.dropped + buf.finalWords.length;
  }
  function applyTranscriptEvent(buf, ev) {
    if (buf.seenFinals.includes(ev.segmentId) || ev.segmentOrder <= buf.prunedThroughOrder) {
      return { buffer: buf, change: "none" };
    }
    const words = normalizeSpokenText(ev.text);
    if (ev.kind === "interim") {
      const prev = buf.interim;
      if (prev && ev.sequence < prev.sequence) return { buffer: buf, change: "none" };
      if (prev && prev.segmentId === ev.segmentId && sameWords(prev.words, words)) {
        return { buffer: { ...buf, interim: { ...prev, sequence: ev.sequence } }, change: "none" };
      }
      return {
        buffer: {
          ...buf,
          interim: { segmentId: ev.segmentId, order: ev.segmentOrder, words, sequence: ev.sequence }
        },
        change: "interim"
      };
    }
    const seenFinals = [...buf.seenFinals, ev.segmentId].slice(-MAX_SEEN_SEGMENTS);
    const interim = buf.interim && buf.interim.order <= ev.segmentOrder ? null : buf.interim;
    if (!words.length) {
      return {
        buffer: { ...buf, seenFinals, interim },
        change: interim !== buf.interim ? "interim" : "none"
      };
    }
    let at = buf.finalOrders.length;
    while (at > 0 && buf.finalOrders[at - 1] > ev.segmentOrder) at--;
    let finalWords = [...buf.finalWords.slice(0, at), ...words, ...buf.finalWords.slice(at)];
    let finalOrders = [
      ...buf.finalOrders.slice(0, at),
      ...words.map(() => ev.segmentOrder),
      ...buf.finalOrders.slice(at)
    ];
    let { dropped, prunedThroughOrder } = buf;
    const excess = finalWords.length - MAX_FINAL_WORDS;
    if (excess > 0) {
      prunedThroughOrder = Math.max(prunedThroughOrder, finalOrders[excess - 1]);
      finalWords = finalWords.slice(excess);
      finalOrders = finalOrders.slice(excess);
      dropped += excess;
    }
    return {
      buffer: { finalWords, finalOrders, dropped, seenFinals, prunedThroughOrder, interim },
      change: "final"
    };
  }
  function watermarkAtEnd(buf) {
    return {
      finalIndex: finalWordEnd(buf),
      skipOrder: buf.interim?.order ?? null,
      skipCount: buf.interim?.words.length ?? 0
    };
  }
  function wordsAfter(buf, mark) {
    const finalWords = [];
    let skipped = 0;
    const skips = (order) => mark.skipOrder !== null && order >= mark.skipOrder && skipped < mark.skipCount;
    for (let i = Math.max(0, mark.finalIndex - buf.dropped); i < buf.finalWords.length; i++) {
      if (skips(buf.finalOrders[i])) {
        skipped++;
        continue;
      }
      finalWords.push(buf.finalWords[i]);
    }
    let interimWords = buf.interim ? [...buf.interim.words] : [];
    if (buf.interim && skips(buf.interim.order)) {
      interimWords = interimWords.slice(mark.skipCount - skipped);
    }
    return { finalWords, interimWords };
  }
  function sameWords(a, b) {
    return a.length === b.length && a.every((w, i) => w === b[i]);
  }

  // src/matcher/align.ts
  function levenshtein(a, b) {
    const prev = new Array(b.length + 1);
    for (let j = 0; j <= b.length; j++) prev[j] = j;
    for (let i = 1; i <= a.length; i++) {
      let diag = prev[0];
      prev[0] = i;
      for (let j = 1; j <= b.length; j++) {
        const tmp = prev[j];
        prev[j] = Math.min(prev[j] + 1, prev[j - 1] + 1, diag + (a[i - 1] === b[j - 1] ? 0 : 1));
        diag = tmp;
      }
    }
    return prev[b.length];
  }
  function isFuzzy(ctx, a, b) {
    const la = a.length;
    const lb = b.length;
    if (la < 4 || lb < 4) return false;
    const max = Math.max(la, lb);
    if (Math.abs(la - lb) > max * (1 - ctx.config.fuzzySimilarity)) {
      return commonPrefix(a, b) >= 5 && Math.abs(la - lb) <= 3;
    }
    const cacheKey = a < b ? `${a}|${b}` : `${b}|${a}`;
    let hit = ctx.fuzzyCache.get(cacheKey);
    if (hit === void 0) {
      hit = 1 - levenshtein(a, b) / max >= ctx.config.fuzzySimilarity || commonPrefix(a, b) >= 5 && Math.abs(la - lb) <= 3;
      if (ctx.fuzzyCache.size > 5e4) ctx.fuzzyCache.clear();
      ctx.fuzzyCache.set(cacheKey, hit);
    }
    return hit;
  }
  function commonPrefix(a, b) {
    let i = 0;
    while (i < a.length && i < b.length && a[i] === b[i]) i++;
    return i;
  }
  function substitution(ctx, w, p) {
    const key = ctx.keys[p];
    if (w === key || ctx.altKeys[p]?.includes(w)) return 0;
    if (isFuzzy(ctx, w, key)) return ctx.config.costs.fuzzy;
    return ctx.config.costs.substitution;
  }
  function alignPhrase(ctx, phrase, lo, hi) {
    const m = phrase.length;
    lo = Math.max(0, lo);
    hi = Math.min(ctx.keys.length - 1, hi);
    const w = hi - lo + 1;
    if (m === 0 || w <= 0) return [];
    const { costs } = ctx.config;
    const cols = w + 1;
    const cost = new Float64Array((m + 1) * cols);
    const op = new Uint8Array((m + 1) * cols);
    const back = new Uint8Array((m + 1) * cols);
    const matched = new Uint8Array((m + 1) * cols);
    const insCost = (word) => ctx.fillers.has(word) ? costs.fillerInsertion : costs.insertion;
    for (let i = 1; i <= m; i++) {
      cost[i * cols] = cost[(i - 1) * cols] + insCost(phrase[i - 1]);
      op[i * cols] = 2 /* Ins */;
    }
    for (let i = 1; i <= m; i++) {
      const word = phrase[i - 1];
      const ins = insCost(word);
      let row = ctx.wordCosts.get(word);
      if (!row) {
        if (ctx.wordCosts.size > 2e3) ctx.wordCosts.clear();
        row = new Float32Array(ctx.keyCount).fill(-1);
        ctx.wordCosts.set(word, row);
      }
      for (let j = 1; j <= w; j++) {
        const p = lo + j - 1;
        const idx = i * cols + j;
        const id = ctx.keyIds[p];
        let subCost = row[id];
        if (subCost < 0) subCost = row[id] = substitution(ctx, word, p);
        const isMatch = subCost < costs.substitution;
        let best = cost[(i - 1) * cols + j - 1] + subCost;
        let bestOp = 1 /* Sub */;
        const insTotal = cost[(i - 1) * cols + j] + ins;
        if (insTotal < best) {
          best = insTotal;
          bestOp = 2 /* Ins */;
        }
        const delTotal = cost[i * cols + j - 1] + costs.deletion;
        if (delTotal < best) {
          best = delTotal;
          bestOp = 3 /* Del */;
        }
        let formLen = 0;
        const forms = ctx.multiForms[p];
        if (forms) {
          for (const form of forms) {
            const k = form.length;
            if (k > i) continue;
            let ok = true;
            for (let t = 0; t < k && ok; t++) ok = phrase[i - k + t] === form[t];
            if (ok && cost[(i - k) * cols + j - 1] < best) {
              best = cost[(i - k) * cols + j - 1];
              bestOp = 4 /* Form */;
              formLen = k;
            }
          }
        }
        cost[idx] = best;
        op[idx] = bestOp;
        back[idx] = formLen;
        matched[idx] = bestOp === 1 /* Sub */ && isMatch ? 1 : 0;
      }
    }
    const candidates = [];
    for (let j = 1; j <= w; j++) {
      const idx = m * cols + j;
      if (!endsOnScriptWord(op, m, j, cols)) continue;
      const { distinctiveness, matchedWords } = backtrace(ctx, op, back, matched, m, j, cols, lo);
      candidates.push({
        endPosition: lo + j - 1,
        score: 1 - cost[idx] / m,
        distinctiveness,
        matchedWords
      });
    }
    return candidates;
  }
  function endsOnScriptWord(op, m, j, cols) {
    let i = m;
    while (i > 0 && op[i * cols + j] === 2 /* Ins */) i--;
    if (i === 0) return false;
    const last = op[i * cols + j];
    return last === 1 /* Sub */ || last === 4 /* Form */;
  }
  function backtrace(ctx, op, back, matched, m, j, cols, lo) {
    let i = m;
    let distinctiveness = 0;
    let matchedWords = 0;
    while (i > 0 && j > 0) {
      const idx = i * cols + j;
      switch (op[idx]) {
        case 1 /* Sub */:
          if (matched[idx]) {
            distinctiveness += ctx.idf[lo + j - 1];
            matchedWords++;
          }
          i--;
          j--;
          break;
        case 4 /* Form */:
          distinctiveness += ctx.idf[lo + j - 1];
          matchedWords += back[idx];
          i -= back[idx];
          j--;
          break;
        case 2 /* Ins */:
          i--;
          break;
        case 3 /* Del */:
          j--;
          break;
        default:
          i = 0;
      }
    }
    return { distinctiveness, matchedWords };
  }

  // src/matcher/tracker.ts
  var START_WATERMARK = { finalIndex: 0, skipOrder: null, skipCount: 0 };
  function initialTrackingState() {
    return {
      confirmedTokenId: null,
      tentativeTokenId: null,
      status: "idle",
      sessionId: null,
      transcript: EMPTY_BUFFER,
      watermark: START_WATERMARK,
      finalIndexAtLastMatch: 0,
      misses: 0,
      pendingJump: null,
      jumpSuggestion: null,
      resyncing: false,
      outline: null,
      lastDecision: null
    };
  }
  function isTrackingActive(status) {
    return status === "tracking" || status === "uncertain";
  }
  function update(ctx, state, ev) {
    let base = state;
    if (ev.sessionId !== state.sessionId) {
      base = {
        ...state,
        sessionId: ev.sessionId,
        transcript: EMPTY_BUFFER,
        watermark: START_WATERMARK,
        finalIndexAtLastMatch: 0,
        resyncing: state.sessionId !== null
      };
    }
    const { buffer, change } = applyTranscriptEvent(base.transcript, ev);
    let next = { ...base, transcript: buffer };
    if (change === "none" || !isTrackingActive(next.status)) return next;
    const { finalWords, interimWords } = wordsAfter(buffer, next.watermark);
    if (change === "final") {
      const added = finalWordEnd(buffer) - finalWordEnd(base.transcript);
      const at2 = outlineAt(ctx, next.confirmedTokenId);
      next = at2 ? updateOutlineConfirmed(ctx, next, at2, finalWords, added) : updateConfirmed(ctx, next, finalWords, added);
      const pending = next.pendingJump;
      const kept = next.lastDecision?.kind === "none" ? next.jumpSuggestion : null;
      next = { ...next, jumpSuggestion: pending ? ctx.tokenIds[pending.position] : kept };
    }
    const at = outlineAt(ctx, next.confirmedTokenId);
    return at ? updateOutlineTentative(ctx, next, at, interimWords, change === "interim") : updateTentative(ctx, next, finalWords, interimWords, change === "interim");
  }
  function outlineAt(ctx, confirmedTokenId) {
    const focus = (confirmedTokenId ?? -1) + 1;
    const run = ctx.outlines.findIndex((r) => focus >= r.startTokenId && focus <= r.lastTokenId);
    if (run === -1) return null;
    const { bullets } = ctx.outlines[run].outline;
    let bullet = 0;
    while (bullet + 1 < bullets.length && bullets[bullet + 1].startTokenId <= focus) bullet++;
    return { run, bullet };
  }
  function outlineStateAt(ctx, state, at) {
    const o = state.outline;
    return o && o.run === at.run && o.state.bullet === at.bullet ? o.state : initialOutlineState(ctx.outlines[at.run].outline, at.bullet);
  }
  function beforeBullet(ctx, at, bullet) {
    const id = ctx.outlines[at.run].outline.bullets[bullet].startTokenId - 1;
    return id < 0 ? null : id;
  }
  function updateOutlineConfirmed(ctx, state, at, finalWords, added) {
    if (added <= 0) return state;
    const cfg = ctx.config;
    const run = ctx.outlines[at.run];
    const end = finalWordEnd(state.transcript);
    const words = finalWords.slice(-added);
    const readFrom = (tokenId) => updateConfirmed(
      ctx,
      {
        ...state,
        confirmedTokenId: tokenId,
        finalIndexAtLastMatch: end - added,
        pendingJump: null
      },
      words,
      added
    );
    const readOn = (from) => {
      const next = readFrom(from);
      const d = next.lastDecision;
      return (next.confirmedTokenId ?? -1) > from && d?.kind === "local" && d.phrase.length >= cfg.farMinWords && (d.distinctiveness ?? 0) >= cfg.farMinDistinctiveness ? next : null;
    };
    const pending = state.pendingJump;
    const confirmed = pending && readOn(ctx.tokenIds[pending.position]);
    if (confirmed) return { ...confirmed, outline: null };
    const prose = readOn(run.lastTokenId);
    const pendingJump = prose ? {
      position: positionOf(ctx, prose.confirmedTokenId),
      words: prose.lastDecision.phrase.length,
      countedTo: end,
      missed: 0
    } : pending && pending.missed < cfg.farPendingMaxMisses ? { ...pending, missed: pending.missed + 1 } : null;
    const before = outlineStateAt(ctx, state, at);
    const o = updateOutline(run.outline, before, words);
    return {
      ...state,
      confirmedTokenId: o.bullet > before.bullet ? beforeBullet(ctx, at, o.bullet) : state.confirmedTokenId,
      status: o.quietWords >= cfg.outline.uncertainAfterWords ? "uncertain" : "tracking",
      misses: 0,
      pendingJump,
      finalIndexAtLastMatch: end,
      outline: { run: at.run, state: o },
      lastDecision: {
        kind: "outline",
        phrase: words,
        tokenId: run.outline.bullets[o.bullet].firstTokenId,
        score: o.belief[o.bullet],
        distinctiveness: null
      }
    };
  }
  function updateOutlineTentative(ctx, state, at, interimWords, keepOnMiss) {
    let tentativeTokenId = null;
    if (interimWords.length) {
      const outline = ctx.outlines[at.run].outline;
      const bullet = tentativeOutlineBullet(outline, outlineStateAt(ctx, state, at), interimWords);
      if (bullet !== null) tentativeTokenId = beforeBullet(ctx, at, bullet);
      else if (keepOnMiss) tentativeTokenId = state.tentativeTokenId;
    }
    if (tentativeTokenId !== null && tentativeTokenId <= (state.confirmedTokenId ?? -1)) {
      tentativeTokenId = null;
    }
    return tentativeTokenId === state.tentativeTokenId ? state : { ...state, tentativeTokenId };
  }
  function skipExcess(ctx, distance, newWords) {
    return distance - newWords - ctx.config.distanceFreeSlack;
  }
  function distancePenalty(ctx, distance, newWords) {
    return Math.max(0, skipExcess(ctx, distance, newWords)) * ctx.config.distancePenaltyPerToken + Math.abs(distance) * 1e-4;
  }
  function bestLocal(ctx, phrase, anchorPos, newWords, hi, minWords, threshold, allowSkip = true) {
    const cfg = ctx.config;
    const lo = anchorPos - cfg.localBackSlack;
    for (let s = 0; phrase.length - s >= minWords; s++) {
      const sub = phrase.slice(s);
      let best = null;
      for (const c of alignPhrase(ctx, sub, lo, hi)) {
        if (c.matchedWords < minWords) continue;
        const distance = c.endPosition - anchorPos;
        const adjusted = c.score - distancePenalty(ctx, distance, newWords);
        if (skipExcess(ctx, distance, newWords) > 0) {
          if (!allowSkip || c.matchedWords < cfg.localSkipMinWords) continue;
          if (adjusted < cfg.localSkipThreshold) continue;
        }
        if (!best || adjusted > best.adjusted) best = { ...c, adjusted, phrase: sub };
      }
      if (best && best.adjusted >= threshold) return best;
    }
    return null;
  }
  function competitorScore(ctx, cands, endPosition) {
    let competitor = -Infinity;
    for (const c of cands) {
      if (Math.abs(c.endPosition - endPosition) > ctx.config.farCompetitorMinGap) {
        competitor = Math.max(competitor, c.score);
      }
    }
    return competitor;
  }
  function uniqueIfSkip(ctx, c, anchorPos, words) {
    if (!c || skipExcess(ctx, c.endPosition - anchorPos, words) <= 0) return c;
    const cands = alignPhrase(ctx, c.phrase, 0, ctx.keys.length - 1);
    return c.score - competitorScore(ctx, cands, c.endPosition) >= ctx.config.farUniquenessMargin ? c : null;
  }
  function bestFar(ctx, phrase, anchorPos, behind = false) {
    const cfg = ctx.config;
    for (let s = 0; phrase.length - s >= cfg.farMinWords; s++) {
      const sub = phrase.slice(s);
      const cands = alignPhrase(ctx, sub, 0, ctx.keys.length - 1);
      let best = null;
      for (const c of cands) {
        const outside = c.endPosition > anchorPos + 1 || behind && c.endPosition < anchorPos - cfg.localBackSlack;
        if (!outside) continue;
        if (!best || c.score > best.score + 1e-9) best = c;
      }
      if (!best) continue;
      const competitor = competitorScore(ctx, cands, best.endPosition);
      if (best.score >= cfg.farThreshold && best.matchedWords >= cfg.farMinWords && best.distinctiveness >= cfg.farMinDistinctiveness && best.score - competitor >= cfg.farUniquenessMargin) {
        return { ...best, adjusted: best.score, phrase: sub };
      }
    }
    return null;
  }
  function decision(kind, ctx, c, phrase) {
    return {
      kind,
      phrase: c?.phrase ?? phrase,
      tokenId: c ? ctx.tokenIds[c.endPosition] : null,
      score: c ? c.adjusted : null,
      distinctiveness: c ? c.distinctiveness : null
    };
  }
  function updateConfirmed(ctx, state, finalWords, added) {
    const cfg = ctx.config;
    const end = finalWordEnd(state.transcript);
    const newWords = Math.max(0, Math.min(finalWords.length, end - state.finalIndexAtLastMatch));
    if (newWords === 0) return state;
    const phrase = finalWords.slice(-cfg.phraseWords);
    if (phrase.length < cfg.minLocalWords) return state;
    const anchorPos = positionOf(ctx, state.confirmedTokenId);
    const hi = anchorPos + newWords + (state.resyncing ? cfg.resyncForward : cfg.localForward);
    const pending = state.pendingJump;
    const agreesWithPending = (c) => pending !== null && c.endPosition >= pending.position && c.endPosition <= pending.position + cfg.farAgreementWindow;
    let local = bestLocal(
      ctx,
      phrase,
      anchorPos,
      newWords,
      hi,
      cfg.minLocalWords,
      cfg.localThreshold
    );
    for (let cut = 1; (!local || local.endPosition <= anchorPos) && cut < Math.min(newWords, added); cut++) {
      const truncated = finalWords.slice(0, finalWords.length - cut).slice(-cfg.phraseWords);
      if (truncated.length < cfg.minLocalWords) break;
      const candidate = bestLocal(
        ctx,
        truncated,
        anchorPos,
        newWords - cut,
        hi,
        cfg.minLocalWords,
        cfg.localThreshold,
        false
      );
      if (candidate && candidate.endPosition > anchorPos) local = candidate;
    }
    const fresh = finalWords.slice(-(pending ? end - pending.countedTo : Math.min(newWords, added)));
    const findFar = () => {
      let far2 = bestFar(ctx, phrase, anchorPos);
      for (let cut = 1; !far2 && cut <= cfg.phraseWords && fresh.length - cut >= cfg.farMinWords; cut++) {
        far2 = bestFar(ctx, fresh.slice(0, fresh.length - cut).slice(-cfg.phraseWords), anchorPos);
      }
      return far2;
    };
    let far = null;
    if (local && pending && local.adjusted < cfg.farThreshold && !agreesWithPending(local)) {
      far = findFar();
      if (far && agreesWithPending(far)) local = null;
      else far = null;
    }
    local = uniqueIfSkip(ctx, local, anchorPos, Math.min(newWords, added));
    if (local) {
      const matched = {
        ...state,
        status: "tracking",
        misses: 0,
        pendingJump: null,
        resyncing: false,
        finalIndexAtLastMatch: end
      };
      if (local.endPosition <= anchorPos) {
        return { ...matched, lastDecision: decision("hold", ctx, local, phrase) };
      }
      return {
        ...matched,
        confirmedTokenId: ctx.tokenIds[local.endPosition],
        lastDecision: decision("local", ctx, local, phrase)
      };
    }
    const misses = state.misses + 1;
    far ??= findFar();
    if (far) {
      const words = pending && agreesWithPending(far) ? pending.words + Math.min(end - pending.countedTo, far.matchedWords) : far.matchedWords;
      if (words >= cfg.farConfirmWords) {
        return {
          ...state,
          confirmedTokenId: ctx.tokenIds[far.endPosition],
          status: "tracking",
          misses: 0,
          pendingJump: null,
          resyncing: false,
          finalIndexAtLastMatch: end,
          lastDecision: decision("far", ctx, far, phrase)
        };
      }
      return {
        ...state,
        misses,
        status: misses >= cfg.uncertainAfterMisses ? "uncertain" : state.status,
        pendingJump: { position: far.endPosition, words, countedTo: end, missed: 0 },
        lastDecision: decision("far-pending", ctx, far, phrase)
      };
    }
    return {
      ...state,
      misses,
      status: misses >= cfg.uncertainAfterMisses ? "uncertain" : state.status,
      // A few unrecognizable updates (e.g. badly misheard segments) don't cancel a pending jump.
      pendingJump: pending && pending.missed < cfg.farPendingMaxMisses ? { ...pending, missed: pending.missed + 1 } : null,
      lastDecision: decision("none", ctx, null, phrase)
    };
  }
  function updateTentative(ctx, state, finalWords, interimWords, keepOnMiss) {
    const cfg = ctx.config;
    if (!interimWords.length) {
      return state.tentativeTokenId === null ? state : { ...state, tentativeTokenId: null };
    }
    const phrase = [...finalWords, ...interimWords].slice(-cfg.phraseWords);
    const anchorPos = positionOf(ctx, state.confirmedTokenId);
    const hi = anchorPos + interimWords.length + (state.resyncing ? cfg.resyncForward : cfg.localForward);
    const best = uniqueIfSkip(
      ctx,
      bestLocal(
        ctx,
        phrase,
        anchorPos,
        interimWords.length,
        hi,
        cfg.minTentativeWords,
        cfg.tentativeThreshold
      ),
      anchorPos,
      interimWords.length
    );
    const onTrack = best !== null && best.endPosition > anchorPos;
    const tentativeTokenId = onTrack ? ctx.tokenIds[best.endPosition] : keepOnMiss ? state.tentativeTokenId : null;
    let jumpSuggestion = state.jumpSuggestion;
    if (onTrack) jumpSuggestion = null;
    else if (keepOnMiss && phrase.length >= cfg.farMinWords) {
      const far = bestFar(ctx, phrase, anchorPos, true);
      if (far) jumpSuggestion = ctx.tokenIds[far.endPosition];
    }
    return tentativeTokenId === state.tentativeTokenId && jumpSuggestion === state.jumpSuggestion ? state : { ...state, tentativeTokenId, jumpSuggestion };
  }
  function reposition(state, tokenId) {
    return {
      ...state,
      confirmedTokenId: tokenId > 0 ? tokenId - 1 : null,
      tentativeTokenId: null,
      status: state.status === "uncertain" ? "tracking" : state.status,
      watermark: watermarkAtEnd(state.transcript),
      finalIndexAtLastMatch: finalWordEnd(state.transcript),
      misses: 0,
      pendingJump: null,
      jumpSuggestion: null,
      resyncing: false,
      outline: null,
      lastDecision: null
    };
  }
  function startTracking(state) {
    return {
      ...state,
      status: "tracking",
      tentativeTokenId: null,
      watermark: watermarkAtEnd(state.transcript),
      finalIndexAtLastMatch: finalWordEnd(state.transcript),
      misses: 0,
      pendingJump: null,
      jumpSuggestion: null
    };
  }
  function halt(state, status) {
    return { ...state, status, tentativeTokenId: null, pendingJump: null, jumpSuggestion: null };
  }
  var pauseTracking = (state) => halt(state, "paused");
  var stopTracking = (state) => halt(state, "idle");
  var markDisconnected = (state) => halt(state, "disconnected");

  // src/sim/scenarios.ts
  function scenarioOptions(script, scenario, startTokenId, seed) {
    const base = { seed, startTokenId, sessionId: `sim-${seed}`, wordsPerMinute: 150 };
    if (scenario === "clean") return base;
    if (scenario === "noisy") {
      return { ...base, substitutionRate: 0.1, fillerRate: 0.08, interimRevisionRate: 0.3 };
    }
    const startPara = script.tokens[startTokenId]?.paragraphId ?? 0;
    const p1 = script.paragraphs[startPara + 1];
    const p2 = script.paragraphs[startPara + 2];
    const p4 = script.paragraphs[startPara + 4];
    const actions = [];
    if (p1) {
      actions.push({
        type: "adlib",
        atTokenId: p1.firstTokenId,
        text: "and I should mention that this part surprised all of us when we first saw the numbers"
      });
      actions.push({ type: "pause", atTokenId: p1.firstTokenId + 3, ms: 4e3 });
    }
    if (p2 && p4)
      actions.push({ type: "skip", atTokenId: p2.firstTokenId, toTokenId: p4.firstTokenId });
    return { ...base, substitutionRate: 0.05, fillerRate: 0.05, actions };
  }

  // src/sim/simulator.ts
  var FILLERS = ["um", "uh", "so"];
  var CONFUSIONS = ["bananas", "later", "thing", "okay", "maybe", "there", "another"];
  function createRng(seed) {
    let a = seed >>> 0;
    return () => {
      a = a + 1831565813 >>> 0;
      let t = a;
      t = Math.imul(t ^ t >>> 15, t | 1);
      t ^= t + Math.imul(t ^ t >>> 7, t | 61);
      return ((t ^ t >>> 14) >>> 0) / 4294967296;
    };
  }
  function wordsForToken(script, tokenId) {
    const token = script.tokens[tokenId];
    if (token.spokenForms?.length) return token.spokenForms[0].split(" ");
    return token.normalized ? [token.normalized] : [];
  }
  function garble(word, rng) {
    if (word.length > 4 && rng() < 0.5) return word.slice(0, -2);
    return CONFUSIONS[Math.floor(rng() * CONFUSIONS.length)];
  }
  function speak(script, opts, rng) {
    const out = [];
    const actions = [...opts.actions];
    let id = opts.startTokenId;
    let guard = 0;
    while (id < script.tokens.length && guard++ < 1e5) {
      const idx = actions.findIndex((a) => a.atTokenId === id);
      if (idx !== -1) {
        const action = actions.splice(idx, 1)[0];
        if (action.type === "stop") break;
        if (action.type === "pause") out.push({ pauseMs: action.ms });
        if (action.type === "adlib") {
          for (const w of action.text.toLowerCase().split(/\s+/).filter(Boolean)) {
            out.push({ word: w, tokenId: null });
          }
        }
        if (action.type === "skip") {
          id = action.toTokenId;
          continue;
        }
        if (action.type === "repeat") {
          id = action.fromTokenId;
          continue;
        }
        continue;
      }
      for (const w of wordsForToken(script, id)) {
        if (rng() < opts.fillerRate)
          out.push({ word: FILLERS[Math.floor(rng() * FILLERS.length)], tokenId: null });
        out.push({ word: rng() < opts.substitutionRate ? garble(w, rng) : w, tokenId: id });
      }
      id++;
    }
    return out;
  }
  function simulateReading(script, options = {}) {
    const opts = {
      seed: 1,
      sessionId: "sim",
      wordsPerMinute: 150,
      startTokenId: 0,
      substitutionRate: 0,
      fillerRate: 0,
      interimRevisionRate: 0,
      interimEveryWords: 2,
      segmentWords: [6, 12],
      finalLatencyMs: 300,
      actions: [],
      ...options
    };
    const rng = createRng(opts.seed);
    const spoken = speak(script, opts, rng);
    const msPerWord = 6e4 / opts.wordsPerMinute;
    const events = [];
    let sequence = 0;
    let t = 0;
    let segment2 = [];
    let segmentStart = 0;
    let segmentTarget = 0;
    let truth = opts.startTokenId > 0 ? opts.startTokenId - 1 : null;
    const pickTarget = () => opts.segmentWords[0] + Math.floor(rng() * (opts.segmentWords[1] - opts.segmentWords[0] + 1));
    const emit = (kind, words, atMs) => {
      events.push({
        atMs,
        truthTokenId: truth,
        event: {
          sessionId: opts.sessionId,
          segmentId: `${opts.sessionId}-${segmentStart}`,
          segmentOrder: segmentStart,
          kind,
          text: words.join(" "),
          sequence: sequence++
        }
      });
    };
    const flush = () => {
      if (!segment2.length) return;
      emit(
        "final",
        segment2.map((s) => s.word),
        t + opts.finalLatencyMs
      );
      segment2 = [];
    };
    for (const item of spoken) {
      if ("pauseMs" in item) {
        flush();
        t += item.pauseMs;
        continue;
      }
      if (!segment2.length) {
        segmentStart = Math.round(t);
        segmentTarget = pickTarget();
      }
      segment2.push(item);
      t += msPerWord;
      if (item.tokenId !== null) truth = item.tokenId;
      if (segment2.length % opts.interimEveryWords === 0 && segment2.length < segmentTarget) {
        const words = segment2.map((s) => s.word);
        if (rng() < opts.interimRevisionRate)
          words[words.length - 1] = garble(words[words.length - 1], rng);
        emit("interim", words, t);
      }
      if (segment2.length >= segmentTarget) flush();
    }
    flush();
    return events.sort((a, b) => a.atMs - b.atMs);
  }

  // src/stableWords.ts
  var STABLE_AFTER_WORDS = 2;
  var WORDS_PER_UTTERANCE = 1e6;
  function createStableWordsNormalizer(stableAfterWords = STABLE_AFTER_WORDS) {
    let utterance = -1;
    let sentKeys = [];
    let emitted = 0;
    return ({ utterance: u, words, ended }) => {
      if (u !== utterance) {
        utterance = u;
        sentKeys = [];
        emitted = 0;
      }
      const keys = words.map((w) => contentKey(w.text));
      const sent = sentEnd(sentKeys, keys);
      const finalCount = ended ? words.length : Math.max(sent, words.length - stableAfterWords);
      const out = [];
      if (finalCount > sent) {
        out.push(segment("final", u, emitted, words.slice(sent, finalCount)));
        emitted += finalCount - sent;
      }
      const done = Math.max(sent, finalCount);
      sentKeys = keys.slice(0, done);
      out.push(segment("interim", u, emitted, words.slice(done)));
      return out;
    };
  }
  var contentKey = (text) => text.toLowerCase().replace(/[^\p{L}\p{N}]/gu, "");
  function sentEnd(sent, words) {
    let same = 0;
    while (same < sent.length && same < words.length && sent[same] === words[same]) same++;
    if (same === sent.length) return same;
    const a = sent.slice(same);
    const b = words.slice(same);
    const cost = Array.from(
      { length: a.length + 1 },
      () => new Array(b.length + 1).fill(Infinity)
    );
    for (let i = 0; i <= a.length; i++) {
      for (let j = 0; j <= b.length; j++) {
        if (!i && !j) {
          cost[0][0] = 0;
          continue;
        }
        let c = Infinity;
        if (i) c = Math.min(c, cost[i - 1][j] + 1);
        if (j) c = Math.min(c, cost[i][j - 1] + 1);
        if (i && j) c = Math.min(c, cost[i - 1][j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
        if (i > 1 && j && a[i - 2] + a[i - 1] === b[j - 1]) c = Math.min(c, cost[i - 2][j - 1]);
        if (i && j > 1 && a[i - 1] === b[j - 2] + b[j - 1]) c = Math.min(c, cost[i - 1][j - 2]);
        cost[i][j] = c;
      }
    }
    const last = cost[a.length];
    let best = 0;
    for (let j = 1; j <= b.length; j++) if (last[j] <= last[best]) best = j;
    return same + best;
  }
  function segment(kind, utterance, from, words) {
    return {
      kind,
      segmentId: `u${utterance}-${from}`,
      segmentOrder: utterance * WORDS_PER_UTTERANCE + from,
      text: words.map((w) => w.text).join(" "),
      ...words.length ? { words } : {}
    };
  }

  // src/tokenizer.ts
  var SUBCHUNK = new RegExp(`[^${WORD_JOINERS}]+[${WORD_JOINERS}]*|[${WORD_JOINERS}]+`, "g");
  function normalizeLineEndings(input) {
    return input.replace(/^\uFEFF/, "").replace(/\r\n?/g, "\n");
  }
  function parseScript(input) {
    const source = normalizeLineEndings(input);
    const paragraphs = [];
    const tokens = [];
    for (const [start, end] of paragraphSpans(source)) {
      const paragraphId = paragraphs.length;
      const firstTokenId = tokens.length;
      const text = source.slice(start, end);
      for (const chunk of text.matchAll(/\S+/g)) {
        for (const sub of chunk[0].matchAll(SUBCHUNK)) {
          const displayText = sub[0];
          const startOffset = start + chunk.index + sub.index;
          const spokenForms = spokenFormsFor(displayText);
          tokens.push({
            id: tokens.length,
            paragraphId,
            displayText,
            normalized: normalizeWord(displayText),
            ...spokenForms.length ? { spokenForms } : {},
            startOffset,
            endOffset: startOffset + displayText.length
          });
        }
      }
      paragraphs.push({
        id: paragraphId,
        startOffset: start,
        endOffset: end,
        firstTokenId,
        lastTokenId: tokens.length - 1
      });
    }
    return { source, paragraphs, tokens };
  }
  function paragraphSpans(source) {
    const spans = [];
    let paraStart = -1;
    let paraEnd = -1;
    let lineStart = 0;
    while (lineStart <= source.length) {
      let lineEnd = source.indexOf("\n", lineStart);
      if (lineEnd === -1) lineEnd = source.length;
      const line = source.slice(lineStart, lineEnd);
      const firstNonWs = line.search(/\S/);
      if (firstNonWs === -1) {
        if (paraStart !== -1) spans.push([paraStart, paraEnd]);
        paraStart = -1;
      } else {
        if (paraStart === -1) paraStart = lineStart + firstNonWs;
        paraEnd = lineStart + line.trimEnd().length;
      }
      lineStart = lineEnd + 1;
    }
    if (paraStart !== -1) spans.push([paraStart, paraEnd]);
    return spans;
  }

  // src/native.ts
  function scriptStats(source) {
    const script = parseScript(source);
    return JSON.stringify({
      words: script.tokens.filter((t) => t.normalized).length,
      points: findOutlineBullets(script, DEFAULT_MATCHER_CONFIG.outline.maxBulletWords).length
    });
  }
  function createSession(source) {
    const script = parseScript(source);
    const ctx = createMatchContext(script);
    let state = initialTrackingState();
    let normalize = createStableWordsNormalizer();
    let streams = 0;
    let sessionId = "";
    let sequence = 0;
    const snapshot = () => JSON.stringify({
      confirmed: state.confirmedTokenId,
      tentative: state.tentativeTokenId,
      status: state.status,
      jump: state.jumpSuggestion,
      decision: state.lastDecision,
      misses: state.misses,
      heard: state.transcript.finalWords.slice(-16).join(" "),
      interim: state.transcript.interim?.words.join(" ") ?? ""
    });
    const apply = (event) => {
      state = update(ctx, state, event);
      return snapshot();
    };
    return {
      script: JSON.stringify(script),
      bullets: JSON.stringify(ctx.outlines.flatMap((r) => r.outline.bullets)),
      snapshot,
      /** A new engine stream: its own transcript, and a fresh stable-words rule. */
      beginStream(stableAfterWords) {
        sessionId = `native-${++streams}`;
        normalize = createStableWordsNormalizer(stableAfterWords);
        return snapshot();
      },
      /** One engine update: the current utterance's whole hypothesis, as JSON. */
      hear(hypothesisJson) {
        const hypothesis = JSON.parse(hypothesisJson);
        for (const segment2 of normalize(hypothesis)) {
          state = update(ctx, state, { ...segment2, sessionId, sequence: sequence++ });
        }
        return snapshot();
      },
      /** A transcript event as it is, e.g. from a simulation. */
      replay(eventJson) {
        return apply(JSON.parse(eventJson));
      },
      /** Simulated events for practice, reading from `startTokenId`: JSON [{atMs, event}]. */
      simulate(scenario, startTokenId, seed) {
        const options = scenarioOptions(script, scenario, startTokenId, seed);
        return JSON.stringify(
          simulateReading(script, options).map(({ atMs, event }) => ({ atMs, event }))
        );
      },
      start: () => (state = startTracking(state), snapshot()),
      pause: () => (state = pauseTracking(state), snapshot()),
      stop: () => (state = stopTracking(state), snapshot()),
      disconnect: () => (state = markDisconnected(state), snapshot()),
      reposition: (tokenId) => (state = reposition(state, tokenId), snapshot())
    };
  }
  return __toCommonJS(native_exports);
})();
