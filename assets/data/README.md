# Food calorie reference (`food_calories.csv`)

100 everyday foods eaten in Malaysia, with energy and macronutrients per
100 g. The app uses it to **cross-check Gemini's food photo estimates** and
to let users find a food by name when Gemini cannot be reached.

## Source

- **Tabel Komposisi Pangan Indonesia (TKPI)**, Indonesian Food Composition
  Table, Ministry of Health of the Republic of Indonesia
  (www.panganku.org).
- Taken from the cleaned copy on Kaggle: *Indonesian Food and Drink
  Nutrition Dataset* by Anas Fikri Hanif (2023), 1,346 foods,
  **licence CC0: Public Domain**.
  https://www.kaggle.com/datasets/anasfikrihanif/indonesian-food-and-drink-nutrition-dataset

The Malaysian Food Composition Database (MyFCD) was the first choice, but
its website (myfcd.moh.gov.my) could not be reached when this file was
made. Many dishes are shared between Indonesia and Malaysia (nasi uduk /
nasi lemak, rendang, soto, kangkung, pisang goreng), so TKPI is used as a
regional reference. Malaysian dishes missing from TKPI (for example roti
canai, satay, teh tarik, chicken rice) are left to Gemini's estimate.

## How the 100 foods were chosen

- Foods and drinks commonly eaten in Malaysia, as cooked or ready to eat.
- Rows whose values do not describe the food as eaten were left out, for
  example "Mie goreng" (468 kcal/100 g, dry instant noodles), "Pisang Siam
  goreng" (625 kcal/100 g) and tea and coffee rows that are powders.
- Values are copied unchanged from TKPI, by row id (`tkpi_id`), so every
  row can be traced to the source. English and Malay names and matching
  words (`aliases`) were added for this app.

## Columns

| Column | Meaning |
|---|---|
| `id` | Row number in this file |
| `tkpi_id` | Row id in the Kaggle TKPI dataset |
| `name_en`, `name_ms` | English and Malay names |
| `aliases` | Words that match this food (`;`-separated), e.g. `nasi lemak;coconut rice` |
| `kcal_per_100g` | Energy, kcal per 100 g |
| `protein_g`, `fat_g`, `carbs_g` | Grams per 100 g |
| `tkpi_name` | The food's name in TKPI (Indonesian) |
| `note` | Anything to know (e.g. "rice only") |

## Rebuilding

`tool/build_food_csv.js` lists the chosen foods by TKPI row id and writes
this file from the Kaggle `nutrition.csv`:

```
node tool/build_food_csv.js path/to/nutrition.csv assets/data/food_calories.csv
```

## How the app cross-checks

1. Gemini names each food in the photo and estimates its weight in grams.
2. Each name is matched to this table (English, Malay or an alias).
3. The table's calories for that weight are compared with Gemini's:
   within 30% → the table's value is used ("Checked with food database");
   further apart → both are shown and the user chooses; not in the table →
   Gemini's estimate is kept ("AI estimate only").
