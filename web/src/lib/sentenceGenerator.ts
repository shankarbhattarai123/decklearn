import type { CefrLevel, GeneratedSentence } from "./types";

interface Subject {
  de: string;
  en: string;
  person: "1s" | "2s" | "3s" | "1p" | "3p";
}

interface Noun {
  de: string;
  en: string;
  gender: "m" | "f" | "n";
  minLevel: CefrLevel;
}

const SUBJECTS: Subject[] = [
  { de: "Ich", en: "I", person: "1s" },
  { de: "Du", en: "You", person: "2s" },
  { de: "Er", en: "He", person: "3s" },
  { de: "Sie", en: "She", person: "3s" },
  { de: "Wir", en: "We", person: "1p" },
  { de: "Mein Freund", en: "My friend", person: "3s" },
  { de: "Meine Schwester", en: "My sister", person: "3s" },
];

const NOUNS: Noun[] = [
  { de: "Kaffee", en: "coffee", gender: "m", minLevel: "A1" },
  { de: "Apfel", en: "apple", gender: "m", minLevel: "A1" },
  { de: "Tisch", en: "table", gender: "m", minLevel: "A1" },
  { de: "Zug", en: "train", gender: "m", minLevel: "A1" },
  { de: "Zeitung", en: "newspaper", gender: "f", minLevel: "A1" },
  { de: "Suppe", en: "soup", gender: "f", minLevel: "A1" },
  { de: "Tasche", en: "bag", gender: "f", minLevel: "A1" },
  { de: "Buch", en: "book", gender: "n", minLevel: "A1" },
  { de: "Brot", en: "bread", gender: "n", minLevel: "A1" },
  { de: "Ticket", en: "ticket", gender: "n", minLevel: "A1" },
  { de: "Vertrag", en: "contract", gender: "m", minLevel: "B1" },
  { de: "Vorschlag", en: "proposal", gender: "m", minLevel: "B1" },
  { de: "Lösung", en: "solution", gender: "f", minLevel: "B1" },
  { de: "Erfahrung", en: "experience", gender: "f", minLevel: "B1" },
  { de: "Projekt", en: "project", gender: "n", minLevel: "B1" },
  { de: "Argument", en: "argument", gender: "n", minLevel: "B2" },
  { de: "Strategie", en: "strategy", gender: "f", minLevel: "B2" },
  { de: "Konzept", en: "concept", gender: "n", minLevel: "C1" },
  { de: "Erkenntnis", en: "insight", gender: "f", minLevel: "C1" },
  { de: "Zusammenhang", en: "context", gender: "m", minLevel: "C1" },
];

const TIMES: { de: string; en: string }[] = [
  { de: "heute", en: "today" },
  { de: "morgen", en: "tomorrow" },
  { de: "am Abend", en: "in the evening" },
  { de: "oft", en: "often" },
  { de: "immer", en: "always" },
  { de: "am Wochenende", en: "on the weekend" },
];

const PLACES: { de: string; en: string }[] = [
  { de: "im Café", en: "in the café" },
  { de: "zu Hause", en: "at home" },
  { de: "in der Stadt", en: "in the city" },
  { de: "im Büro", en: "in the office" },
  { de: "in der Schule", en: "at school" },
  { de: "am Bahnhof", en: "at the station" },
];

const VERBS: {
  forms: Record<Subject["person"], string>;
  en3s: string;
  enBase: string;
  participle: string;
  minLevel: CefrLevel;
}[] = [
  {
    forms: { "1s": "kaufe", "2s": "kaufst", "3s": "kauft", "1p": "kaufen", "3p": "kaufen" },
    en3s: "buys",
    enBase: "buy",
    participle: "gekauft",
    minLevel: "A1",
  },
  {
    forms: { "1s": "brauche", "2s": "brauchst", "3s": "braucht", "1p": "brauchen", "3p": "brauchen" },
    en3s: "needs",
    enBase: "need",
    participle: "gebraucht",
    minLevel: "A1",
  },
  {
    forms: { "1s": "suche", "2s": "suchst", "3s": "sucht", "1p": "suchen", "3p": "suchen" },
    en3s: "looks for",
    enBase: "look for",
    participle: "gesucht",
    minLevel: "A1",
  },
  {
    forms: { "1s": "finde", "2s": "findest", "3s": "findet", "1p": "finden", "3p": "finden" },
    en3s: "finds",
    enBase: "find",
    participle: "gefunden",
    minLevel: "A1",
  },
  {
    forms: { "1s": "nehme", "2s": "nimmst", "3s": "nimmt", "1p": "nehmen", "3p": "nehmen" },
    en3s: "takes",
    enBase: "take",
    participle: "genommen",
    minLevel: "A2",
  },
  {
    forms: { "1s": "prüfe", "2s": "prüfst", "3s": "prüft", "1p": "prüfen", "3p": "prüfen" },
    en3s: "checks",
    enBase: "check",
    participle: "geprüft",
    minLevel: "B1",
  },
  {
    forms: { "1s": "analysiere", "2s": "analysierst", "3s": "analysiert", "1p": "analysieren", "3p": "analysieren" },
    en3s: "analyzes",
    enBase: "analyze",
    participle: "analysiert",
    minLevel: "B2",
  },
];

const HABEN: Record<Subject["person"], string> = {
  "1s": "habe",
  "2s": "hast",
  "3s": "hat",
  "1p": "haben",
  "3p": "haben",
};

const LEVEL_RANK: Record<CefrLevel, number> = {
  A1: 1,
  A2: 2,
  B1: 3,
  B2: 4,
  C1: 5,
  C2: 6,
};

function pick<T>(arr: T[]): T {
  return arr[Math.floor(Math.random() * arr.length)];
}

function accDef(gender: "m" | "f" | "n"): string {
  return gender === "m" ? "den" : gender === "f" ? "die" : "das";
}

function accIndef(gender: "m" | "f" | "n"): string {
  return gender === "m" ? "einen" : gender === "f" ? "eine" : "ein";
}

function cap(s: string): string {
  return s.charAt(0).toUpperCase() + s.slice(1);
}

function enVerb(subj: Subject, v: (typeof VERBS)[number]): string {
  return subj.person === "3s" ? v.en3s : v.enBase;
}

export function generateDynamicSentence(level: CefrLevel): GeneratedSentence {
  const rank = LEVEL_RANK[level];
  const nouns = NOUNS.filter((n) => LEVEL_RANK[n.minLevel] <= rank);
  const verbs = VERBS.filter((v) => LEVEL_RANK[v.minLevel] <= rank);

  const subj = pick(SUBJECTS);
  const noun = pick(nouns);
  const verb = pick(verbs);
  const time = pick(TIMES);
  const place = pick(PLACES);

  const useDef = Math.random() > 0.5;
  const art = useDef ? accDef(noun.gender) : accIndef(noun.gender);
  const enArt = useDef ? "the" : /^[aeiou]/i.test(noun.en) ? "an" : "a";

  const nomArt = useDef
    ? noun.gender === "m"
      ? "der"
      : noun.gender === "f"
        ? "die"
        : "das"
    : noun.gender === "f"
      ? "eine"
      : "ein";
  const genderLabel =
    noun.gender === "m"
      ? "masculine"
      : noun.gender === "f"
        ? "feminine"
        : "neuter";
  const akkNote =
    noun.gender === "m"
      ? `"${nomArt} ${noun.de}" (${genderLabel}) changes to "${art} ${noun.de}" in Akkusativ.`
      : `"${nomArt} ${noun.de}" (${genderLabel}) stays "${art} ${noun.de}" in Akkusativ.`;

  const otherSubj = pick(SUBJECTS.filter((s) => s.en !== subj.en));
  const otherVerb = pick(verbs.filter((v) => v.enBase !== verb.enBase));
  const otherTime = pick(TIMES.filter((t) => t.en !== time.en));
  const otherPlace = pick(PLACES.filter((p) => p.en !== place.en));
  const otherNoun = pick(nouns.filter((n) => n.en !== noun.en));
  const altEnArt = useDef
    ? /^[aeiou]/i.test(noun.en)
      ? "an"
      : "a"
    : "the";
  const otherNounEnArt = useDef
    ? "the"
    : /^[aeiou]/i.test(otherNoun.en)
      ? "an"
      : "a";
  const pastOf = (base: string) =>
    base === "buy"
      ? "bought"
      : base === "find"
        ? "found"
        : base === "take"
          ? "took"
          : base === "look for"
            ? "looked for"
            : `${base}ed`;

  const pattern = Math.floor(Math.random() * (rank >= 3 ? 4 : rank >= 2 ? 3 : 2));

  if (pattern === 0) {
    // Present tense SVO + time
    const vForm = verb.forms[subj.person];
    return {
      german: `${subj.de} ${vForm} ${time.de} ${art} ${noun.de}.`,
      english: `${subj.en} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${time.en}.`,
      level,
      grammarHint: `Akkusativ (${art} ${noun.de}) · V2 word order`,
      ruleTitle: "V2 Word Order + Akkusativ Direct Object",
      structure: "Subject (Pos. 1) + Verb (Pos. 2) + Time + Akkusativ Object",
      explanation: `Standard German main-clause order puts the conjugated verb "${vForm}" in Position 2 (matching "${subj.de}"). Time ("${time.de}") sits before the direct object. Because "${art} ${noun.de}" is the direct object (Akkusativ), ${akkNote}`,
      distractors: [
        `${subj.en} ${enVerb(subj, verb)} ${altEnArt} ${noun.en} ${time.en}.`,
        `${subj.en} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${otherTime.en}.`,
        `${subj.en} ${enVerb(subj, otherVerb)} ${enArt} ${noun.en} ${time.en}.`,
        `${otherSubj.en} ${enVerb(otherSubj, verb)} ${enArt} ${noun.en} ${time.en}.`,
        `${subj.en} ${pastOf(verb.enBase)} ${enArt} ${noun.en} ${time.en}.`,
        `${subj.en} ${enVerb(subj, verb)} ${otherNounEnArt} ${otherNoun.en} ${time.en}.`,
      ],
      blankTarget: art,
    };
  }

  if (pattern === 1) {
    // V2 Inversion with time first
    const vForm = verb.forms[subj.person];
    const lowerSubj =
      subj.de === "Ich" ||
      subj.de === "Du" ||
      subj.de === "Er" ||
      subj.de === "Sie" ||
      subj.de === "Wir"
        ? subj.de.toLowerCase()
        : subj.de.charAt(0).toLowerCase() + subj.de.slice(1);
    const subjEnLow = subj.en === "I" ? "I" : subj.en.toLowerCase();
    const otherSubjEnLow =
      otherSubj.en === "I" ? "I" : otherSubj.en.toLowerCase();
    return {
      german: `${cap(time.de)} ${vForm} ${lowerSubj} ${art} ${noun.de} ${place.de}.`,
      english: `${cap(time.en)}, ${subjEnLow} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${place.en}.`,
      level,
      grammarHint: "V2 Inversion (verb stays in position 2)",
      ruleTitle: "V2 Inversion (Time First · Verb in Position 2)",
      structure:
        "Time (Pos. 1) + Verb (Pos. 2) + Subject + Akkusativ Object + Place",
      explanation: `In German main clauses, the conjugated verb MUST stay in Position 2. Because "${cap(time.de)}" takes Position 1, "${vForm}" comes immediately next and "${lowerSubj}" moves right after the verb. ${akkNote}`,
      distractors: [
        `${cap(otherTime.en)}, ${subjEnLow} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${place.en}.`,
        `${cap(time.en)}, ${subjEnLow} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${otherPlace.en}.`,
        `${cap(time.en)}, ${subjEnLow} ${enVerb(subj, otherVerb)} ${enArt} ${noun.en} ${place.en}.`,
        `${cap(time.en)}, ${otherSubjEnLow} ${enVerb(otherSubj, verb)} ${enArt} ${noun.en} ${place.en}.`,
        `${cap(time.en)}, ${subjEnLow} ${enVerb(subj, verb)} ${altEnArt} ${noun.en} ${place.en}.`,
        `${cap(time.en)}, ${subjEnLow} ${pastOf(verb.enBase)} ${enArt} ${noun.en} ${place.en}.`,
      ],
      blankTarget: vForm,
    };
  }

  if (pattern === 2) {
    // Perfekt (A2+)
    const aux = HABEN[subj.person];
    const pastEn = pastOf(verb.enBase);
    const otherPastEn = pastOf(otherVerb.enBase);
    return {
      german: `${subj.de} ${aux} ${place.de} ${art} ${noun.de} ${verb.participle}.`,
      english: `${subj.en} ${pastEn} ${enArt} ${noun.en} ${place.en}.`,
      level,
      grammarHint: `Perfekt (${aux} ... ${verb.participle})`,
      ruleTitle: "Perfekt Past Tense (Sentence Bracket / Satzklammer)",
      structure:
        "Subject (Pos. 1) + haben (Pos. 2) + Place + Akkusativ Object + Past Participle (End)",
      explanation: `German conversational past tense (Perfekt) forms a sentence bracket: the conjugated auxiliary "${aux}" (matching "${subj.de}") stays in Position 2, while the past participle "${verb.participle}" moves to the very end. ${akkNote}`,
      distractors: [
        `${subj.en} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${place.en}.`,
        `${subj.en} ${pastEn} ${enArt} ${noun.en} ${otherPlace.en}.`,
        `${subj.en} ${otherPastEn} ${enArt} ${noun.en} ${place.en}.`,
        `${otherSubj.en} ${pastEn} ${enArt} ${noun.en} ${place.en}.`,
        `${subj.en} ${pastEn} ${altEnArt} ${noun.en} ${place.en}.`,
        `${subj.en} ${pastEn} ${otherNounEnArt} ${otherNoun.en} ${place.en}.`,
      ],
      blankTarget: verb.participle,
    };
  }

  // Weil subordinate clause (B1+)
  const vForm = verb.forms[subj.person];
  const lowerSubj = subj.de.charAt(0).toLowerCase() + subj.de.slice(1);
  const subjEnLow = subj.en === "I" ? "I" : subj.en.toLowerCase();
  const otherSubjEnLow =
    otherSubj.en === "I" ? "I" : otherSubj.en.toLowerCase();
  return {
    german: `Es ist wichtig, weil ${lowerSubj} ${time.de} ${art} ${noun.de} ${vForm}.`,
    english: `It is important because ${subjEnLow} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${time.en}.`,
    level,
    grammarHint: `Nebensatz with "weil" (conjugated verb "${vForm}" at end)`,
    ruleTitle: 'Subordinate Clause with "weil" (Verb at End)',
    structure:
      "Main Clause, weil + Subject + Time + Akkusativ Object + Conjugated Verb (End)",
    explanation: `The subordinating conjunction "weil" (because) follows a comma and sends the conjugated verb "${vForm}" to the very end of the clause. Inside the clause, ${akkNote}`,
    distractors: [
      `It is important although ${subjEnLow} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${time.en}.`,
      `It is important because ${subjEnLow} ${enVerb(subj, verb)} ${enArt} ${noun.en} ${otherTime.en}.`,
      `It is important because ${subjEnLow} ${enVerb(subj, otherVerb)} ${enArt} ${noun.en} ${time.en}.`,
      `It is important because ${otherSubjEnLow} ${enVerb(otherSubj, verb)} ${enArt} ${noun.en} ${time.en}.`,
      `It is important because ${subjEnLow} ${enVerb(subj, verb)} ${altEnArt} ${noun.en} ${time.en}.`,
      `It is important because ${subjEnLow} ${pastOf(verb.enBase)} ${enArt} ${noun.en} ${time.en}.`,
    ],
    blankTarget: vForm,
  };
}

export function generateUniqueSentences(
  level: CefrLevel,
  count: number,
): GeneratedSentence[] {
  const seen = new Set<string>();
  const results: GeneratedSentence[] = [];
  let guard = 0;
  while (results.length < count && guard < count * 10) {
    guard++;
    const s = generateDynamicSentence(level);
    if (!seen.has(s.german)) {
      seen.add(s.german);
      results.push(s);
    }
  }
  return results;
}
