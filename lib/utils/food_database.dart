class FoodDatabase {
  static final Map<String, FoodItem> foods = {
    // ============= INDIAN BREAKFAST =============
    'idli': FoodItem(
      name: 'Idli', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Idli is steamed and fermented – excellent for asthma patients. Rich in probiotics.',
    ),
    'dosa': FoodItem(
      name: 'Dosa', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Dosa is a fermented crepe with good probiotics. Use minimal oil for best results.',
    ),
    'masala dosa': FoodItem(
      name: 'Masala Dosa', category: 'Indian Breakfast', riskLevel: 'Low',
      triggers: ['Spices (if sensitive)', 'Oil'],
      saferAlternative: 'Generally safe. Use less oil and mild spices if you have spice sensitivity.',
    ),
    'upma': FoodItem(
      name: 'Upma', category: 'Indian Breakfast', riskLevel: 'Low',
      triggers: ['Semolina (wheat/gluten)'],
      saferAlternative: 'Try rice rava upma if gluten sensitive. Add vegetables for extra nutrition.',
    ),
    'poha': FoodItem(
      name: 'Poha', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Poha (flattened rice) is light, easy to digest, and safe for asthma patients.',
    ),
    'paratha': FoodItem(
      name: 'Paratha', category: 'Indian Breakfast', riskLevel: 'Low',
      triggers: ['Wheat (Gluten)', 'Butter/Ghee'],
      saferAlternative: 'Try multi-grain or ragi paratha. Use minimal ghee for a lighter version.',
    ),
    'aloo paratha': FoodItem(
      name: 'Aloo Paratha', category: 'Indian Breakfast', riskLevel: 'Low',
      triggers: ['Wheat (Gluten)', 'Butter/Ghee'],
      saferAlternative: 'Potato filling is fine. Try with curd instead of butter to reduce dairy load.',
    ),
    'puri': FoodItem(
      name: 'Puri', category: 'Indian Breakfast', riskLevel: 'Medium',
      triggers: ['Wheat (Gluten)', 'Deep fried (Trans fats)'],
      saferAlternative: 'Try baked puri or chapati as a healthier, less inflammatory alternative.',
    ),
    'medu vada': FoodItem(
      name: 'Medu Vada', category: 'Indian Breakfast', riskLevel: 'Medium',
      triggers: ['Deep fried', 'Urad dal (may cause gas)'],
      saferAlternative: 'Try air-fried vada or idli as a lighter fermented alternative.',
    ),
    'uttapam': FoodItem(
      name: 'Uttapam', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Uttapam is a thick pancake with veggies – nutritious and asthma-friendly.',
    ),
    'pongal': FoodItem(
      name: 'Pongal', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Ven pongal with rice and moong dal is gentle on the system and anti-inflammatory.',
    ),
    'pesarattu': FoodItem(
      name: 'Pesarattu', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Green gram dosa is protein-rich and very safe for asthma patients.',
    ),
    'puttu': FoodItem(
      name: 'Puttu', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Steamed rice cake with coconut – light and lung-friendly.',
    ),
    'appam': FoodItem(
      name: 'Appam', category: 'Indian Breakfast', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Fermented rice pancake is gut-healthy and safe for asthma patients.',
    ),
    'chole bhature': FoodItem(
      name: 'Chole Bhature', category: 'Indian Breakfast', riskLevel: 'High',
      triggers: ['Deep fried', 'Wheat (Gluten)', 'Heavy spices', 'Oil'],
      saferAlternative: 'Try chole with chapati or rice instead of bhature to reduce inflammation risk.',
    ),
    'poori bhaji': FoodItem(
      name: 'Poori Bhaji', category: 'Indian Breakfast', riskLevel: 'Medium',
      triggers: ['Deep fried', 'Wheat (Gluten)'],
      saferAlternative: 'Replace poori with chapati. The potato bhaji is generally safe.',
    ),

    // ============= INDIAN LUNCH =============
    'dal rice': FoodItem(
      name: 'Dal Rice', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Dal rice is the safest Indian meal for asthma. Rich in protein and easy to digest.',
    ),
    'rajma chawal': FoodItem(
      name: 'Rajma Chawal', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Kidney beans with rice – excellent protein source and anti-inflammatory.',
    ),
    'curd rice': FoodItem(
      name: 'Curd Rice', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Dairy (if lactose intolerant)'],
      saferAlternative: 'Curd rice has probiotics that may help. Use lactose-free curd if sensitive.',
    ),
    'sambar rice': FoodItem(
      name: 'Sambar Rice', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Sambar is loaded with vegetables and lentils – excellent for lung health.',
    ),
    'rasam rice': FoodItem(
      name: 'Rasam Rice', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Rasam with pepper and turmeric is actually beneficial for respiratory health!',
    ),
    'chapati sabzi': FoodItem(
      name: 'Chapati Sabzi', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Whole wheat chapati with vegetable curry is nutritious and asthma-safe.',
    ),
    'biryani': FoodItem(
      name: 'Biryani', category: 'Indian Lunch', riskLevel: 'Medium',
      triggers: ['Heavy spices', 'Oil/Ghee', 'Nuts (if added)'],
      saferAlternative: 'Try mild pulao instead. If eating biryani, choose less spicy version without nuts.',
    ),
    'chicken biryani': FoodItem(
      name: 'Chicken Biryani', category: 'Indian Lunch', riskLevel: 'Medium',
      triggers: ['Heavy spices', 'Oil/Ghee', 'Nuts (if added)'],
      saferAlternative: 'Chicken is safe but heavy spices can trigger. Try mild chicken pulao.',
    ),
    'mutton curry': FoodItem(
      name: 'Mutton Curry', category: 'Indian Lunch', riskLevel: 'Medium',
      triggers: ['Red meat', 'Heavy spices', 'Oil'],
      saferAlternative: 'Limit red meat. Try chicken or fish curry with mild spices instead.',
    ),
    'fish curry': FoodItem(
      name: 'Fish Curry', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Fish allergen (if sensitive)', 'Spices'],
      saferAlternative: 'Fish is rich in omega-3 which reduces inflammation. Use mild spices.',
    ),
    'palak paneer': FoodItem(
      name: 'Palak Paneer', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Dairy (paneer)'],
      saferAlternative: 'Spinach is excellent for lungs! Use tofu instead of paneer if dairy sensitive.',
    ),
    'butter chicken': FoodItem(
      name: 'Butter Chicken', category: 'Indian Lunch', riskLevel: 'Medium',
      triggers: ['Dairy (butter, cream)', 'Heavy spices', 'Oil'],
      saferAlternative: 'Try grilled chicken with mild spices instead. The cream and butter can trigger mucus.',
    ),
    'dal makhani': FoodItem(
      name: 'Dal Makhani', category: 'Indian Lunch', riskLevel: 'Medium',
      triggers: ['Dairy (butter, cream)', 'Heavy'],
      saferAlternative: 'Try plain dal tadka instead – same nutrition without the heavy cream and butter.',
    ),
    'kadhi chawal': FoodItem(
      name: 'Kadhi Chawal', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Dairy (yogurt-based)'],
      saferAlternative: 'Kadhi has turmeric which is anti-inflammatory. Generally safe for asthma.',
    ),
    'pulao': FoodItem(
      name: 'Pulao', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Vegetable pulao is mild, nutritious, and perfectly safe for asthma patients.',
    ),
    'khichdi': FoodItem(
      name: 'Khichdi', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Khichdi is the most soothing meal – easily digestible and anti-inflammatory.',
    ),
    'egg curry': FoodItem(
      name: 'Egg Curry', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Egg allergen (if sensitive)', 'Spices'],
      saferAlternative: 'Eggs are protein-rich. Use mild spices and monitor for any egg sensitivity.',
    ),
    'paneer tikka masala': FoodItem(
      name: 'Paneer Tikka Masala', category: 'Indian Lunch', riskLevel: 'Medium',
      triggers: ['Dairy (paneer, cream)', 'Heavy spices', 'Oil'],
      saferAlternative: 'Try grilled paneer tikka without heavy gravy. Use tofu if dairy sensitive.',
    ),
    'aloo gobi': FoodItem(
      name: 'Aloo Gobi', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Potato and cauliflower curry with mild spices – perfectly safe and nutritious.',
    ),
    'bhindi masala': FoodItem(
      name: 'Bhindi Masala', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Okra is rich in vitamin C and antioxidants – great for respiratory health.',
    ),
    'baingan bharta': FoodItem(
      name: 'Baingan Bharta', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Roasted eggplant mash is nutritious and lung-friendly.',
    ),
    'mixed veg curry': FoodItem(
      name: 'Mixed Veg Curry', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Mixed vegetables in a mild gravy is one of the best meals for asthma patients.',
    ),
    'jeera rice': FoodItem(
      name: 'Jeera Rice', category: 'Indian Lunch', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Cumin rice is aromatic and safe. Cumin actually aids digestion.',
    ),
    'tandoori chicken': FoodItem(
      name: 'Tandoori Chicken', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Spices (if sensitive)'],
      saferAlternative: 'Grilled/tandoori is much better than fried. Use mild marinade if spice sensitive.',
    ),
    'thali': FoodItem(
      name: 'Thali', category: 'Indian Lunch', riskLevel: 'Low',
      triggers: ['Varies by items'],
      saferAlternative: 'Choose a simple thali with dal, rice, sabzi, and roti – balanced and safe.',
    ),

    // ============= INDIAN SNACKS =============
    'samosa': FoodItem(
      name: 'Samosa', category: 'Indian Snacks', riskLevel: 'High',
      triggers: ['Deep fried', 'Wheat (Gluten)', 'Oil', 'Spices'],
      saferAlternative: 'Try baked samosa or air-fried version. The filling (potato + peas) is safe.',
    ),
    'pakora': FoodItem(
      name: 'Pakora', category: 'Indian Snacks', riskLevel: 'High',
      triggers: ['Deep fried', 'Besan (chickpea flour)', 'Oil'],
      saferAlternative: 'Try baked vegetable fritters or air-fried pakora as a safer alternative.',
    ),
    'bhel puri': FoodItem(
      name: 'Bhel Puri', category: 'Indian Snacks', riskLevel: 'Low',
      triggers: ['Puffed rice preservatives', 'Sev (fried)'],
      saferAlternative: 'A lighter chaat option. Use fresh puffed rice and more vegetables.',
    ),
    'pani puri': FoodItem(
      name: 'Pani Puri', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Fried puri', 'Spicy water', 'Hygiene risk'],
      saferAlternative: 'Make at home with baked puri. The mint-coriander water is actually beneficial.',
    ),
    'sev puri': FoodItem(
      name: 'Sev Puri', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Fried sev', 'Spices', 'Preservatives'],
      saferAlternative: 'A lighter chaat option. Use fresh toppings and minimal fried sev.',
    ),
    'vada pav': FoodItem(
      name: 'Vada Pav', category: 'Indian Snacks', riskLevel: 'High',
      triggers: ['Deep fried vada', 'Wheat bun', 'Spicy chutney', 'Oil'],
      saferAlternative: 'The potato filling is safe. Try with less fried coating or as a baked version.',
    ),
    'pav bhaji': FoodItem(
      name: 'Pav Bhaji', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Butter', 'White bread', 'Spices'],
      saferAlternative: 'Bhaji (mixed vegetables) is great! Use whole wheat pav and less butter.',
    ),
    'kachori': FoodItem(
      name: 'Kachori', category: 'Indian Snacks', riskLevel: 'High',
      triggers: ['Deep fried', 'Wheat (Gluten)', 'Heavy spices', 'Oil'],
      saferAlternative: 'Try baked kachori or switch to lighter snacks like dhokla.',
    ),
    'dhokla': FoodItem(
      name: 'Dhokla', category: 'Indian Snacks', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Steamed fermented snack – excellent for asthma! Light, nutritious, and probiotic-rich.',
    ),
    'khandvi': FoodItem(
      name: 'Khandvi', category: 'Indian Snacks', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Light gram flour rolls – steamed and healthy. Great snack for asthma patients.',
    ),
    'murukku': FoodItem(
      name: 'Murukku', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Deep fried', 'Rice flour', 'Oil'],
      saferAlternative: 'Try baked murukku. The rice flour base is better than wheat for gluten-sensitive.',
    ),
    'banana chips': FoodItem(
      name: 'Banana Chips', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Deep fried', 'Oil', 'Salt'],
      saferAlternative: 'Try air-fried or baked banana chips. Fresh banana is the safest alternative.',
    ),
    'cutlet': FoodItem(
      name: 'Vegetable Cutlet', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Breadcrumbs (gluten)', 'Deep fried', 'Oil'],
      saferAlternative: 'Try baked or air-fried cutlets. The vegetable filling is very nutritious.',
    ),
    'spring roll': FoodItem(
      name: 'Spring Roll', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Deep fried', 'Maida wrapper', 'Oil'],
      saferAlternative: 'Try rice paper rolls (fresh, unfried) with vegetable filling.',
    ),
    'aloo tikki': FoodItem(
      name: 'Aloo Tikki', category: 'Indian Snacks', riskLevel: 'Low',
      triggers: ['Shallow fried', 'Spices'],
      saferAlternative: 'Pan-fry with minimal oil or bake. Potato is safe for most asthma patients.',
    ),
    'chaat': FoodItem(
      name: 'Chaat', category: 'Indian Snacks', riskLevel: 'Low',
      triggers: ['Spices', 'Fried components'],
      saferAlternative: 'Fruit chaat is the safest. For regular chaat, minimize fried toppings.',
    ),
    'dahi vada': FoodItem(
      name: 'Dahi Vada', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Deep fried vada', 'Dairy (yogurt)'],
      saferAlternative: 'The yogurt is probiotic (good!). Try soaking longer to reduce oil absorption.',
    ),
    'mysore pak': FoodItem(
      name: 'Mysore Pak', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Ghee (dairy)', 'Besan', 'Sugar', 'Heavy'],
      saferAlternative: 'A rich sweet – have in small quantities. Try jaggery-based sweets instead.',
    ),
    'ladoo': FoodItem(
      name: 'Ladoo', category: 'Indian Snacks', riskLevel: 'Low',
      triggers: ['Ghee (dairy)', 'Sugar', 'Nuts (if added)'],
      saferAlternative: 'Dry fruit ladoo with jaggery is a healthier option. Avoid if nut-allergic.',
    ),
    'jalebi': FoodItem(
      name: 'Jalebi', category: 'Indian Snacks', riskLevel: 'High',
      triggers: ['Deep fried', 'Sugar syrup', 'Maida', 'Oil'],
      saferAlternative: 'Very high in sugar and oil. Try a small piece of dark chocolate instead.',
    ),
    'gulab jamun': FoodItem(
      name: 'Gulab Jamun', category: 'Indian Snacks', riskLevel: 'High',
      triggers: ['Deep fried', 'Sugar syrup', 'Dairy (khoya)', 'Maida'],
      saferAlternative: 'Try rasgulla which is boiled (not fried) or fresh fruit with honey.',
    ),
    'rasgulla': FoodItem(
      name: 'Rasgulla', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Dairy (chenna)', 'Sugar syrup'],
      saferAlternative: 'Better than fried sweets. Made by boiling, not frying. Have in moderation.',
    ),
    'mathri': FoodItem(
      name: 'Mathri', category: 'Indian Snacks', riskLevel: 'Medium',
      triggers: ['Deep fried', 'Wheat (Gluten)', 'Oil'],
      saferAlternative: 'Try baked whole wheat crackers or roasted makhana (fox nuts) instead.',
    ),
    'makhana': FoodItem(
      name: 'Roasted Makhana', category: 'Indian Snacks', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Fox nuts are one of the best snacks for asthma – anti-inflammatory and light.',
    ),
    'chana jor garam': FoodItem(
      name: 'Chana Jor Garam', category: 'Indian Snacks', riskLevel: 'Low',
      triggers: ['Spices'],
      saferAlternative: 'Flattened roasted chickpeas – a good protein-rich, non-fried snack option.',
    ),
    'murmura': FoodItem(
      name: 'Murmura (Puffed Rice)', category: 'Indian Snacks', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Puffed rice is light and safe. Great base for healthy snacking.',
    ),

    // ============= INDIAN DINNER =============
    'dal tadka': FoodItem(
      name: 'Dal Tadka', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Lentils with a mild tempering – perfectly safe and protein-rich for dinner.',
    ),
    'roti sabzi': FoodItem(
      name: 'Roti Sabzi', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Whole wheat roti with vegetable sabzi – the ideal asthma-safe dinner.',
    ),
    'chicken curry': FoodItem(
      name: 'Chicken Curry', category: 'Indian Dinner', riskLevel: 'Low',
      triggers: ['Spices (if heavy)'],
      saferAlternative: 'Keep spices mild. Chicken is lean protein and good for asthma patients.',
    ),
    'chana masala': FoodItem(
      name: 'Chana Masala', category: 'Indian Dinner', riskLevel: 'Low',
      triggers: ['Spices', 'May cause gas'],
      saferAlternative: 'Chickpeas are protein-rich. Cook well and use mild spices for best results.',
    ),
    'malai kofta': FoodItem(
      name: 'Malai Kofta', category: 'Indian Dinner', riskLevel: 'High',
      triggers: ['Deep fried kofta', 'Cream/dairy', 'Heavy spices', 'Oil'],
      saferAlternative: 'Try baked vegetable balls in a light tomato gravy instead.',
    ),
    'paneer butter masala': FoodItem(
      name: 'Paneer Butter Masala', category: 'Indian Dinner', riskLevel: 'Medium',
      triggers: ['Dairy (paneer, butter, cream)', 'Spices'],
      saferAlternative: 'Replace cream with cashew paste. Use tofu for dairy-free version.',
    ),
    'keema': FoodItem(
      name: 'Keema', category: 'Indian Dinner', riskLevel: 'Medium',
      triggers: ['Red meat', 'Heavy spices', 'Oil'],
      saferAlternative: 'Try chicken keema instead of mutton. Use minimal oil and mild spices.',
    ),
    'dal fry': FoodItem(
      name: 'Dal Fry', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Yellow lentils with light tempering – one of the best dinners for asthma.',
    ),
    'matar paneer': FoodItem(
      name: 'Matar Paneer', category: 'Indian Dinner', riskLevel: 'Low',
      triggers: ['Dairy (paneer)'],
      saferAlternative: 'Peas are excellent anti-inflammatory. Use tofu instead of paneer if needed.',
    ),
    'shahi paneer': FoodItem(
      name: 'Shahi Paneer', category: 'Indian Dinner', riskLevel: 'Medium',
      triggers: ['Dairy (cream, paneer)', 'Nuts', 'Heavy gravy'],
      saferAlternative: 'Very rich dish. Try a lighter paneer curry without cream and nuts.',
    ),
    'dum aloo': FoodItem(
      name: 'Dum Aloo', category: 'Indian Dinner', riskLevel: 'Medium',
      triggers: ['Deep fried potatoes', 'Heavy gravy', 'Oil'],
      saferAlternative: 'Try boiled potato curry instead of deep frying the potatoes first.',
    ),
    'korma': FoodItem(
      name: 'Korma', category: 'Indian Dinner', riskLevel: 'Medium',
      triggers: ['Nuts', 'Cream/dairy', 'Heavy spices'],
      saferAlternative: 'Nut-based gravies can trigger. Try a yogurt-based curry instead.',
    ),
    'naan': FoodItem(
      name: 'Naan', category: 'Indian Dinner', riskLevel: 'Low',
      triggers: ['Wheat (Gluten)', 'Maida (refined flour)', 'Butter'],
      saferAlternative: 'Whole wheat roti is much healthier than naan made with refined flour.',
    ),
    'garlic naan': FoodItem(
      name: 'Garlic Naan', category: 'Indian Dinner', riskLevel: 'Low',
      triggers: ['Wheat (Gluten)', 'Maida', 'Butter'],
      saferAlternative: 'Garlic has anti-inflammatory properties! But choose whole wheat version.',
    ),
    'kulcha': FoodItem(
      name: 'Kulcha', category: 'Indian Dinner', riskLevel: 'Low',
      triggers: ['Wheat (Gluten)', 'Maida', 'Butter'],
      saferAlternative: 'Similar to naan. Choose whole wheat roti for a healthier bread option.',
    ),
    'prawn curry': FoodItem(
      name: 'Prawn Curry', category: 'Indian Dinner', riskLevel: 'High',
      triggers: ['Shellfish allergen', 'Sulfites (if preserved)', 'Spices'],
      saferAlternative: 'Shellfish is a common allergen. Try fish curry with mild spices instead.',
    ),
    'chettinad chicken': FoodItem(
      name: 'Chettinad Chicken', category: 'Indian Dinner', riskLevel: 'High',
      triggers: ['Extremely spicy', 'Heavy oil', 'Strong spice blend'],
      saferAlternative: 'Very spicy dish. Try mild grilled chicken instead if spice-sensitive.',
    ),
    'vindaloo': FoodItem(
      name: 'Vindaloo', category: 'Indian Dinner', riskLevel: 'High',
      triggers: ['Extremely spicy', 'Vinegar', 'Heavy oil', 'Red chilies'],
      saferAlternative: 'One of the spiciest curries. Choose korma or mild curry instead.',
    ),

    // ============= INDIAN BEVERAGES =============
    'chai': FoodItem(
      name: 'Masala Chai', category: 'Indian Beverage', riskLevel: 'Low',
      triggers: ['Dairy (milk)', 'Caffeine (mild)'],
      saferAlternative: 'Ginger and tulsi in chai are actually good for lungs. Use plant milk if dairy-sensitive.',
    ),
    'turmeric milk': FoodItem(
      name: 'Turmeric Milk (Haldi Doodh)', category: 'Indian Beverage', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Golden milk is excellent for asthma! Turmeric is a powerful anti-inflammatory.',
    ),
    'lassi': FoodItem(
      name: 'Lassi', category: 'Indian Beverage', riskLevel: 'Low',
      triggers: ['Dairy (yogurt-based)'],
      saferAlternative: 'Probiotic-rich and cooling. Try with plant-based yogurt if dairy-sensitive.',
    ),
    'buttermilk': FoodItem(
      name: 'Chaas (Buttermilk)', category: 'Indian Beverage', riskLevel: 'Low',
      triggers: ['Dairy'],
      saferAlternative: 'Spiced buttermilk with cumin and ginger aids digestion. Light dairy option.',
    ),
    'jaljeera': FoodItem(
      name: 'Jaljeera', category: 'Indian Beverage', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Cumin water with mint is refreshing, digestive, and safe for asthma.',
    ),
    'nimbu pani': FoodItem(
      name: 'Nimbu Pani (Lemon Water)', category: 'Indian Beverage', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Lemon water is rich in vitamin C – great for immunity and lung health.',
    ),
    'sugarcane juice': FoodItem(
      name: 'Sugarcane Juice', category: 'Indian Beverage', riskLevel: 'Low',
      triggers: ['High sugar'],
      saferAlternative: 'Natural and refreshing. Have in moderation due to high sugar content.',
    ),
    'filter coffee': FoodItem(
      name: 'Filter Coffee', category: 'Indian Beverage', riskLevel: 'Low',
      triggers: ['Caffeine', 'Dairy (milk)'],
      saferAlternative: 'Moderate coffee is fine. Caffeine can actually help open airways mildly.',
    ),

    // ============= ORIGINAL ITEMS (INTERNATIONAL) =============
    'pizza': FoodItem(
      name: 'Pizza', category: 'Fast Food', riskLevel: 'Medium',
      triggers: ['Wheat (Gluten)', 'Preservatives', 'Cheese (Dairy)'],
      saferAlternative: 'Try gluten-free crust with minimal cheese or vegan cheese.',
    ),
    'apple': FoodItem(
      name: 'Apple', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Apples are rich in antioxidants and great for lung health.',
    ),
    'wine': FoodItem(
      name: 'Wine', category: 'Beverage', riskLevel: 'High',
      triggers: ['Sulfites', 'Histamines', 'Alcohol'],
      saferAlternative: 'Consider sulfite-free wines or non-alcoholic alternatives.',
    ),
    'milk': FoodItem(
      name: 'Milk', category: 'Dairy', riskLevel: 'Medium',
      triggers: ['Dairy', 'Casein'],
      saferAlternative: 'Try almond milk, oat milk, or other plant-based alternatives.',
    ),
    'bread': FoodItem(
      name: 'Bread', category: 'Grain', riskLevel: 'Low',
      triggers: ['Wheat (Gluten)', 'Preservatives'],
      saferAlternative: 'Consider sourdough or gluten-free bread options.',
    ),
    'shrimp': FoodItem(
      name: 'Shrimp', category: 'Seafood', riskLevel: 'High',
      triggers: ['Shellfish allergen', 'Sulfites (if preserved)'],
      saferAlternative: 'Opt for fresh fish like salmon rich in omega-3.',
    ),
    'banana': FoodItem(
      name: 'Banana', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Bananas are excellent – rich in potassium and vitamin B6.',
    ),
    'ice cream': FoodItem(
      name: 'Ice Cream', category: 'Dairy', riskLevel: 'Medium',
      triggers: ['Dairy', 'Artificial colors', 'Preservatives'],
      saferAlternative: 'Try dairy-free ice cream made from coconut or almond milk.',
    ),
    'chicken': FoodItem(
      name: 'Chicken', category: 'Meat', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Chicken is generally safe. Avoid fried preparations.',
    ),
    'peanuts': FoodItem(
      name: 'Peanuts', category: 'Nuts', riskLevel: 'High',
      triggers: ['Nut allergen', 'Aflatoxins'],
      saferAlternative: 'Try sunflower seeds or pumpkin seeds as alternatives.',
    ),
    'eggs': FoodItem(
      name: 'Eggs', category: 'Protein', riskLevel: 'Low',
      triggers: ['Egg allergen (if sensitive)'],
      saferAlternative: 'Eggs are usually safe. Monitor if you notice reactions.',
    ),
    'salmon': FoodItem(
      name: 'Salmon', category: 'Seafood', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Salmon is excellent – rich in omega-3 fatty acids.',
    ),
    'cheese': FoodItem(
      name: 'Cheese', category: 'Dairy', riskLevel: 'Medium',
      triggers: ['Dairy', 'Histamines (aged cheese)', 'Tyramine'],
      saferAlternative: 'Try vegan cheese or fresh mozzarella.',
    ),
    'rice': FoodItem(
      name: 'Rice', category: 'Grain', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Rice is one of the safest grains for asthma patients.',
    ),
    'soda': FoodItem(
      name: 'Soda', category: 'Beverage', riskLevel: 'Medium',
      triggers: ['Sulfites', 'Artificial colors', 'Preservatives'],
      saferAlternative: 'Try sparkling water with fresh fruit or herbal tea.',
    ),
    'hamburger': FoodItem(
      name: 'Hamburger', category: 'Fast Food', riskLevel: 'Medium',
      triggers: ['Wheat (bun)', 'Preservatives', 'MSG'],
      saferAlternative: 'Try a lettuce wrap burger with fresh ingredients.',
    ),
    'spinach': FoodItem(
      name: 'Spinach', category: 'Vegetable', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Spinach is excellent – rich in magnesium which helps relax bronchial muscles.',
    ),
    'french fries': FoodItem(
      name: 'French Fries', category: 'Fast Food', riskLevel: 'Low',
      triggers: ['Trans fats (if deep fried)', 'Salt'],
      saferAlternative: 'Try baked sweet potato fries.',
    ),
    'yogurt': FoodItem(
      name: 'Yogurt', category: 'Dairy', riskLevel: 'Low',
      triggers: ['Dairy (if lactose intolerant)'],
      saferAlternative: 'Yogurt with probiotics may help. Try coconut yogurt if dairy-sensitive.',
    ),
    'beer': FoodItem(
      name: 'Beer', category: 'Beverage', riskLevel: 'High',
      triggers: ['Sulfites', 'Wheat', 'Histamines', 'Yeast'],
      saferAlternative: 'Consider gluten-free beer or non-alcoholic kombucha.',
    ),

    // ============= ADDITIONAL FRUITS & VEGETABLES =============
    'orange': FoodItem(
      name: 'Orange', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Oranges are rich in Vitamin C which boosts lung immunity.',
    ),
    'papaya': FoodItem(
      name: 'Papaya', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Papaya has anti-inflammatory enzymes – great for respiratory health.',
    ),
    'mango': FoodItem(
      name: 'Mango', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Rich in Vitamin A and C. Mangoes support immune and lung health.',
    ),
    'pomegranate': FoodItem(
      name: 'Pomegranate', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Pomegranate is a powerful antioxidant – great for reducing airway inflammation.',
    ),
    'guava': FoodItem(
      name: 'Guava', category: 'Fruit', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Guava has 4x more Vitamin C than oranges – excellent for lung health.',
    ),
    'tomato': FoodItem(
      name: 'Tomato', category: 'Vegetable', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Tomatoes have lycopene which may reduce airway inflammation.',
    ),
    'carrot': FoodItem(
      name: 'Carrot', category: 'Vegetable', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Carrots are rich in beta-carotene – supports lung tissue health.',
    ),
    'broccoli': FoodItem(
      name: 'Broccoli', category: 'Vegetable', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Broccoli contains sulforaphane which reduces airway inflammation.',
    ),
    'turmeric': FoodItem(
      name: 'Turmeric', category: 'Spice', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Turmeric is one of the best anti-inflammatory foods. Add to meals regularly!',
    ),
    'ginger': FoodItem(
      name: 'Ginger', category: 'Spice', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Ginger relaxes airway muscles and reduces inflammation. Highly recommended.',
    ),
    'honey': FoodItem(
      name: 'Honey', category: 'Natural', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Honey soothes airways and has antimicrobial properties. Great with warm water.',
    ),

    // ============= MORE INDIAN DINNER ITEMS =============
    'palak dal': FoodItem(
      name: 'Palak Dal', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Spinach and lentil combo – packed with iron, magnesium, and anti-inflammatory.',
    ),
    'methi thepla': FoodItem(
      name: 'Methi Thepla', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Fenugreek flatbread – fenugreek helps open airways and reduce inflammation.',
    ),
    'saag': FoodItem(
      name: 'Saag', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Green leafy vegetable dish – loaded with vitamins and minerals for lung health.',
    ),
    'moong dal soup': FoodItem(
      name: 'Moong Dal Soup', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'The lightest and most soothing dinner option. Anti-inflammatory and easy to digest.',
    ),
    'vegetable soup': FoodItem(
      name: 'Vegetable Soup', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Warm vegetable soup with ginger and turmeric – ideal dinner for asthma.',
    ),
    'stuffed capsicum': FoodItem(
      name: 'Stuffed Capsicum', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Bell peppers are rich in Vitamin C. Great anti-inflammatory dinner option.',
    ),
    'lauki ki sabzi': FoodItem(
      name: 'Lauki Ki Sabzi (Bottle Gourd)', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Bottle gourd is cooling, hydrating, and one of the safest vegetables.',
    ),
    'tinda masala': FoodItem(
      name: 'Tinda Masala', category: 'Indian Dinner', riskLevel: 'Safe',
      triggers: [],
      saferAlternative: 'Indian round gourd – light, cooling, and perfectly safe for asthma.',
    ),
  };

  static List<FoodItem> search(String query) {
    if (query.isEmpty) return [];
    final lower = query.toLowerCase();
    return foods.entries
        .where((e) => e.key.contains(lower) || e.value.name.toLowerCase().contains(lower) || e.value.category.toLowerCase().contains(lower))
        .map((e) => e.value)
        .toList();
  }

  static List<FoodItem> getByCategory(String category) {
    return foods.values
        .where((f) => f.category.toLowerCase() == category.toLowerCase())
        .toList();
  }

  static List<String> get categories {
    return foods.values.map((f) => f.category).toSet().toList()..sort();
  }
}

class FoodItem {
  final String name;
  final String category;
  final String riskLevel;
  final List<String> triggers;
  final String saferAlternative;

  FoodItem({
    required this.name,
    required this.category,
    required this.riskLevel,
    required this.triggers,
    required this.saferAlternative,
  });
}
