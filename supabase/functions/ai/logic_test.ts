import {
  assert,
  assertEquals,
  assertThrows,
} from "jsr:@std/assert@1";

import {
  BadRequest,
  type CatalogRecipe,
  checkChat,
  checkPicks,
  outputText,
  parseRequest,
  planPrompt,
  type PlanWeekRequest,
  safeRecipes,
} from "./logic.ts";

const recipes: CatalogRecipe[] = [
  {
    id: "adobo",
    title: "Chicken Adobo",
    meal_types: ["lunch", "dinner"],
    diet_tags: ["halal"],
    allergens: ["soy"],
    cost_per_serving: 90,
  },
  {
    id: "sinigang_hipon",
    title: "Sinigang na Hipon",
    meal_types: ["dinner"],
    diet_tags: [],
    allergens: ["shellfish"],
    cost_per_serving: 120,
  },
  {
    id: "monggo",
    title: "Ginisang Monggo",
    meal_types: ["lunch", "dinner"],
    diet_tags: ["vegan"],
    allergens: [],
    cost_per_serving: 40,
  },
  {
    id: "tapsilog",
    title: "Tapsilog",
    meal_types: ["breakfast"],
    diet_tags: [],
    allergens: ["eggs"],
    cost_per_serving: 80,
  },
];

function planRequest(overrides: Partial<PlanWeekRequest> = {}): PlanWeekRequest {
  return parseRequest({
    task: "plan_week",
    slots: [
      { day: "monday", meal_type: "dinner" },
      { day: "tuesday", meal_type: "dinner" },
    ],
    budget_min: 500,
    budget_max: 1000,
    portions: 4,
    diet_tags: [],
    allergens: ["shellfish"],
    recipes,
    ...overrides,
  }) as PlanWeekRequest;
}

Deno.test("allergen filter removes unsafe recipes before the prompt", () => {
  const req = planRequest();
  const safe = safeRecipes(req.recipes, req.allergens);
  assertEquals(safe.map((r) => r.id), ["adobo", "monggo", "tapsilog"]);
  const prompt = planPrompt(req, safe);
  assert(!prompt.includes("sinigang_hipon"));
  assert(!prompt.includes("Hipon"));
});

Deno.test("allergen filter ignores case", () => {
  const safe = safeRecipes(recipes, ["SOY", "Eggs"]);
  assertEquals(safe.map((r) => r.id), ["sinigang_hipon", "monggo"]);
});

Deno.test("checkPicks drops unknown, unsafe, wrong-meal, unrequested and duplicate picks", () => {
  const req = planRequest();
  const safe = safeRecipes(req.recipes, req.allergens);
  const picks = checkPicks(
    {
      picks: [
        { day: "monday", meal_type: "dinner", recipe_id: "sinigang_hipon", reason: "unsafe" },
        { day: "monday", meal_type: "dinner", recipe_id: "lechon", reason: "unknown" },
        { day: "monday", meal_type: "dinner", recipe_id: "tapsilog", reason: "breakfast only" },
        { day: "monday", meal_type: "dinner", recipe_id: "adobo", reason: "  Classic   and cheap. " },
        { day: "monday", meal_type: "dinner", recipe_id: "monggo", reason: "duplicate slot" },
        { day: "friday", meal_type: "dinner", recipe_id: "monggo", reason: "not asked" },
        { day: "tuesday", meal_type: "dinner", recipe_id: "monggo", reason: "Cheap." },
      ],
    },
    req,
    safe,
  );
  assertEquals(picks, [
    { day: "monday", meal_type: "dinner", recipe_id: "adobo", reason: "Classic and cheap." },
    { day: "tuesday", meal_type: "dinner", recipe_id: "monggo", reason: "Cheap." },
  ]);
});

Deno.test("checkPicks tolerates junk", () => {
  const req = planRequest();
  assertEquals(checkPicks(null, req, recipes), []);
  assertEquals(checkPicks({ picks: "x" }, req, recipes), []);
  assertEquals(checkPicks({ picks: [1, null, {}] }, req, recipes), []);
});

Deno.test("checkChat caps ids at 3 and drops unsafe ones", () => {
  const safe = safeRecipes(recipes, ["shellfish"]);
  const reply = checkChat(
    {
      text: "Try these!",
      recipe_ids: ["sinigang_hipon", "adobo", "adobo", "monggo", "tapsilog", "lechon"],
    },
    safe,
  );
  assertEquals(reply.text, "Try these!");
  assertEquals(reply.recipe_ids, ["adobo", "monggo", "tapsilog"]);

  const many = checkChat(
    { text: "x", recipe_ids: ["adobo", "monggo", "tapsilog", "sinigang_hipon"] },
    recipes,
  );
  assertEquals(many.recipe_ids.length, 3);
});

Deno.test("parseRequest rejects bad bodies", () => {
  assertThrows(() => parseRequest(null), BadRequest);
  assertThrows(() => parseRequest({ task: "other", portions: 2, recipes: [] }), BadRequest);
  assertThrows(
    () => planRequest({ budget_min: 900, budget_max: 100 }),
    BadRequest,
  );
  assertThrows(
    () =>
      parseRequest({
        task: "chat",
        message: "x".repeat(2001),
        portions: 2,
        recipes: [],
      }),
    BadRequest,
  );
  assertThrows(
    () =>
      parseRequest({
        task: "plan_week",
        slots: [{ day: "funday", meal_type: "dinner" }],
        budget_min: 0,
        budget_max: 1,
        portions: 2,
        recipes: [],
      }),
    BadRequest,
  );
});

Deno.test("chat history keeps the last 10 turns", () => {
  const req = parseRequest({
    task: "chat",
    message: "hi",
    history: Array.from({ length: 15 }, (_, i) => ({ role: "user", text: `${i}` })),
    portions: 2,
    recipes: [],
  });
  assert(req.task === "chat");
  assertEquals(req.history.length, 10);
  assertEquals(req.history[0].text, "5");
});

Deno.test("outputText reads the last model_output step", () => {
  assertEquals(
    outputText({
      status: "completed",
      steps: [
        { type: "thought", content: [] },
        { type: "model_output", content: [{ type: "text", text: '{"a":' }, { type: "text", text: "1}" }] },
      ],
    }),
    '{"a":1}',
  );
  assertEquals(outputText({ steps: [] }), null);
  assertEquals(outputText("nope"), null);
});
