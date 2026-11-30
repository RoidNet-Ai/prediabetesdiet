# Writes assets/pre/{gi,items,plan,guide}.json and lib/l10n/strings.dart.
# GI/GL values: Harvard Health "Glycemic index and glycemic load for 100+ foods" (2015), which
# cites Atkinson et al. 2008 international tables. Brand items and implausible rows left out.
# Plate method: NIDDK "Healthy Living with Diabetes" and CDC "Diabetes Meal Planning".
import json, re
# id, en, ar, gi, serving, unit, gl
GI = [
('sponge','Sponge cake, plain','كعكة إسفنجية سادة',46,63,'g',17),
('waffle','Waffles','وافل',76,35,'g',10),
('bagel','Bagel, white','بيغل أبيض',72,70,'g',25),
('baguette','Baguette, white','باغيت أبيض',95,30,'g',14),
('barley_bread','Coarse barley bread','خبز الشعير الخشن',34,30,'g',7),
('bun','Hamburger bun','خبز البرغر',61,30,'g',9),
('pumpernickel','Pumpernickel bread','خبز البمبرنكل',56,30,'g',7),
('white_bread','White wheat bread','خبز القمح الأبيض',75,30,'g',11),
('ww_bread','Whole wheat bread','خبز القمح الكامل',69,30,'g',9),
('wg_bread','100% whole grain bread','خبز الحبوب الكاملة 100%',51,30,'g',7),
('pita','Pita bread, white','خبز pita أبيض',68,30,'g',10),
('corn_tortilla','Corn tortilla','تورتيلا الذرة',52,50,'g',12),
('wheat_tortilla','Wheat tortilla','تورتيلا القمح',30,50,'g',8),
('apple_juice','Apple juice, unsweetened','عصير تفاح بدون سكر',41,250,'mL',12),
('orange_juice','Orange juice, unsweetened','عصير برتقال بدون سكر',50,250,'mL',12),
('tomato_juice','Tomato juice, no sugar added','عصير طماطم بدون سكر مضاف',38,250,'mL',4),
('cola','Cola soft drink','مشروب غازي بالكولا',63,250,'mL',16),
('bran_cereal','Bran cereal','حبوب النخالة',44,30,'g',9),
('cornflakes','Cornflakes','رقائق الذرة',81,30,'g',20),
('muesli','Muesli','موسلي',56,30,'g',10),
('oatmeal','Oatmeal','شوفان',55,250,'g',13),
('instant_oats','Instant oatmeal','شوفان فوري',79,250,'g',21),
('puffed_wheat','Puffed wheat cereal','رقائق القمح المنفوخ',80,30,'g',17),
('barley','Pearled barley','شعير مقشر',25,150,'g',11),
('corn_cob','Sweet corn on the cob','ذرة حلوة',48,60,'g',14),
('couscous','Couscous','كسكس',65,150,'g',9),
('quinoa','Quinoa','كينوا',53,150,'g',13),
('white_rice','White rice, boiled','أرز أبيض مسلوق',72,150,'g',29),
('brown_rice','Brown rice, steamed','أرز بني مطبوخ بالبخار',50,150,'g',16),
('parboiled_rice','Parboiled white rice','أرز أبيض مجروش جزئياً',38,150,'g',14),
('wheat_kernels','Whole wheat kernels','حبوب القمح الكاملة',45,50,'g',15),
('bulgur','Bulgur','برغل',47,150,'g',12),
('graham','Graham crackers','بسكويت غراهام',74,25,'g',13),
('rice_cakes','Rice cakes','كعك الأرز',82,25,'g',17),
('rye_crisps','Rye crisps','مقرمشات الجاودار',64,25,'g',11),
('soda_crackers','Soda crackers','بسكويت مملح',74,25,'g',12),
('shortbread','Shortbread cookies','بسكويت الزبدة',64,25,'g',10),
('ice_cream','Ice cream, regular','آيس كريم عادي',62,50,'g',8),
('milk_full','Milk, full-fat','حليب كامل الدسم',31,250,'mL',4),
('milk_skim','Milk, skim','حليب خالي الدسم',31,250,'mL',4),
('yogurt_fruit','Reduced-fat yogurt with fruit','زبادي قليل الدسم بالفاكهة',33,200,'g',11),
('apple','Apple','تفاح',36,120,'g',5),
('banana','Banana','موز',48,120,'g',11),
('dates','Dates, dried','تمر مجفف',42,60,'g',18),
('grapefruit','Grapefruit','جريب فروت',25,120,'g',3),
('grapes','Grapes, black','عنب أسود',59,120,'g',11),
('orange','Orange','برتقال',45,120,'g',5),
('peach','Peach','خوخ',42,120,'g',5),
('peach_canned','Peach, canned in light syrup','خوخ معلب بشراب خفيف',52,120,'g',9),
('pear','Pear','كمثرى',38,120,'g',4),
('prunes','Prunes, pitted','برقوق مجفف منزوع النوى',29,60,'g',10),
('raisins','Raisins','زبيب',64,60,'g',28),
('watermelon','Watermelon','بطيخ',72,120,'g',4),
('baked_beans','Baked beans','فاصوليا مطبوخة بالصلصة',40,150,'g',6),
('blackeyed','Black-eyed peas','لوبيا',50,150,'g',15),
('black_beans','Black beans','فاصوليا سوداء',30,150,'g',7),
('chickpeas_canned','Chickpeas, canned','حمص معلب',42,150,'g',9),
('navy_beans','Navy beans','فاصوليا بيضاء صغيرة',39,150,'g',12),
('kidney_beans','Kidney beans','فاصوليا حمراء',34,150,'g',9),
('lentils','Lentils','عدس',28,150,'g',5),
('soy_beans','Soy beans','فول الصويا',15,150,'g',1),
('cashews','Cashews, salted','كاجو مملح',22,50,'g',3),
('peanuts','Peanuts','فول سوداني',13,50,'g',1),
('fettuccine','Fettuccine','فيتوتشيني',32,180,'g',15),
('macaroni','Macaroni','معكرونة مكرونة',50,180,'g',24),
('spaghetti','Spaghetti, white, boiled','سباغيتي بيضاء مسلوقة',46,180,'g',22),
('spaghetti_wg','Spaghetti, whole-grain, boiled','سباغيتي كاملة الحبوب مسلوقة',42,180,'g',17),
('corn_chips','Corn chips, plain, salted','رقائق الذرة المملحة',42,50,'g',11),
('popcorn','Microwave popcorn, plain','فشار ميكروويف سادة',65,20,'g',7),
('potato_chips','Potato chips','رقائق البطاطس',56,50,'g',12),
('pretzels','Pretzels, oven-baked','بريتزل مخبوز',83,30,'g',16),
('peas','Green peas','بازلاء خضراء',54,80,'g',4),
('carrots','Carrots','جزر',39,80,'g',2),
('parsnips','Parsnips','جزر أبيض (بقدونس جذري)',52,80,'g',4),
('potato_boiled','Boiled white potato','بطاطس بيضاء مسلوقة',82,150,'g',21),
('potato_instant','Instant mashed potato','بطاطس مهروسة فورية',87,150,'g',17),
('sweet_potato','Sweet potato','بطاطا حلوة',70,150,'g',22),
('yam','Yam','يام',54,150,'g',20),
('hummus','Hummus','حمص بالطحينة',6,30,'g',0),
('honey','Honey','عسل',61,25,'g',12),
]
gi = [dict(id=i,en=e,ar=a,gi=g,srv=s,u=u,gl=l) for i,e,a,g,s,u,l in GI]
assert len({x['id'] for x in gi})==len(gi)
GID={x['id']:x for x in gi}
json.dump(gi, open('assets/pre/gi.json','w',encoding='utf8'), ensure_ascii=False, indent=0)

# plate items: id, en, ar, section, gi id (carb items must be low GI, <=55)
V='veg';C='carb';P='pro'
IT = [
('salad','Mixed salad greens','سلطة خضراء مشكلة',V,None),('green_beans','Green beans','فاصوليا خضراء',V,None),
('broccoli','Broccoli','بروكلي',V,None),('cauliflower','Cauliflower','قرنبيط',V,None),('zucchini','Zucchini','كوسا',V,None),
('peppers','Bell peppers','فلفل رومي',V,None),('tomcuc','Tomato and cucumber','طماطم وخيار',V,None),('spinach','Spinach','سبانخ',V,None),
('cabbage','Cabbage','ملفوف',V,None),('mushrooms','Mushrooms','فطر',V,None),('eggplant','Eggplant','باذنجان',V,None),
('okra','Okra','بامية',V,None),('asparagus','Asparagus','هليون',V,None),('radish_lettuce','Lettuce and radish','خس وفجل',V,None),
('oatmeal','Oatmeal','شوفان',C,'oatmeal'),('wg_bread','100% whole grain bread','خبز الحبوب الكاملة 100%',C,'wg_bread'),
('apple','Apple','تفاح',C,'apple'),('pear','Pear','كمثرى',C,'pear'),('orange','Orange','برتقال',C,'orange'),('peach','Peach','خوخ',C,'peach'),
('grapefruit','Grapefruit','جريب فروت',C,'grapefruit'),('yogurt','Reduced-fat yogurt','زبادي قليل الدسم',C,'yogurt_fruit'),
('corn_tortilla','Corn tortilla','تورتيلا الذرة',C,'corn_tortilla'),('brown_rice','Brown rice','أرز بني',C,'brown_rice'),
('spaghetti_wg','Whole-grain spaghetti','سباغيتي كاملة الحبوب',C,'spaghetti_wg'),('quinoa','Quinoa','كينوا',C,'quinoa'),
('bulgur','Bulgur','برغل',C,'bulgur'),('barley','Pearled barley','شعير مقشر',C,'barley'),('lentils_c','Lentils','عدس',C,'lentils'),
('kidney_c','Kidney beans','فاصوليا حمراء',C,'kidney_beans'),('milk','Skim milk','حليب خالي الدسم',C,'milk_skim'),
('eggs','Eggs','بيض',P,None),('chicken','Grilled chicken','دجاج مشوي',P,None),('fish','Baked fish','سمك مخبوز',P,None),
('tofu','Tofu','توفو',P,None),('turkey','Turkey breast','صدر ديك رومي',P,None),('black_beans_p','Black beans','فاصوليا سوداء',P,None),
('chickpeas_p','Chickpeas','حمص',P,None),('cottage','Low-fat cottage cheese','جبن قريش قليل الدسم',P,None),
('lean_beef','Lean beef','لحم بقري قليل الدهن',P,None),
]
items=[dict(id=i,en=e,ar=a,sec=s,gi=g) for i,e,a,s,g in IT]
for it in items:
    if it['sec']==C: assert it['gi'] in GID and GID[it['gi']]['gi']<=55, it
IDS={i['id']:i for i in items}
sec=lambda s:[i['id'] for i in items if i['sec']==s]
vegB=['tomcuc','spinach','peppers','mushrooms','radish_lettuce']
carbB=['oatmeal','wg_bread','apple','pear','orange','yogurt','corn_tortilla','peach']
proB=['eggs','tofu','cottage','eggs','turkey']
vegM=[x for x in sec(V)]
carbM=['brown_rice','spaghetti_wg','quinoa','bulgur','barley','lentils_c','kidney_c','corn_tortilla','wg_bread']
proM=['chicken','fish','tofu','turkey','black_beans_p','chickpeas_p','lean_beef','eggs','fish','chicken','tofu','chickpeas_p','turkey','fish']
def pick(pool,i,stride=1,off=0): return pool[(i*stride+off)%len(pool)]
days=[]
for d in range(14):
    b=dict(v=[pick(vegB,d,1,0)],c=[pick(carbB,d,3,1)],p=[pick(proB,d,1,d//5)])
    l=dict(v=[pick(vegM,d,1,0),pick(vegM,d,1,5)],c=[pick(carbM,d,1,0)],p=[pick(proM,d,1,2)])
    n=dict(v=[pick(vegM,d,2,3),pick(vegM,d,3,7)],c=[pick(carbM,d,1,4)],p=[pick(proM,d,1,5)])
    for m in (l,n):
        if m['v'][0]==m['v'][1]: m['v'][1]=vegM[(vegM.index(m['v'][1])+1)%len(vegM)]
    days.append(dict(day=d+1,b=b,l=l,d=n))
# no meal repeats the same vegetable twice, no day repeats the same protein at lunch and dinner
for dd in days:
    for m in 'bld': assert len(set(dd[m]['v']))==len(dd[m]['v'])
    assert dd['l']['p']!=dd['d']['p'], dd
    assert dd['l']['c']!=dd['d']['c'], dd
json.dump(dict(items=items,days=days), open('assets/pre/plan.json','w',encoding='utf8'), ensure_ascii=False, indent=0)

G=[
('what','CDC-P','What prediabetes is','ما هو ما قبل السكري',
 'With prediabetes, blood sugar levels are higher than normal but not high enough for a type 2 diabetes diagnosis. You can have it for years without clear symptoms, so it often goes unnoticed until problems such as type 2 diabetes appear. A simple blood sugar test shows whether you have it: ask your doctor if you should be tested.',
 'في مرحلة ما قبل السكري يكون سكر الدم أعلى من الطبيعي لكنه ليس مرتفعاً بما يكفي لتشخيص السكري من النوع 2. قد تعيش معه سنوات دون أعراض واضحة، فيمر غالباً دون ملاحظة حتى تظهر مشكلات مثل السكري من النوع 2. يكشف اختبار بسيط لسكر الدم وجوده: اسأل طبيبك هل يجب أن تُفحص.'),
('plate','NIDDK-H','The plate method','طريقة الطبق',
 'The plate method helps you control portions without counting or measuring. Use a 9-inch plate. Fill half with nonstarchy vegetables such as leafy greens, peppers, carrots or green beans. Fill one quarter with carb foods that are high in fiber, such as brown rice, whole grains, beans or fruit. Fill one quarter with protein foods such as lean meat, fish, dairy, tofu or other soy products. Add water or another zero-calorie drink. If you are not taking insulin, you may not need to count carbs when you use the plate method.',
 'تساعدك طريقة الطبق على ضبط الحصص دون عدّ أو قياس. استخدم طبقاً قطره 9 بوصات. املأ نصفه بخضار غير نشوية مثل الورقيات والفلفل والجزر والفاصوليا الخضراء. املأ ربعه بأطعمة كربوهيدرات غنية بالألياف مثل الأرز البني والحبوب الكاملة والبقوليات والفاكهة. املأ ربعه بأطعمة بروتينية مثل اللحم قليل الدهن والسمك والألبان والتوفو ومنتجات الصويا. أضف الماء أو مشروباً خالياً من السعرات. إذا كنت لا تستخدم الإنسولين فقد لا تحتاج إلى عدّ الكربوهيدرات مع طريقة الطبق.'),
('carbs','CDC-M','Which foods count as carbs','ما الأطعمة التي تُعد كربوهيدرات',
 'Carbohydrates raise blood sugar. How fast they do depends on the food and on what you eat it with; for example, fruit juice raises blood sugar faster than a whole piece of fruit. Foods higher in carbs include grains, starchy vegetables such as potatoes and peas, rice, pasta, beans, fruit and yogurt. A cup of milk also counts as a carb food. Eating about the same amount of carbs at each meal can help. A meal plan with fewer added sugars and refined grains, such as white bread, rice and pasta, is part of the advice.',
 'ترفع الكربوهيدرات سكر الدم، وتختلف سرعة ذلك حسب الطعام وما تأكله معه؛ فمثلاً يرفع عصير الفاكهة سكر الدم أسرع من حبة الفاكهة كاملة. من الأطعمة الأعلى كربوهيدرات: الحبوب والخضار النشوية كالبطاطس والبازلاء والأرز والمعكرونة والبقوليات والفاكهة والزبادي. كوب الحليب يُعد أيضاً طعاماً كربوهيدراتياً. قد يفيد تناول كمية متقاربة من الكربوهيدرات في كل وجبة. ومن النصائح خطة وجبات بسكريات مضافة أقل وحبوب مكررة أقل مثل الخبز الأبيض والأرز والمعكرونة.'),
('move','CDC-P','Weight and activity','الوزن والنشاط',
 'CDC says two changes can help lower the risk of type 2 diabetes with prediabetes: losing a small amount of weight if you have overweight, and regular physical activity. A small amount of weight loss means around 5% to 7% of your body weight, about 10 to 14 pounds for a 200-pound person. Regular activity means at least 150 minutes a week of brisk walking or a similar activity, for example 30 minutes a day, 5 days a week. CDC adds that its National Diabetes Prevention Program can lower the risk of type 2 diabetes by 58% (71% if you are over 60). The Log tab tracks both numbers.',
 'تقول CDC إن تغييرين قد يساعدان في خفض خطر السكري من النوع 2 مع ما قبل السكري: خسارة قدر صغير من الوزن عند زيادة الوزن، والنشاط البدني المنتظم. القدر الصغير يعني نحو 5% إلى 7% من وزن الجسم، أي نحو 10 إلى 14 رطلاً لمن يزن 200 رطل. والنشاط المنتظم يعني 150 دقيقة أسبوعياً على الأقل من المشي السريع أو نشاط مماثل، مثلاً 30 دقيقة يومياً 5 أيام. وتضيف CDC أن برنامجها الوطني للوقاية من السكري يمكن أن يخفض الخطر بنسبة 58% (71% فوق سن 60). يتابع تبويب السجل الرقمين.'),
('gi','GI','Glycemic index','المؤشر الجلايسيمي',
 'The glycemic index (GI) ranks foods by how slowly or quickly they raise blood glucose, with glucose = 100. Low GI is 55 or less, high GI is 70 or more, and 56 to 69 is in between. Glycemic load (GL) also takes the serving size into account. Harvard Health advises choosing low-GI foods instead of high-GI ones and going easy on those in between. GI values vary with how a food is grown, cooked and eaten, so the table is a guide, not a promise. The table in this app is a list of 80 foods from Harvard Health, which draws on the international GI tables.',
 'يرتّب المؤشر الجلايسيمي (GI) الأطعمة حسب بطء أو سرعة رفعها لسكر الدم، والجلوكوز = 100. المنخفض 55 أو أقل، والمرتفع 70 أو أكثر، وما بين 56 و69 متوسط. أما الحمل الجلايسيمي (GL) فيأخذ حجم الحصة في الحسبان. تنصح Harvard Health باختيار الأطعمة منخفضة المؤشر بدل مرتفعته والتخفيف من المتوسطة. تختلف القيم حسب زراعة الطعام وطهيه وطريقة تناوله، فالجدول دليل وليس وعداً. جدول التطبيق قائمة من 80 طعاماً من Harvard Health المستندة إلى الجداول الدولية للمؤشر.'),
('app','APP','How the plans work','كيف تعمل الخطط',
 'Each day in the 14-day plan has breakfast, lunch and dinner built on the plate method: nonstarchy vegetables for half, a carb food for a quarter and a protein food for a quarter. Every carb food in the plans has a glycemic index of 55 or less in the table. The app does not count calories, carbs or portions in grams, and it does not say how much of each food to eat. Your doctor or a dietitian can set carb targets and a meal plan for you.',
 'كل يوم في خطة الـ 14 يوماً يضم فطوراً وغداءً وعشاءً مبنية على طريقة الطبق: خضار غير نشوية للنصف، وطعام كربوهيدراتي للربع، وطعام بروتيني للربع. كل طعام كربوهيدراتي في الخطط مؤشره الجلايسيمي 55 أو أقل في الجدول. لا يحسب التطبيق السعرات أو الكربوهيدرات أو الحصص بالغرام، ولا يحدد كمية كل طعام. يستطيع طبيبك أو أخصائي التغذية تحديد أهداف الكربوهيدرات وخطة وجبات لك.'),
]
assert '80 foods' in G[4][4] and len(GI)==80, len(GI)
json.dump([dict(id=i,src=s,title=dict(en=te,ar=ta),body=dict(en=be,ar=ba)) for i,s,te,ta,be,ba in G], open('assets/pre/guide.json','w',encoding='utf8'), ensure_ascii=False, indent=1)

src=open('lib/l10n/strings.dart',encoding='utf8').read()
KEEP='tabMore all cancel save logDelete logClear srcLabel proSupport paywallRestore getPro proUnavailable sources language about'.split()
lines=src.split('\n'); head=lines[:lines.index("  static const Map<String, Map<String, String>> _v = {")+1]
kept=[l for l in lines if (m:=re.match(r"    '(\w+)':",l)) and m.group(1) in KEEP]; assert len(kept)==len(KEEP)
def q(s): return "'"+s.replace('\\','\\\\').replace("'","\\'").replace('$','\\$')+"'"
N={
'appTitle':('Prediabetes Diet Plate Plan','حمية ما قبل السكري وخطة الطبق'),
'tabPlate':('Plate','الطبق'),'tabPlans':('Plans','الخطط'),'tabGi':('GI table','جدول GI'),'tabLog':('Log','السجل'),
'plateTitle':('Plate method','طريقة الطبق'),
'plateIntro':('Half nonstarchy vegetables, one quarter carb foods, one quarter protein. Tap foods to build a plate.','نصف خضار غير نشوية، وربع كربوهيدرات، وربع بروتين. اضغط على الأطعمة لتبني طبقك.'),
'secVeg':('Nonstarchy vegetables (half)','خضار غير نشوية (النصف)'),'secCarb':('Carb foods (quarter)','أطعمة كربوهيدرات (ربع)'),'secPro':('Protein foods (quarter)','أطعمة بروتين (ربع)'),
'plateEmpty':('+','+'),'plateClear':('Clear plate','أفرغ الطبق'),
'plateWater':('Add water or a zero-calorie drink.','أضف الماء أو مشروباً خالياً من السعرات.'),
'plateNote':('Carb foods listed here all have a glycemic index of 55 or less. Beans can also count as protein. Portion sizes are not computed.','كل الأطعمة الكربوهيدراتية هنا مؤشرها الجلايسيمي 55 أو أقل. يمكن عدّ البقوليات بروتيناً أيضاً. لا تُحسب أحجام الحصص.'),
'plansTitle':('14-day plate plans','خطط الطبق لـ 14 يوماً'),'dayN':('Day','اليوم'),'weekN':('Week','الأسبوع'),
'breakfast':('Breakfast','الفطور'),'lunch':('Lunch','الغداء'),'dinner':('Dinner','العشاء'),
'shopping':('Shopping list','قائمة التسوق'),'shopNote':('Items used in this week, with the number of meals each appears in.','الأصناف المستخدمة في هذا الأسبوع مع عدد الوجبات التي تظهر فيها.'),
'planNote':('Original plate-method meals. Quantities, calories and carbs are not computed. Ask your doctor or dietitian for your targets.','وجبات أصلية بطريقة الطبق. لا تُحسب الكميات والسعرات والكربوهيدرات. اسأل طبيبك أو أخصائي التغذية عن أهدافك.'),
'meals':('meals','وجبات'),
'giTitle':('Glycemic index table','جدول المؤشر الجلايسيمي'),'giSearch':('Search foods','ابحث عن طعام'),
'giLow':('Low (55 or less)','منخفض (55 أو أقل)'),'giMed':('Medium (56 to 69)','متوسط (56 إلى 69)'),'giHigh':('High (70 or more)','مرتفع (70 أو أكثر)'),
'giIntro':('GI: glucose = 100. GL: glycemic load for the serving shown. Values vary with ripeness, cooking and what you eat with the food.','GI: الجلوكوز = 100. GL: الحمل الجلايسيمي للحصة المعروضة. تختلف القيم حسب النضج والطهي وما يؤكل مع الطعام.'),
'serving':('Serving','الحصة'),'none':('No foods match.','لا أطعمة مطابقة.'),
'logTitle':('Weight and activity','الوزن والنشاط'),
'addWeight':('Add weight','أضف وزناً'),'addActivity':('Add activity','أضف نشاطاً'),'fKg':('Weight (kg)','الوزن (كغ)'),'fMin':('Minutes of activity','دقائق النشاط'),
'errWeight':('Enter a weight between 30 and 300 kg.','أدخل وزناً بين 30 و300 كغ.'),'errMin':('Enter minutes between 1 and 600.','أدخل دقائق بين 1 و600.'),
'logEmpty':('Nothing logged yet. Add a weight or some activity.','لا شيء مسجل بعد. أضف وزناً أو نشاطاً.'),
'wkMin':('Activity in the last 7 days','النشاط في آخر 7 أيام'),'wkGoal':('CDC: at least 150 minutes a week','CDC: 150 دقيقة أسبوعياً على الأقل'),
'minUnit':('min','دقيقة'),'startW':('Starting weight (first entry)','الوزن الابتدائي (أول إدخال)'),'nowW':('Latest weight','آخر وزن'),
'chg':('Change','التغير'),'goalRange':('5% to 7% of starting weight is','5% إلى 7% من الوزن الابتدائي هو'),
'goalNote':('CDC describes a small weight loss of around 5% to 7% of body weight if you have overweight. Ask your doctor whether it applies to you.','تصف CDC خسارة صغيرة نحو 5% إلى 7% من وزن الجسم عند زيادة الوزن. اسأل طبيبك هل تنطبق عليك.'),
'kgUnit':('kg','كغ'),'entryW':('Weight','الوزن'),'entryA':('Activity','النشاط'),
'logFreeNote':('Free: your latest 30 entries. Pro keeps the full log.','المجاني: آخر 30 إدخالاً. النسخة الاحترافية تحتفظ بالسجل كاملاً.'),
'guideTitle':('Prediabetes guide','دليل ما قبل السكري'),
'src_CDC-P':('CDC: Prediabetes, preventing type 2 diabetes (cdc.gov/diabetes/prevention-type-2/prediabetes-prevent-type-2.html)','CDC: ما قبل السكري والوقاية من النوع 2 (cdc.gov/diabetes/prevention-type-2/prediabetes-prevent-type-2.html)'),
'src_CDC-M':('CDC: Diabetes meal planning (cdc.gov/diabetes/healthy-eating/diabetes-meal-planning.html)','CDC: تخطيط وجبات مرضى السكري (cdc.gov/diabetes/healthy-eating/diabetes-meal-planning.html)'),
'src_NIDDK-H':('NIDDK, NIH: Healthy Living with Diabetes (niddk.nih.gov/health-information/diabetes/overview/healthy-living-with-diabetes)','NIDDK، المعاهد الوطنية للصحة: العيش الصحي مع السكري (niddk.nih.gov/health-information/diabetes/overview/healthy-living-with-diabetes)'),
'src_GI':('Harvard Health: Glycemic index and glycemic load for 100+ foods (2015) and A good guide to good carbs; based on Atkinson et al., Diabetes Care 2008 international tables','Harvard Health: المؤشر والحمل الجلايسيمي لأكثر من 100 طعام (2015) ودليل الكربوهيدرات الجيدة؛ استناداً إلى جداول Atkinson وآخرون الدولية، Diabetes Care 2008'),
'src_APP':('This app: plans and how they are built','هذا التطبيق: الخطط وطريقة بنائها'),
'proTitle':('Prediabetes Plan Pro','النسخة الاحترافية'),'proFeature1':('Full weight and activity log','سجل كامل للوزن والنشاط'),'proFeature2':('Supports new plans and features','يدعم خططاً وميزات جديدة'),
'privacy':('All data stays on your device. No account, no sign-up. Your log is never sent anywhere.','كل بياناتك تبقى على جهازك. بلا حساب ولا تسجيل. لا يُرسل سجلك إلى أي مكان.'),
'aboutBody':('A plate-method guide for people with prediabetes: a plate builder, 14 days of plate-method meals with weekly shopping lists, a glycemic index table of 80 foods, and a weight and activity log with the CDC goals. English and Arabic.','دليل بطريقة الطبق لمن لديهم ما قبل السكري: بنّاء للطبق، و14 يوماً من وجبات الطبق مع قوائم تسوق أسبوعية، وجدول مؤشر جلايسيمي لـ 80 طعاماً، وسجل للوزن والنشاط بأهداف CDC. بالعربية والإنجليزية.'),
'sourcesBody':('The plate method and the 5% to 7% weight and 150-minute activity goals come from CDC and NIDDK pages. GI values come from Harvard Health. Meals and plans are original.','طريقة الطبق وهدفا الوزن 5% إلى 7% والنشاط 150 دقيقة من صفحات CDC وNIDDK. قيم GI من Harvard Health. الوجبات والخطط أصلية.'),
'medicalNote':('Not medical advice. Check with your doctor or dietitian before you change your diet, especially if you take diabetes medicine. This app does not diagnose or treat any condition.','ليس نصيحة طبية. استشر طبيبك أو أخصائي التغذية قبل تغيير نظامك الغذائي، خاصة إذا كنت تتناول دواء للسكري. لا يشخّص هذا التطبيق أي حالة ولا يعالجها.'),
'openGuide':('Guide and sources','الدليل والمصادر'),
}
# item names for plan screens
for it in items: N['it_'+it['id']]=(it['en'],it['ar'])
new=[f"    {q(k)}: {{'en': {q(v[0])}, 'ar': {q(v[1])}}}," for k,v in N.items()]
open('lib/l10n/strings.dart','w',encoding='utf8').write('\n'.join(head+kept+new+['  };','}','']))
print(len(GI),'gi',len(items),'items',len(days),'days')
