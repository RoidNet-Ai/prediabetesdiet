# Prediabetes Diet Plate Plan

Flutter app (English and Arabic): plate method builder, 28-day meal plans with shopping lists, glycemic index table, weight and activity log.

**Status: v1.3 (guide 11 -> 13 sections, +2 original EN+AR: eating out with prediabetes, reading labels; fixed 28-day plan labels that still said 14-day). Nothing published.**

> **tools/gen_data.py regenerates stale pre-v1.2 assets (14-day plan).** Extra guide sections live in `tools/extra_guide.json`; the 28-day `assets/pre/plan.json` is the source of truth. Do not run the generator without restoring the plan afterward.

## What is in it
- Plate builder: half nonstarchy vegetables, one quarter carb foods, one quarter protein (40 foods to tap)
- 28 days of breakfast, lunch and dinner ideas; every plan carb has a glycemic index of 55 or less; lunch and dinner differ in protein and carb each day; shopping list for week 1 and week 2
- Glycemic index table: 80 generic foods with GI, serving and glycemic load; search and low (55 or less), medium (56 to 69), high (70 or more) filter
- Weight and activity log (free limit 30 visible entries, rest behind Pro): change since first entry, 5% to 7% of starting weight range, minutes in the last 7 days against 150
- Guide: 11 sections with the source named in each (5 added in this pass from CDC and NIDDK pages, kept in tools/extra_guide.json; re-run the merge after regenerating). 11 tests, including GI limits, shopping counts and log math
- Store assets, fastlane metadata (EN/AR), AdMob and RevenueCat placeholders (pro_weekly, monthly, yearly, lifetime)

## Sources
- NIDDK, Healthy Living with Diabetes (plate method): https://www.niddk.nih.gov/health-information/diabetes/overview/diet-eating-physical-activity
- CDC, Diabetes meal planning: https://www.cdc.gov/diabetes/healthy-eating/diabetes-meal-planning.html
- CDC, Prediabetes and the National DPP (5% to 7% weight loss, 150 minutes a week): https://cdc.gov/diabetes/prevention-type-2/prediabetes-prevent-type-2.html
- Glycemic index values: Harvard Health Publishing, glycemic index and glycemic load for 100 foods (cites the 2008 international tables). A university publisher, not a government source.
- The medium band (56 to 69) is the in-between range; low and high cut-offs are stated by Harvard.

## Not included
- No calories, carb grams or portion weights in the plans
- No cure or reversal claims; general information, not medical advice
- No charts, no export, no CI, no signing keys

## Source differences
CDC lists age 45 or older as a risk factor for prediabetes and type 2; NIDDK lists age 35 or older for insulin resistance and prediabetes. Shown as published, none picked. The National DPP is a US program.
