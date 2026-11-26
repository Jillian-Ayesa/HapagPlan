// Pure request checks, prompt building and reply checks for the `ai`
// function. No network or Deno APIs here, so it can be unit tested.

export const DAYS = [
  "monday",
  "tuesday",
  "wednesday",
  "thursday",
  "friday",
  "saturday",
  "sunday",
] as const;
export const MEAL_TYPES = ["breakfast", "lunch", "dinner"] as const;

export const MAX_RECIPES = 200;
export const MAX_MESSAGE_CHARS = 2000;
export const MAX_HISTORY = 10;
export const MAX_CHAT_RECIPES = 3;
const MAX_REASON_CHARS = 200;
const MAX_REPLY_CHARS = 1200;

export interface CatalogRecipe {
  id: string;
  title: string;
  meal_types: string[];
  diet_tags: string[];
  allergens: string[];
  cost_per_serving: number;
}

export interface Slot {
  day: string;
  meal_type: string;
}

export interface PlanWeekRequest {
  task: "plan_week";
  slots: Slot[];
  budget_min: number;
  budget_max: number;
  portions: number;
  diet_tags: string[];
  allergens: string[];
  recipes: CatalogRecipe[];
}

export interface ChatTurn {
  role: "user" | "assistant";
  text: string;
}

export interface ChatRequest {
  task: "chat";
  message: string;
  history: ChatTurn[];
  diet_tags: string[];
  allergens: string[];
  portions: number;
  recipes: CatalogRecipe[];
}

export type AiRequest = PlanWeekRequest | ChatRequest;

export interface Pick {
  day: string;
  meal_type: string;
  recipe_id: string;
  reason: string;
}

export class BadRequest extends Error {}

// ---------- request parsing ----------

function isObject(v: unknown): v is Record<string, unknown> {
  return typeof v === "object" && v !== null && !Array.isArray(v);
}

function strings(v: unknown, field: string, max = 50): string[] {
  if (v === undefined) return [];
  if (!Array.isArray(v) || v.length > max) {
    throw new BadRequest(`${field} must be a list`);
  }
  return v.map((s) => {
    if (typeof s !== "string" || s.length > 100) {
      throw new BadRequest(`${field} must hold short strings`);
    }
    return s.trim().toLowerCase();
  });
}

function int(v: unknown, field: string, min: number, max: number): number {
  if (typeof v !== "number" || !Number.isFinite(v) || v < min || v > max) {
    throw new BadRequest(`${field} must be between ${min} and ${max}`);
  }
  return Math.round(v);
}

function parseRecipes(v: unknown): CatalogRecipe[] {
  if (!Array.isArray(v) || v.length > MAX_RECIPES) {
    throw new BadRequest(`recipes must be a list of at most ${MAX_RECIPES}`);
  }
  return v.map((r) => {
    if (!isObject(r) || typeof r.id !== "string" || typeof r.title !== "string") {
      throw new BadRequest("each recipe needs an id and a title");
    }
    return {
      id: r.id.slice(0, 100),
      title: r.title.slice(0, 100),
      meal_types: strings(r.meal_types, "meal_types", 3),
      diet_tags: strings(r.diet_tags, "diet_tags", 10),
      allergens: strings(r.allergens, "allergens", 20),
      cost_per_serving: typeof r.cost_per_serving === "number" &&
          Number.isFinite(r.cost_per_serving) && r.cost_per_serving >= 0
        ? r.cost_per_serving
        : 0,
    };
  });
}

function parseSlots(v: unknown): Slot[] {
  if (!Array.isArray(v) || v.length === 0 || v.length > 21) {
    throw new BadRequest("slots must be a list of 1 to 21");
  }
  return v.map((s) => {
    if (
      !isObject(s) ||
      !DAYS.includes(s.day as typeof DAYS[number]) ||
      !MEAL_TYPES.includes(s.meal_type as typeof MEAL_TYPES[number])
    ) {
      throw new BadRequest("each slot needs a valid day and meal_type");
    }
    return { day: s.day as string, meal_type: s.meal_type as string };
  });
}

function parseHistory(v: unknown): ChatTurn[] {
  if (v === undefined) return [];
  if (!Array.isArray(v)) throw new BadRequest("history must be a list");
  return v.slice(-MAX_HISTORY).map((t) => {
    if (
      !isObject(t) || (t.role !== "user" && t.role !== "assistant") ||
      typeof t.text !== "string"
    ) {
      throw new BadRequest("each history turn needs a role and text");
    }
    return { role: t.role, text: t.text.slice(0, MAX_MESSAGE_CHARS) };
  });
}

/** Checks and normalises the app's request body. Throws [BadRequest]. */
export function parseRequest(body: unknown): AiRequest {
  if (!isObject(body)) throw new BadRequest("body must be a JSON object");
  const allergens = strings(body.allergens, "allergens", 20);
  const diet_tags = strings(body.diet_tags, "diet_tags", 10);
  const recipes = parseRecipes(body.recipes);
  const portions = int(body.portions, "portions", 1, 20);

  if (body.task === "plan_week") {
    const budget_min = int(body.budget_min, "budget_min", 0, 1_000_000);
    const budget_max = int(body.budget_max, "budget_max", 0, 1_000_000);
    if (budget_max < budget_min) {
      throw new BadRequest("budget_max must not be below budget_min");
    }
    return {
      task: "plan_week",
      slots: parseSlots(body.slots),
      budget_min,
      budget_max,
      portions,
      diet_tags,
      allergens,
      recipes,
    };
  }
  if (body.task === "chat") {
    if (typeof body.message !== "string" || body.message.trim() === "") {
      throw new BadRequest("message is required");
    }
    if (body.message.length > MAX_MESSAGE_CHARS) {
      throw new BadRequest(`message must be at most ${MAX_MESSAGE_CHARS} characters`);
    }
    return {
      task: "chat",
      message: body.message.trim(),
      history: parseHistory(body.history),
      diet_tags,
      allergens,
      portions,
      recipes,
    };
  }
  throw new BadRequest("task must be plan_week or chat");
}

// ---------- allergen filter ----------

/** Recipes with none of [allergens]. A hard exclusion, applied before the
 * prompt is built so the model never sees an unsafe recipe. */
export function safeRecipes(
  recipes: CatalogRecipe[],
  allergens: string[],
): CatalogRecipe[] {
  const excluded = new Set(allergens.map((a) => a.toLowerCase()));
  return recipes.filter((r) =>
    !r.allergens.some((a) => excluded.has(a.toLowerCase()))
  );
}

// ---------- prompts ----------

const RULES = [
  "You are HapagPlan's Filipino meal planner and cooking assistant.",
  "Only ever use recipes from the catalog given to you, by their exact id.",
  "Every catalog recipe is already safe for the user's allergies; never " +
  "suggest any dish, ingredient or recipe that is not in the catalog.",
  "Costs are rough estimates in Philippine pesos. Never quote an exact " +
  "price; say 'approx. ₱' with a round number if you mention cost.",
  "Write in plain, friendly English. Filipino dish names are fine.",
].join("\n");

function catalogLines(recipes: CatalogRecipe[]): string {
  return recipes.map((r) =>
    `- id=${r.id} | ${r.title} | meals: ${r.meal_types.join("/")} | ` +
    `diet: ${r.diet_tags.join("/") || "none"} | approx. ₱${
      Math.round(r.cost_per_serving)
    } per serving`
  ).join("\n");
}

export function planSystemInstruction(): string {
  return RULES + "\n" + [
    "Fill every requested slot with one recipe whose meals include that " +
    "slot's meal type.",
    "Keep the week's total (cost per serving × portions, summed over all " +
    "picks) inside the budget range; aim for the middle.",
    "Prefer recipes with all of the user's diet tags.",
    "Avoid repeating a recipe in the week unless there are not enough " +
    "recipes for the meal type.",
    "Give each pick a one-sentence reason (under 25 words).",
  ].join("\n");
}

export function planPrompt(req: PlanWeekRequest, safe: CatalogRecipe[]): string {
  const slots = req.slots.map((s) => `${s.day} ${s.meal_type}`).join(", ");
  return [
    `Slots to fill: ${slots}`,
    `Portions per meal: ${req.portions}`,
    `Weekly budget: approx. ₱${req.budget_min} to ₱${req.budget_max}`,
    `Diet preferences: ${req.diet_tags.join(", ") || "none"}`,
    "Catalog:",
    catalogLines(safe),
  ].join("\n");
}

export function chatSystemInstruction(
  req: ChatRequest,
  safe: CatalogRecipe[],
): string {
  return RULES + "\n" + [
    "Answer the user's cooking or meal-planning question in at most 4 " +
    "short sentences.",
    `Suggest at most ${MAX_CHAT_RECIPES} catalog recipes by id in ` +
    "recipe_ids when they help; leave it empty otherwise.",
    "If the user asks for something not in the catalog (or something " +
    "that conflicts with their allergies), say so and offer the closest " +
    "catalog options.",
    `Household portions: ${req.portions}.`,
    `Diet preferences: ${req.diet_tags.join(", ") || "none"}.`,
    `Allergies (already excluded from the catalog): ${
      req.allergens.join(", ") || "none"
    }.`,
    "Catalog:",
    catalogLines(safe),
  ].join("\n");
}

// ---------- output schemas ----------

export function planSchema(req: PlanWeekRequest, safe: CatalogRecipe[]) {
  return {
    type: "object",
    properties: {
      picks: {
        type: "array",
        items: {
          type: "object",
          properties: {
            day: { type: "string", enum: [...new Set(req.slots.map((s) => s.day))] },
            meal_type: {
              type: "string",
              enum: [...new Set(req.slots.map((s) => s.meal_type))],
            },
            recipe_id: { type: "string", enum: safe.map((r) => r.id) },
            reason: { type: "string" },
          },
          required: ["day", "meal_type", "recipe_id", "reason"],
        },
      },
    },
    required: ["picks"],
  };
}

export function chatSchema(safe: CatalogRecipe[]) {
  return {
    type: "object",
    properties: {
      text: { type: "string" },
      recipe_ids: {
        type: "array",
        items: safe.length > 0
          ? { type: "string", enum: safe.map((r) => r.id) }
          : { type: "string" },
      },
    },
    required: ["text", "recipe_ids"],
  };
}

// ---------- reply checks ----------

function clean(text: unknown, max: number): string {
  if (typeof text !== "string") return "";
  return text.replace(/\s+/g, " ").trim().slice(0, max);
}

/** Keeps only picks that use a safe recipe, fill a requested slot with a
 * matching meal type, and don't repeat a slot. */
export function checkPicks(
  raw: unknown,
  req: PlanWeekRequest,
  safe: CatalogRecipe[],
): Pick[] {
  const list = isObject(raw) && Array.isArray(raw.picks) ? raw.picks : [];
  const byId = new Map(safe.map((r) => [r.id, r]));
  const wanted = new Set(req.slots.map((s) => `${s.day}|${s.meal_type}`));
  const filled = new Set<string>();
  const picks: Pick[] = [];
  for (const p of list) {
    if (!isObject(p)) continue;
    const day = String(p.day ?? "").toLowerCase();
    const mealType = String(p.meal_type ?? "").toLowerCase();
    const key = `${day}|${mealType}`;
    const recipe = byId.get(String(p.recipe_id ?? ""));
    if (!recipe || !wanted.has(key) || filled.has(key)) continue;
    if (!recipe.meal_types.includes(mealType)) continue;
    filled.add(key);
    picks.push({
      day,
      meal_type: mealType,
      recipe_id: recipe.id,
      reason: clean(p.reason, MAX_REASON_CHARS),
    });
  }
  return picks;
}

/** Trims the text and keeps up to [MAX_CHAT_RECIPES] unique safe ids. */
export function checkChat(
  raw: unknown,
  safe: CatalogRecipe[],
): { text: string; recipe_ids: string[] } {
  const ids = new Set(safe.map((r) => r.id));
  const obj = isObject(raw) ? raw : {};
  const recipeIds = Array.isArray(obj.recipe_ids)
    ? [...new Set(obj.recipe_ids.map(String))].filter((id) => ids.has(id))
    : [];
  return {
    text: clean(obj.text, MAX_REPLY_CHARS),
    recipe_ids: recipeIds.slice(0, MAX_CHAT_RECIPES),
  };
}

/** The model's text from an Interactions API response: the text parts of
 * the last `model_output` step. */
export function outputText(response: unknown): string | null {
  if (!isObject(response) || !Array.isArray(response.steps)) return null;
  const outputs = response.steps.filter(
    (s): s is Record<string, unknown> => isObject(s) && s.type === "model_output",
  );
  const last = outputs.at(-1);
  if (!last || !Array.isArray(last.content)) return null;
  const text = last.content
    .filter((c) => isObject(c) && c.type === "text" && typeof c.text === "string")
    .map((c) => (c as { text: string }).text)
    .join("");
  return text || null;
}
