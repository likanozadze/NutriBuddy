#!/usr/bin/env python3
"""Makes NutriBuddyApp/Resources/BasicFoods.tsv, the foods the app can search offline.

Download the "Foundation Foods" and "SR Legacy" JSON files from
https://fdc.nal.usda.gov/download-datasets, unzip them, then run:

    python3 Tools/make_basic_foods.py foundation.json sr_legacy.json NutriBuddyApp/Resources/BasicFoods.tsv

USDA FoodData Central data is in the public domain (CC0 1.0).

Columns: id, name, extra search words, order, then kcal, protein, carbs, fat,
fiber and sugar per 100 g. Fiber is empty when USDA has no number for it. Foods with a lower order are shown first.
"""
import json
import re
import sys

PROTEIN, FAT, CARBS, CARBS_SUMMED, FIBER, SUGAR = 1003, 1004, 1005, 1050, 1079, 2000
# Newer foods have no plain "Energy" value, only one of the two Atwater ones.
ENERGY = [1008, 2048, 2047]

# Group names that only hide the food's own name: "Fish, salmon, raw".
GROUPS = ["Beverages", "Candies", "Cereals ready-to-eat", "Cereals", "Crustaceans", "Fast foods",
          "Fast Foods", "Fish", "Mollusks", "Nuts", "Seeds", "Snacks", "Spices"]

LOW_CATEGORIES = {"Baby Foods": 14, "American Indian/Alaska Native Foods": 12, "Fast Foods": 6,
                  "Restaurant Foods": 6, "Snacks": 2, "Sweets": 1}
LOW_WORDS = ["dehydrated", "dried", "powder", "powdered", "imitation", "canned", "frozen", "substitute",
             "flour", "mix", "babyfood", "infant", "giblets", "skin only", "with salt", "low sodium",
             "pickled", "alaska native", "navajo", "puffed", "freeze-dried", "unprepared", "stabilized"]

# Everyday foods, by the start of their USDA name. They come before less common ones.
EVERYDAY = """
Bananas, raw|Apples, raw, with skin|Oranges, raw, all commercial|Strawberries, raw|Blueberries, raw|Raspberries, raw
Grapes, red or green|Pears, raw|Peaches, yellow, raw|Kiwifruit, green, raw|Mangos, raw|Pineapple, raw, all|Watermelon, raw
Lemons, raw, without|Avocados, raw, all|Pomegranates, raw|Cherries, sweet, raw|Plums, raw|Melons, cantaloupe, raw|Apricots, raw
Egg, whole, raw, fresh|Egg, whole, cooked, hard|Egg, whole, cooked, fried|Egg, whole, cooked, scrambled
Chicken, broilers or fryers, breast, meat only, cooked, roasted|Chicken, broiler or fryers, breast, skinless, boneless, meat only, raw
Chicken, broilers or fryers, thigh, meat only, cooked, roasted|Chicken, broilers or fryers, dark meat, drumstick, meat only, cooked, roasted
Rice, white, long-grain, regular, enriched, cooked|Rice, white, long-grain, regular, raw, enriched|Rice, brown, long-grain, cooked
Milk, whole, 3.25% milkfat, with added vitamin D|Milk, reduced fat, fluid, 2% milkfat, with added vitamin A and|Milk, lowfat, fluid, 1%
Bread, white, commercially|Bread, whole-wheat, commercially prepared|Bread, rye|Yogurt, plain, whole milk|Yogurt, Greek, plain, whole
Yogurt, Greek, plain, nonfat|Yogurt, plain, low fat|Cheese, cheddar (|Cheese, cheddar|Cheese, mozzarella, whole milk|Cheese, feta|Cheese, parmesan, grated
Cheese, cottage, creamed, large|Cheese, ricotta, whole|Cheese, cream|Cheese, gouda|Potatoes, flesh and skin, raw|Potatoes, boiled, cooked without skin, flesh, without salt
Potatoes, baked, flesh and skin, without salt|Sweet potato, raw|Sweet potato, cooked, baked in skin, flesh, without|Fish, salmon, Atlantic, farmed, cooked
Fish, salmon, Atlantic, farmed, raw|Fish, tuna, light, canned in water, drained|Fish, tuna, fresh, yellowfin, raw|Fish, cod, Atlantic, raw
Crustaceans, shrimp, cooked|Crustaceans, shrimp, raw|Beef, ground, 80% lean meat / 20% fat, raw|Beef, ground, 90% lean meat / 10% fat, raw
Beef, ground, 80% lean meat / 20% fat, patty, cooked, broiled|Turkey, Ground, cooked|Turkey, Ground, raw|Pork, fresh, ground, cooked|Pork, cured, bacon, cooked, baked
Ham, sliced, regular|Beverages, coffee, brewed, prepared with tap|Beverages, tea, black, brewed, prepared with tap water|Beverages, tea, green, brewed, regular
Tomatoes, red, ripe, raw, year|Cucumber, with peel, raw|Onions, raw|Carrots, raw|Broccoli, raw|Broccoli, cooked, boiled, drained, without|Spinach, raw|Garlic, raw
Lettuce, cos or romaine, raw|Lettuce, iceberg|Peppers, sweet, red, raw|Peppers, sweet, green, raw|Mushrooms, white, raw|Eggplant, raw|Squash, summer, zucchini, includes skin, raw
Cabbage, raw|Cauliflower, raw|Beets, raw|Beets, cooked|Corn, sweet, yellow, raw|Corn, sweet, yellow, cooked, boiled, drained, without|Peas, green, raw|Radishes, raw
Pasta, cooked, enriched, without|Pasta, dry, enriched|Butter, salted|Butter, without salt|Oil, olive, salad|Oil, sunflower, linoleic, (approx
Cereals, oats, regular and quick, not fortified, dry|Cereals, oats, regular and quick, unenriched, cooked with water (includes boiling and microwaving), without
Nuts, almonds|Nuts, walnuts, english|Nuts, cashew nuts, raw|Nuts, hazelnuts or filberts|Peanuts, all types, raw|Peanut butter, smooth style, with salt
Lentils, mature seeds, cooked, boiled, without|Lentils, raw|Chickpeas (garbanzo beans, bengal gram), mature seeds, cooked, boiled, without
Beans, kidney, red, mature seeds, cooked, boiled, without|Beans, kidney, all types, mature seeds, cooked, boiled, without|Beans, black, mature seeds, cooked, boiled, without|Hummus, commercial
Tofu, raw, firm|Sugars, granulated|Honey|Chocolate, dark, 70-85%|Candies, milk chocolate|Mayonnaise|Salad dressing, mayonnaise, regular|Catsup
Pizza, cheese topping, regular|Cream, sour, cultured|Cream, fluid, heavy
Buckwheat groats, roasted, cooked|Quinoa, cooked|Wheat flour, white, all-purpose, enriched, bleached|Orange juice, raw|Apple juice, canned or bottled, unsweetened, without
Ice creams, vanilla|Snacks, popcorn, air|Croissants, butter|Beverages, water, tap, drinking|Beverages, carbonated, cola, regular
""".replace("\n", "|").strip("|").split("|")

# Other names people search for.
OTHER_NAMES = {"catsup": "ketchup", "eggplant": "aubergine", "zucchini": "courgette", "shrimp": "prawn",
               "yogurt": "yoghurt", "arugula": "rocket", "beets": "beetroot", "corn, sweet": "maize",
               "ground": "minced", "oats": "oatmeal porridge", "garbanzo": "chickpea", "potatoes, french": "chips"}


def words(text):
    return re.findall(r"[a-z0-9%]+", text.lower())


def tidy(name):
    """Returns the name to show and the words taken out that people may still search for."""
    name = re.sub(r"\s*\(Includes foods for USDA's Food Distribution Program\)", "", name, flags=re.I)
    name = re.sub(r"\bbroilers? or fryers?, ", "", name, flags=re.I)
    name = re.sub(r"\s+", " ", name).strip().rstrip(".")
    for group in GROUPS:
        if name.startswith(group + ", "):
            rest = name[len(group) + 2:]
            return rest[0].upper() + rest[1:], group.lower()
    return name, ""


def order(name, original, category, everyday):
    text = original.lower()
    value = 0.5 * len(words(name)) + LOW_CATEGORIES.get(category, 0)
    value += 2.5 * sum(1 for word in LOW_WORDS if re.search(r"\b" + re.escape(word) + r"\b", text))
    if re.search(r"\b[A-Z]{4,}\b", original):  # Brand names are in capitals.
        value += 6
    return value - (14 if everyday else 0)


def main(foundation_path, legacy_path, output_path):
    rows, seen, foods = [], set(), []
    for path in (legacy_path, foundation_path):
        with open(path, encoding="utf-8") as file:
            foods += next(iter(json.load(file).values()))
    # Each everyday entry stands for one food: the shortest name that fits.
    everyday, unused = set(), []
    for start in EVERYDAY:
        names = [food["description"] for food in foods if food["description"].startswith(start)]
        if names:
            everyday.add(min(names, key=len))
        else:
            unused.append(start)
    for food in foods:
        amounts = {n["nutrient"]["id"]: n["amount"] for n in food["foodNutrients"] if "amount" in n}
        energy = next((amounts[i] for i in ENERGY if i in amounts), None)
        carbs = amounts.get(CARBS, amounts.get(CARBS_SUMMED))
        if energy is None or carbs is None or PROTEIN not in amounts or FAT not in amounts:
            continue  # Never show a food with made-up zeros.
        original = food["description"]
        name, extra = tidy(original)
        extra = " ".join([extra] + [other for word, other in OTHER_NAMES.items() if re.search(r"\b" + word, name.lower())]).strip()
        key = tuple(sorted(words(name)))
        if key in seen:
            continue
        seen.add(key)
        category = (food.get("foodCategory") or {}).get("description", "")
        values = [energy, amounts[PROTEIN], carbs, amounts[FAT], amounts.get(FIBER), amounts.get(SUGAR, 0)]
        rows.append([str(food["fdcId"]), name, extra, f"{order(name, original, category, original in everyday):g}"]
                    + ["" if value is None else f"{max(value, 0):.2f}".rstrip("0").rstrip(".") for value in values])
    rows.sort(key=lambda row: (float(row[3]), row[1]))
    with open(output_path, "w", encoding="utf-8") as file:
        file.writelines("\t".join(row) + "\n" for row in rows)
    print(f"{len(rows)} foods. Everyday names not found: {unused or 'none'}")


if __name__ == "__main__":
    main(*sys.argv[1:])
