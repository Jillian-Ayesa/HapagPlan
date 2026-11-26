-- HapagPlan schema v1.
--
-- Recipes are a read-only catalog. Everything else belongs to one user and
-- is protected by row-level security. The app keeps an offline copy and
-- syncs with these rules:
--   * The client sends `client_updated_at`; an older write never replaces a
--     newer one (last write wins).
--   * The server sets `updated_at` on every write; the app pulls rows whose
--     `updated_at` is after its last pull.
--   * Rows are soft-deleted with `deleted_at`, so deletes sync too.
--   * Rows that have a natural key (a week, a day + meal, an item) use it as
--     the primary key, so two offline phones can't create duplicates.
--
-- Enum columns hold the Dart enum `.name` values from
-- lib/data/models/enums.dart.

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Last write wins: skip an update that is older than what is stored.
create or replace function public.keep_newer_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.client_updated_at < old.client_updated_at then
    return null;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Recipe catalog (read-only for app users)
-- ---------------------------------------------------------------------------

create table public.recipes (
  id text primary key,
  title text not null,
  description text not null default '',
  image_url text not null,
  category text not null
    check (category in ('ulam', 'sabaw', 'almusal', 'merienda', 'gulay')),
  meal_types text[] not null
    check (meal_types <@ array['breakfast', 'lunch', 'dinner']),
  diet_tags text[] not null default '{}'
    check (diet_tags <@ array['vegan', 'vegetarian', 'glutenFree', 'keto', 'halal']),
  allergens text[] not null default '{}'
    check (allergens <@ array['milk', 'eggs', 'peanuts', 'nuts', 'sesame', 'soy', 'shellfish']),
  base_servings int not null check (base_servings > 0),
  -- Rough PHP cost. The app always shows it as "approx. ₱".
  est_cost_per_serving numeric(10, 2) not null check (est_cost_per_serving >= 0),
  prep_minutes int not null check (prep_minutes >= 0),
  cook_minutes int not null check (cook_minutes >= 0),
  calories_per_serving int not null check (calories_per_serving >= 0),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.recipe_ingredients (
  recipe_id text not null references public.recipes (id) on delete cascade,
  position int not null,
  name text not null,
  quantity numeric(10, 3) not null default 0 check (quantity >= 0),
  unit text not null default '',
  grocery_category text not null
    check (grocery_category in ('gulay', 'karne', 'isda', 'pantry', 'dairy')),
  primary key (recipe_id, position)
);

create table public.recipe_steps (
  recipe_id text not null references public.recipes (id) on delete cascade,
  position int not null,
  instruction text not null,
  timer_seconds int check (timer_seconds > 0),
  primary key (recipe_id, position)
);

create index recipes_updated_at_idx on public.recipes (updated_at);

create trigger recipes_touch
  before insert or update on public.recipes
  for each row execute function public.touch_updated_at();

-- Editing an ingredient or step counts as a change to its recipe, so the
-- app pulls the whole recipe again.
create or replace function public.touch_parent_recipe()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  update public.recipes
     set updated_at = now()
   where id = coalesce(new.recipe_id, old.recipe_id);
  return null;
end;
$$;

create trigger recipe_ingredients_touch_recipe
  after insert or update or delete on public.recipe_ingredients
  for each row execute function public.touch_parent_recipe();

create trigger recipe_steps_touch_recipe
  after insert or update or delete on public.recipe_steps
  for each row execute function public.touch_parent_recipe();

alter table public.recipes enable row level security;
alter table public.recipe_ingredients enable row level security;
alter table public.recipe_steps enable row level security;

create policy "Signed-in users read recipes"
  on public.recipes for select to authenticated using (true);
create policy "Signed-in users read ingredients"
  on public.recipe_ingredients for select to authenticated using (true);
create policy "Signed-in users read steps"
  on public.recipe_steps for select to authenticated using (true);

-- ---------------------------------------------------------------------------
-- User data
-- ---------------------------------------------------------------------------

create table public.profiles (
  user_id uuid primary key default auth.uid()
    references auth.users (id) on delete cascade,
  name text not null default '',
  household_size int not null default 4 check (household_size between 1 and 10),
  diet_tags text[] not null default '{}'
    check (diet_tags <@ array['vegan', 'vegetarian', 'glutenFree', 'keto', 'halal']),
  allergens text[] not null default '{}'
    check (allergens <@ array['milk', 'eggs', 'peanuts', 'nuts', 'sesame', 'soy', 'shellfish']),
  -- Null until onboarding is finished; the app shows onboarding until set.
  onboarded_at timestamptz,
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- One plan per user per week, keyed by the week's Monday.
create table public.meal_plans (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  week_start date not null check (extract(isodow from week_start) = 1),
  cooking_days text[] not null
    check (cooking_days <@ array['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday']),
  meal_types text[] not null
    check (meal_types <@ array['breakfast', 'lunch', 'dinner']),
  budget_min numeric(10, 2) not null default 0 check (budget_min >= 0),
  budget_max numeric(10, 2) not null default 0 check (budget_max >= budget_min),
  portions int not null default 4 check (portions between 1 and 20),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, week_start)
);

create table public.planned_meals (
  user_id uuid not null default auth.uid(),
  week_start date not null,
  day text not null
    check (day in ('monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday')),
  meal_type text not null check (meal_type in ('breakfast', 'lunch', 'dinner')),
  recipe_id text not null references public.recipes (id),
  portions int not null check (portions between 1 and 20),
  source text not null check (source in ('ai', 'manual')),
  is_locked boolean not null default false,
  ai_reason text,
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, week_start, day, meal_type),
  foreign key (user_id, week_start)
    references public.meal_plans (user_id, week_start) on delete cascade
);

-- "Bought" and "Already have" ticks on the week's grocery list. `item_key`
-- is groceryKey() from lib/core/utils/grocery_merger.dart.
create table public.grocery_checks (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  week_start date not null,
  item_key text not null,
  bought boolean not null default false,
  have boolean not null default false,
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, week_start, item_key)
);

-- Items the user added to the list themselves. The id is made on the phone,
-- so items added offline keep it.
create table public.custom_grocery_items (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  week_start date not null,
  name text not null check (length(trim(name)) > 0),
  quantity numeric(10, 3) not null default 0 check (quantity >= 0),
  unit text not null default '',
  category text not null
    check (category in ('gulay', 'karne', 'isda', 'pantry', 'dairy')),
  -- Rough PHP cost. The app always shows it as "approx. ₱".
  est_cost numeric(10, 2) not null default 0 check (est_cost >= 0),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.favourites (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  recipe_id text not null references public.recipes (id),
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  primary key (user_id, recipe_id)
);

create table public.chat_messages (
  id uuid primary key,
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  role text not null check (role in ('user', 'assistant')),
  text text not null,
  recipe_ids text[] not null default '{}',
  -- When the message was sent; keeps the chat in order across phones.
  sent_at timestamptz not null,
  client_updated_at timestamptz not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- Triggers, indexes and row-level security for every user table.
do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles', 'meal_plans', 'planned_meals', 'grocery_checks',
    'custom_grocery_items', 'favourites', 'chat_messages'
  ] loop
    execute format(
      'create trigger %1$s_keep_newer before insert or update on public.%1$I
         for each row execute function public.keep_newer_write()', t);
    execute format(
      'create index %1$s_pull_idx on public.%1$I (user_id, updated_at)', t);
    execute format('alter table public.%I enable row level security', t);
    execute format(
      'create policy "Users manage their own rows" on public.%I
         for all to authenticated
         using (user_id = (select auth.uid()))
         with check (user_id = (select auth.uid()))', t);
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- "Reset app data": soft-deletes the caller's data so every phone clears it
-- on its next sync. Runs as the caller, so row-level security still applies.
-- ---------------------------------------------------------------------------

create or replace function public.reset_my_data()
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  stamp timestamptz := now();
begin
  if uid is null then
    raise exception 'Not signed in';
  end if;

  update public.profiles
     set name = '', household_size = 4, diet_tags = '{}', allergens = '{}',
         onboarded_at = null, client_updated_at = stamp
   where user_id = uid;

  update public.planned_meals set deleted_at = stamp, client_updated_at = stamp
   where user_id = uid and deleted_at is null;
  update public.meal_plans set deleted_at = stamp, client_updated_at = stamp
   where user_id = uid and deleted_at is null;
  update public.grocery_checks set deleted_at = stamp, client_updated_at = stamp
   where user_id = uid and deleted_at is null;
  update public.custom_grocery_items set deleted_at = stamp, client_updated_at = stamp
   where user_id = uid and deleted_at is null;
  update public.favourites set deleted_at = stamp, client_updated_at = stamp
   where user_id = uid and deleted_at is null;
  update public.chat_messages set deleted_at = stamp, client_updated_at = stamp
   where user_id = uid and deleted_at is null;
end;
$$;

revoke execute on function public.reset_my_data() from public, anon;
grant execute on function public.reset_my_data() to authenticated;
