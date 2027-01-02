# Prediabetes Diet Plate Plan · حمية ما قبل السكري

Flutter app (English and Arabic) for the prediabetes stage: build the plate,
follow 28 days of meals with the shopping list derived from them, look up the
glycemic index and load of 80 foods, and keep a weight and activity log you can
edit and delete.

**Status: 1.0.0+2. Nothing published. No store upload, no review submission.**

## What is in it

- **Plate builder**: 40 foods in three parts. Half vegetables, a quarter
  carbohydrate, a quarter protein. The app reads back the highest glycemic index
  among the carbohydrate foods chosen, and says whether the plate is balanced.
- **28-day plan**: breakfast, lunch and dinner every day; every carbohydrate in
  the plan has an index of 55 or less (a test enforces it); the shopping list for
  each week is derived from the plan, not typed beside it.
- **Glycemic index table**: 80 foods with index, serving and load, searchable,
  filtered by the three bands Harvard Health publishes (55 or less, 56 to 69,
  70 or more).
- **Weight and activity log**: add, edit and delete any line; change since the
  first entry; the 5% to 7% band; minutes in the last 7 days against 150. Free
  log holds 30 entries; Pro removes the limit, and a rewarded view adds 10.
- **Guide**: 13 short sections, each naming the page its facts come from.
- **Onboarding**, a first-entry explanation of the plate method, a daily
  reminder, and the standard shell: double-press to exit on home, back from a
  tab goes home, a slim bottom bar with the banner above it, and the paywall
  after onboarding with the launch price on its first close.

## Not included

- No diagnosis, no treatment, no promise of a result. The medical notice is on
  the first screen, the plan and the settings, and points at a specialist.
- No calories, no carb grams, no portion weights.
- No account, no server: everything stays on the phone.
- No AdMob record yet: the five placements are proved on Google's test units
  (see `docs/products-proposal.md`).

## Sources

- NIDDK, healthy living with diabetes (plate method):
  https://www.niddk.nih.gov/health-information/diabetes/overview/diet-eating-physical-activity
- CDC, diabetes meal planning:
  https://www.cdc.gov/diabetes/healthy-eating/diabetes-meal-planning.html
- CDC, prediabetes and the National DPP (5% to 7%, 150 minutes):
  https://www.cdc.gov/diabetes/prevention-type-2/prediabetes-prevent-type-2.html
- CDC, risk factors: https://www.cdc.gov/diabetes/risk-factors/index.html
- CDC, National Diabetes Prevention Program:
  https://www.cdc.gov/diabetes-prevention/index.html
- NIDDK, tests and diagnosis:
  https://www.niddk.nih.gov/health-information/diabetes/overview/tests-diagnosis
- NIDDK, preventing type 2 diabetes:
  https://www.niddk.nih.gov/health-information/diabetes/overview/preventing-type-2-diabetes
- Glycemic index and load values: Harvard Health, glycemic index and glycemic
  load for 100+ foods:
  https://www.harvardhealth.org/diseases-and-conditions/glycemic-index-and-glycemic-load-for-100-foods

## Gates

`flutter analyze` clean, and the suite runs the owner-rules guard, the
label-doubling walk in both languages, the glyph-coverage guard, the content
tests (28 days, three meals, index of 55 or less, 13 sourced sections), the log
tests and the exit-guard tests.

```bash
flutter pub get
flutter analyze
flutter test
```
